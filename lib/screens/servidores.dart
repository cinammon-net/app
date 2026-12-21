import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../codigo.dart';
import '../ui.dart';
import 'secciones.dart';
import 'consola.dart';
import '../i18n.dart';
import '../nieve.dart';

/// Panel de servidores dentro de la app (1.0.9, fase 1 de «toda la web como una app»): lista, consola con
/// encendido y comandos, archivos con editor y gráficas de uso. Todo por /api/app/v1/servers.

/// Llama a la API y, si el servidor pide el código de seguridad (423), lo pide y vuelve a intentarlo.
Future<T> serverCall<T>(BuildContext context, Future<T> Function() fn) async {
  try {
    return await fn();
  } on ApiError catch (e) {
    if (e.status != 423 || !context.mounted) rethrow;
    final ok = await askCode(context);
    if (!ok) rethrow;
    return await fn();
  }
}

/// Pide el código de seguridad. true si se ha desbloqueado.
Future<bool> askCode(BuildContext context) async {
  final ctrl = TextEditingController();
  String? error;
  bool busy = false;
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        backgroundColor: C.card,
        title: const Text('Código de seguridad'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tienes el bloqueo de seguridad activo. Escribe tu código para abrir tus servidores durante 30 minutos.', style: TextStyle(color: C.muted)),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: tr('Código'), errorText: error),
              onSubmitted: (_) => Navigator.of(ctx).pop(null),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    set(() => busy = true);
                    try {
                      await Api.i.post('/servers/unlock', {'code': ctrl.text.trim()});
                      if (ctx.mounted) Navigator.of(ctx).pop(true);
                    } on ApiError catch (e) {
                      set(() {
                        error = e.message;
                        busy = false;
                      });
                    }
                  },
            child: const Text('Abrir'),
          ),
        ],
      ),
    ),
  );
  return r == true;
}

String _mb(num mb) => mb >= 1024 ? '${(mb / 1024).toStringAsFixed(mb >= 10240 ? 0 : 1).replaceAll('.', ',')} GB' : '${mb.round()} MB';

/// Tamaño en formato español (2026-12-17): 512 bytes, 3,4 KB, 1,5 MB, 2,1 GB.
String _bytes(num b) {
  String f(double v) => v >= 100 ? v.round().toString() : v.toStringAsFixed(1).replaceAll('.', ',').replaceAll(RegExp(r',0$'), '');
  if (b < 1024) return '${b.round()} ${b == 1 ? 'byte' : 'bytes'}';
  if (b < 1048576) return '${f(b / 1024)} KB';
  if (b < 1073741824) return '${f(b / 1048576)} MB';
  return '${f(b / 1073741824)} GB';
}

/// Fecha de modificación como en España: «hoy, 14:05», «ayer, 9:30», «17/12/2026, 14:05».
String _fecha(String? iso) {
  final t = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  if (t == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  final hora = '${t.hour}:${two(t.minute)}';
  final hoy = DateTime.now(), d = DateTime(t.year, t.month, t.day), h = DateTime(hoy.year, hoy.month, hoy.day);
  final dias = h.difference(d).inDays;
  if (dias == 0) return 'hoy, $hora';
  if (dias == 1) return 'ayer, $hora';
  return '${two(t.day)}/${two(t.month)}/${t.year}, $hora';
}

Widget _statePill(String state) {
  final (color, text) = switch (state) {
    'running' || 'online' => (C.green, 'Encendido'),
    'starting' => (const Color(0xFFF59E0B), 'Arrancando'),
    'stopping' => (const Color(0xFFF59E0B), 'Apagando'),
    _ => (C.muted, 'Apagado'),
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: BorderRadius.circular(99)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ],
    ),
  );
}

IconData _catIcon(String c) => switch (c) {
  'bots' || 'generic' => LucideIcons.bot,
  'database' => LucideIcons.database,
  'voice' => LucideIcons.mic,
  'software' => LucideIcons.code,
  'games' => LucideIcons.gamepad2,
  _ => LucideIcons.box,
};

/* ------------------------------------------------------------------ lista */

class ServidoresScreen extends StatefulWidget {
  const ServidoresScreen({super.key});
  @override
  State<ServidoresScreen> createState() => _ServidoresScreenState();
}

class _ServidoresScreenState extends State<ServidoresScreen> {
  String scope = 'mine';
  Key key = UniqueKey();
  Future<void> Function()? _reload;
  bool _ok = false, _busy = false;
  // Filtros (1.8.1, «en la app no salen filtros»): los de la web, sobre la lista ya cargada
  final _busca = TextEditingController();
  String _estado = 'todos', _tipo = 'todos', _de = 'todos'; // _de: mio o compartido
  int _carpeta = 0; // 0 todas, -1 sin carpeta

  static const _tipos = {
    'minecraft': (LucideIcons.box, 'Minecraft'),
    'games': (LucideIcons.gamepad2, 'Juegos'),
    'bots': (LucideIcons.bot, 'Bots'),
    'voice': (LucideIcons.mic, 'Voz y música'),
    'database': (LucideIcons.database, 'Bases de datos'),
    'web': (LucideIcons.globe, 'Webs'),
    'software': (LucideIcons.code, 'Programas'),
  };
  static String _tipoDe(Map<String, dynamic> s) => s['category'] == 'generic' ? 'bots' : '${s['category']}';

  bool _pasa(Map<String, dynamic> s, {bool estado = true, bool tipo = true, bool carpeta = true, bool de = true}) {
    final q = _busca.text.trim().toLowerCase();
    if (q.isNotEmpty && !'${s['name']} ${s['game']} ${s['owner']} ${s['address'] ?? ''} ${s['look'] is Map ? s['look']['bot'] ?? '' : ''}'.toLowerCase().contains(q)) return false;
    if (de && _de != 'todos' && (s['mine'] == true) != (_de == 'mio')) return false;
    if (estado && _estado != 'todos' && (s['status'] == 'online') != (_estado == 'online')) return false;
    if (tipo && _tipo != 'todos' && _tipoDe(s) != _tipo) return false;
    if (carpeta && _carpeta != 0 && (_carpeta == -1 ? s['folder'] != null : s['folder'] != _carpeta)) return false;
    return true;
  }

  void _quitaFiltros() => setState(() {
    _busca.clear();
    _estado = _tipo = _de = 'todos';
    _carpeta = 0;
  });

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  Widget _chip(String t, int n, bool on, VoidCallback f, {IconData? icon, Color? color}) => ChoiceChip(
    avatar: icon == null ? null : Icon(icon, size: 15, color: color ?? (on ? C.pink : C.muted)),
    label: Text.rich(
      TextSpan(
        text: t,
        children: [
          TextSpan(
            text: '  $n',
            style: const TextStyle(color: C.muted, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
    selected: on,
    showCheckmark: false,
    visualDensity: VisualDensity.compact,
    selectedColor: C.tintStrong,
    onSelected: (_) => setState(f),
  );

  /// Buscador, estado, tipo y carpetas. Solo salen los tipos y carpetas que hay, con cuántos servidores tiene cada uno.
  Widget _filtros(List<Map<String, dynamic>> l, List<Map<String, dynamic>> carpetas) {
    int n(Iterable<Map<String, dynamic>> x) => x.length;
    final porEstado = l.where((s) => _pasa(s, estado: false)),
        porTipo = l.where((s) => _pasa(s, tipo: false)),
        porCarpeta = l.where((s) => _pasa(s, carpeta: false)),
        porDe = l.where((s) => _pasa(s, de: false));
    final tipos = {for (final s in l) _tipoDe(s)};
    Widget fila(List<Widget> c) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(spacing: 6, runSpacing: 6, children: c),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _busca,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: tr('Buscar un servidor'),
              isDense: true,
              prefixIcon: const Icon(LucideIcons.search, size: 18),
              suffixIcon: _busca.text.isEmpty ? null : IconButton(tooltip: tr('Borrar'), onPressed: () => setState(_busca.clear), icon: const Icon(LucideIcons.x, size: 18)),
            ),
          ),
          fila([
            _chip('Todos', n(porEstado), _estado == 'todos', () => _estado = 'todos'),
            _chip('Encendidos', n(porEstado.where((s) => s['status'] == 'online')), _estado == 'online', () => _estado = 'online', icon: LucideIcons.power, color: C.green),
            _chip('Apagados', n(porEstado.where((s) => s['status'] != 'online')), _estado == 'offline', () => _estado = 'offline', icon: LucideIcons.powerOff),
          ]),
          if (scope == 'mine' && l.any((s) => s['mine'] == true) && l.any((s) => s['mine'] != true))
            fila([
              _chip('Solo míos', n(porDe.where((s) => s['mine'] == true)), _de == 'mio', () => _de = _de == 'mio' ? 'todos' : 'mio', icon: LucideIcons.user),
              _chip('Compartidos conmigo', n(porDe.where((s) => s['mine'] != true)), _de == 'otro', () => _de = _de == 'otro' ? 'todos' : 'otro', icon: LucideIcons.users),
            ]),
          if (tipos.length > 1)
            fila([
              for (final MapEntry(:key, value: (ico, t)) in _tipos.entries)
                if (tipos.contains(key)) _chip(t, n(porTipo.where((s) => _tipoDe(s) == key)), _tipo == key, () => _tipo = _tipo == key ? 'todos' : key, icon: ico),
            ]),
          if (carpetas.isNotEmpty)
            fila([
              for (final c in carpetas)
                _chip(
                  '${c['name']}',
                  n(porCarpeta.where((s) => s['folder'] == c['id'])),
                  _carpeta == c['id'],
                  () => _carpeta = _carpeta == c['id'] ? 0 : c['id'] as int,
                  icon: LucideIcons.folder,
                  color: _hex(c['color']),
                ),
              _chip('Sin carpeta', n(porCarpeta.where((s) => s['folder'] == null)), _carpeta == -1, () => _carpeta = _carpeta == -1 ? 0 : -1, icon: LucideIcons.inbox),
            ]),
        ],
      ),
    );
  }

  static Color? _hex(dynamic h) {
    final v = int.tryParse('${h ?? ''}'.replaceAll('#', ''), radix: 16);
    return v == null ? null : Color(0xFF000000 | v);
  }

  int _vez = 0; // cada «Actualizar»: las tarjetas vuelven a pedir su uso

  /// Botón «Actualizar» (1.8.0): la lista y el uso de cada servidor, sin esperar ni salir de la pantalla.
  Future<void> _actualiza() async {
    final reload = _reload;
    if (reload == null) return setState(() => key = UniqueKey()); // aún no había cargado: desde cero
    setState(() => _busy = true);
    await reload();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _vez++;
    });
    toast(context, _ok ? 'Servidores actualizados' : 'No se ha podido actualizar. Revisa internet y prueba otra vez.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Servidores', style: TextStyle(fontWeight: FontWeight.w800)),
      actions: [
        TextButton.icon(
          onPressed: _busy ? null : _actualiza,
          icon: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(LucideIcons.refreshCw, size: 18),
          label: const Text('Actualizar'),
        ),
        const SizedBox(width: 8),
      ],
    ),
    body: Loader<Map<String, dynamic>>(
      key: key,
      load: () async {
        _ok = false;
        final d = await Api.i.get('/servers?scope=$scope');
        _ok = true;
        return d;
      },
      builder: (context, d, reload) {
        _reload = reload;
        final list = (d['servers'] as List? ?? []).cast<Map<String, dynamic>>();
        final ven = list.where(_pasa).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            if (d['staff'] == true)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'mine', label: Text('Míos'), icon: Icon(LucideIcons.user)),
                    ButtonSegment(value: 'others', label: Text('De otros'), icon: Icon(LucideIcons.users)),
                    ButtonSegment(value: 'all', label: Text('Todos'), icon: Icon(LucideIcons.server)),
                  ],
                  selected: {scope},
                  onSelectionChanged: (s) => setState(() {
                    scope = s.first;
                    _estado = _tipo = _de = 'todos';
                    _carpeta = 0;
                    _reload = null;
                    key = UniqueKey();
                  }),
                ),
              ),
            if (list.isEmpty && scope != 'mine')
              const Box(
                child: Text('No hay servidores de otras personas.', style: TextStyle(color: C.muted)),
              )
            else if (list.isEmpty)
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Todavía no tienes servidores', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 4),
                    const Text('Crea uno en la tienda: hay planes gratis con cinetas.', style: TextStyle(color: C.muted)),
                    const SizedBox(height: 12),
                    FilledButton.icon(onPressed: () => openStore(context, 'store'), icon: const Icon(LucideIcons.store), label: const Text('Ir a la tienda')),
                  ],
                ),
              ),
            if (list.length > 1) _filtros(list, (d['folders'] as List? ?? []).cast<Map<String, dynamic>>()),
            if (list.isNotEmpty && ven.isEmpty)
              Box(
                child: Column(
                  children: [
                    const Text('Ningún servidor con esos filtros.', style: TextStyle(color: C.muted)),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(onPressed: _quitaFiltros, icon: const Icon(LucideIcons.x, size: 18), label: const Text('Quitar filtros')),
                  ],
                ),
              ),
            for (final s in ven) _ServerCard(key: ValueKey(s['id']), s: s, vez: _vez, onBack: reload),
          ],
        );
      },
    ),
  );
}

class _ServerCard extends StatefulWidget {
  const _ServerCard({super.key, required this.s, required this.onBack, this.vez = 0});
  final Map<String, dynamic> s;
  final int vez;
  final Future<void> Function() onBack;
  @override
  State<_ServerCard> createState() => _ServerCardState();
}

class _ServerCardState extends State<_ServerCard> {
  Map<String, dynamic>? usage;
  Map<String, dynamic>? look; // icono de Minecraft, o foto, banner y nombre del bot
  Timer? t;

  @override
  void initState() {
    super.initState();
    _empieza();
    _look();
  }

  Future<void> _look() async {
    final l = widget.s['look'];
    if (l != null) {
      look = l is Map ? l.cast<String, dynamic>() : null;
      return;
    }
    try {
      final j = await Api.i.get('/servers/${widget.s['id']}/look');
      if (mounted && j['look'] is Map) setState(() => widget.s['look'] = look = (j['look'] as Map).cast<String, dynamic>());
    } catch (_) {} // se queda con el icono de su tipo
  }

  /// Icono propio (Minecraft lo manda dentro de la respuesta), foto del bot o, si no hay, el de su tipo.
  Widget _icono(Map<String, dynamic> s) {
    final ico = '${look?['icon'] ?? s['icon'] ?? ''}';
    Widget def() => Icon(_catIcon('${s['category']}'), color: C.pink);
    Widget egg() => s['icon'] == null ? def() : Image.network('${s['icon']}', fit: BoxFit.cover, errorBuilder: (_, _, _) => def());
    if (ico.startsWith('data:')) {
      return Image.memory(base64Decode(ico.split(',').last), fit: BoxFit.cover, gaplessPlayback: true, filterQuality: FilterQuality.none, errorBuilder: (_, _, _) => egg());
    }
    return look?['icon'] == null ? egg() : Image.network(ico, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => egg());
  }

  void _empieza() {
    t?.cancel();
    t = Timer.periodic(const Duration(seconds: 15), (_) => _usage());
    _usage();
  }

  @override
  void didUpdateWidget(_ServerCard o) {
    super.didUpdateWidget(o);
    if (o.vez != widget.vez) {
      _empieza();
      _look();
    }
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  Future<void> _usage() async {
    try {
      final u = await Api.i.get('/servers/${widget.s['id']}/usage');
      if (mounted) setState(() => usage = u);
    } catch (_) {
      t?.cancel(); // bloqueado o sin permiso: la tarjeta se queda con el estado de la lista
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final state = (usage?['state'] as String?) ?? '${s['status']}';
    final u = usage?['utilization'] as Map<String, dynamic>?;
    final players = usage?['players'] as Map<String, dynamic>?;
    final limits = s['limits'] as Map<String, dynamic>? ?? {};
    final esBot = look?['bot'] != null;
    final fondo = look?['banner'] ?? s['banner'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Box(
        padding: EdgeInsets.zero,
        onTap: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => ServidorScreen(server: s)));
          widget.onBack();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (fondo != null) Stack(children: [Image.network('$fondo', height: 92, width: double.infinity, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => const SizedBox.shrink()), const Positioned.fill(child: NieveBanner())]),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(esBot ? 23 : 12),
                        child: Container(width: 46, height: 46, color: C.tint, child: _icono(s)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${s['name']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                            ),
                            Text(
                              '${esBot && look!['bot'] != '' && look!['bot'] != s['name'] ? '${look!['bot']} · ' : ''}${s['game']} · ${s['plan']}${s['mine'] == true ? '' : ' · de ${s['owner']}'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: C.muted, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      _statePill(state),
                    ],
                  ),
                  if (u != null && state == 'running') ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _mini(LucideIcons.cpu, '${(u['cpu_absolute'] as num).toStringAsFixed(0)} %'),
                        _mini(LucideIcons.memoryStick, '${_bytes(u['memory_bytes'] as num)}${(limits['memory'] ?? 0) > 0 ? ' / ${_mb(limits['memory'] as num)}' : ''}'),
                        if (players != null) _mini(LucideIcons.users, '${players['online']} / ${players['max']}'),
                      ],
                    ),
                  ],
                  if (s['address'] != null) ...[
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: '${s['address']}'));
                        toast(context, 'Dirección copiada');
                      },
                      child: Row(
                        children: [
                          const Icon(LucideIcons.copy, size: 14, color: C.muted),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '${s['address']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: C.muted, fontSize: 13, fontFamily: 'monospace'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mini(IconData i, String t) => Padding(
    padding: const EdgeInsets.only(right: 16),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(i, size: 15, color: C.pink),
        const SizedBox(width: 5),
        Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

/* ------------------------------------------------------------------ un servidor */

class ServidorScreen extends StatelessWidget {
  const ServidorScreen({super.key, required this.server});
  final Map<String, dynamic> server;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 4,
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          '${server['name']}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [IconButton(tooltip: tr('Abrir en la web'), onPressed: () => openUrl(context, '${server['web']}'), icon: const Icon(LucideIcons.globe, size: 20))],
        bottom: TabBar(
          indicatorColor: C.pink,
          labelColor: C.pink,
          unselectedLabelColor: C.muted,
          tabs: const [
            Tab(icon: Icon(LucideIcons.terminal, size: 18), text: 'Consola'),
            Tab(icon: Icon(LucideIcons.folder, size: 18), text: 'Archivos'),
            Tab(icon: Icon(LucideIcons.chartLine, size: 18), text: 'Uso'),
            Tab(icon: Icon(LucideIcons.layoutGrid, size: 18), text: 'Más'),
          ],
        ),
      ),
      body: TabBarView(
        children: [
          Consola(server: server),
          _Archivos(server: server),
          _Uso(server: server),
          SeccionesServidor(server: server),
        ],
      ),
    ),
  );
}

/* ---------------------------------------------------------------- archivos */

class _Archivos extends StatefulWidget {
  const _Archivos({required this.server});
  final Map<String, dynamic> server;
  @override
  State<_Archivos> createState() => _ArchivosState();
}

class _ArchivosState extends State<_Archivos> with AutomaticKeepAliveClientMixin {
  String dir = '';
  List<Map<String, dynamic>>? items;
  String? error;

  int get id => widget.server['id'] as int;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _open('');
  }

  Future<void> _open(String d) async {
    setState(() {
      items = null;
      error = null;
    });
    try {
      final r = await serverCall(context, () => Api.i.get('/servers/$id/files/list?directory=${Uri.encodeQueryComponent(d)}'));
      final l = (r['data'] as List? ?? []).cast<Map<String, dynamic>>()
        ..sort((a, b) {
          final x = (b['directory'] == true ? 1 : 0) - (a['directory'] == true ? 1 : 0);
          return x != 0 ? x : '${a['name']}'.toLowerCase().compareTo('${b['name']}'.toLowerCase());
        });
      if (mounted) {
        setState(() {
          dir = '${r['directory'] ?? d}';
          items = l;
        });
      }
    } on ApiError catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Sin conexión. Revisa internet.');
    }
  }

  String _join(String name) => dir.isEmpty ? name : '$dir/$name';

  Future<void> _action(Map<String, dynamic> body, String ok) async {
    try {
      await serverCall(context, () => Api.i.post('/servers/$id/files/action', {'directory': dir, ...body}));
      if (mounted) toast(context, ok);
      _open(dir);
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<String?> _ask(String title, String label, [String initial = '']) {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.card,
        title: Text(title),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: InputDecoration(labelText: label),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Aceptar')),
        ],
      ),
    );
  }

  Future<void> _newFile() async {
    final n = await _ask('Archivo nuevo', 'Nombre del archivo');
    if (n == null || n.isEmpty || !mounted) return;
    try {
      await serverCall(context, () => Api.i.post('/servers/$id/files/write', {'file': _join(n), 'content': '', 'create': true}));
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => _Editor(serverId: id, file: _join(n)),
        ),
      );
      _open(dir);
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  void _menu(Map<String, dynamic> f) {
    final name = '${f['name']}';
    showModalBottomSheet(
      context: context,
      backgroundColor: C.card,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            ListTile(
              leading: const Icon(LucideIcons.pencil),
              title: const Text('Cambiar nombre'),
              onTap: () async {
                Navigator.pop(ctx);
                final n = await _ask('Cambiar nombre', 'Nombre nuevo', name);
                if (n != null && n.isNotEmpty && n != name)
                  _action({
                    'action': 'rename',
                    'files': [name],
                    'name': n,
                  }, 'Nombre cambiado');
              },
            ),
            if (f['directory'] != true && RegExp(r'\.(zip|tar|gz|tgz|rar|7z)$', caseSensitive: false).hasMatch(name))
              ListTile(
                leading: const Icon(LucideIcons.packageOpen),
                title: const Text('Descomprimir aquí'),
                onTap: () {
                  Navigator.pop(ctx);
                  _action({
                    'action': 'decompress',
                    'files': [name],
                    'name': name,
                  }, 'Descomprimido');
                },
              ),
            ListTile(
              leading: const Icon(LucideIcons.trash2, color: Color(0xFFEF4444)),
              title: const Text('Borrar', style: TextStyle(color: Color(0xFFEF4444))),
              onTap: () async {
                Navigator.pop(ctx);
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    backgroundColor: C.card,
                    title: Text('¿Borrar «$name»?'),
                    content: const Text('No se puede deshacer.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Borrar')),
                    ],
                  ),
                );
                if (ok == true)
                  _action({
                    'action': 'delete',
                    'files': [name],
                  }, 'Borrado');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final parts = dir.isEmpty ? <String>[] : dir.split('/');
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: C.pink,
        onPressed: () => showModalBottomSheet(
          context: context,
          backgroundColor: C.card,
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(LucideIcons.filePlus),
                  title: const Text('Archivo nuevo'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _newFile();
                  },
                ),
                ListTile(
                  leading: const Icon(LucideIcons.folderPlus),
                  title: const Text('Carpeta nueva'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final n = await _ask('Carpeta nueva', 'Nombre de la carpeta');
                    if (n != null && n.isNotEmpty) _action({'action': 'mkdir', 'name': n}, 'Carpeta creada');
                  },
                ),
              ],
            ),
          ),
        ),
        child: const Icon(LucideIcons.plus, color: Colors.white),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                TextButton.icon(onPressed: () => _open(''), icon: const Icon(LucideIcons.house, size: 16), label: const Text('Inicio')),
                for (var i = 0; i < parts.length; i++) ...[
                  const Center(child: Icon(LucideIcons.chevronRight, size: 14, color: C.muted)),
                  TextButton(onPressed: () => _open(parts.sublist(0, i + 1).join('/')), child: Text(parts[i])),
                ],
              ],
            ),
          ),
          Expanded(
            child: items == null
                ? Center(
                    child: error != null
                        ? Padding(
                            padding: const EdgeInsets.all(28),
                            child: Text(
                              error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: C.muted),
                            ),
                          )
                        : const CircularProgressIndicator(),
                  )
                : RefreshIndicator(
                    onRefresh: () => _open(dir),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 90),
                      children: [
                        if (dir.isNotEmpty)
                          ListTile(
                            leading: const Icon(LucideIcons.cornerLeftUp, color: C.muted),
                            title: const Text('..'),
                            onTap: () => _open(parts.length > 1 ? parts.sublist(0, parts.length - 1).join('/') : ''),
                          ),
                        if (items!.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'Esta carpeta está vacía.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: C.muted),
                            ),
                          ),
                        for (final f in items!)
                          ListTile(
                            leading: Icon(f['directory'] == true ? LucideIcons.folder : LucideIcons.fileText, color: f['directory'] == true ? C.pink : C.muted),
                            title: Text('${f['name']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text(
                              [
                                if (f['directory'] != true) _bytes(f['size'] as num? ?? 0),
                                if (_fecha(f['modified'] as String?).isNotEmpty) _fecha(f['modified'] as String?),
                                if (f['directory'] != true && languageOf('${f['name']}') != null) languageName(languageOf('${f['name']}')),
                              ].join(' · '),
                              style: const TextStyle(color: C.muted, fontSize: 12),
                            ),
                            trailing: f['private'] == true
                                ? const Icon(LucideIcons.lock, size: 16, color: C.muted)
                                : IconButton(icon: const Icon(LucideIcons.ellipsisVertical, size: 18), onPressed: () => _menu(f)),
                            onLongPress: f['private'] == true ? null : () => _menu(f),
                            onTap: () {
                              if (f['directory'] == true) {
                                _open(_join('${f['name']}'));
                              } else if (f['private'] == true) {
                                toast(context, 'Este archivo es privado y no se abre desde aquí.');
                              } else {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => _Editor(serverId: id, file: _join('${f['name']}')),
                                  ),
                                ).then((_) => _open(dir));
                              }
                            },
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Editor extends StatefulWidget {
  const _Editor({required this.serverId, required this.file});
  final int serverId;
  final String file;
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final lang = languageOf(widget.file);
  late final c = CodeController(lang: lang);
  final scroll = ScrollController();
  String? error;
  bool loading = true;
  bool saving = false;
  String original = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await serverCall(context, () => Api.i.get('/servers/${widget.serverId}/files/contents?file=${Uri.encodeQueryComponent(widget.file)}'));
      original = '${r['content'] ?? ''}';
      c.text = original;
    } on ApiError catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Sin conexión. Revisa internet.';
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _save() async {
    setState(() => saving = true);
    try {
      await serverCall(context, () => Api.i.post('/servers/${widget.serverId}/files/write', {'file': widget.file, 'content': c.text}));
      original = c.text;
      if (mounted) toast(context, 'Guardado');
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.file.split('/').last, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(
            languageName(lang),
            style: const TextStyle(fontFamily: 'Inter', fontSize: 11.5, fontWeight: FontWeight.w600, color: C.muted, letterSpacing: 0),
          ),
        ],
      ),
      actions: [
        if (error == null && !loading)
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: FilledButton.icon(onPressed: saving ? null : _save, icon: const Icon(LucideIcons.save, size: 16), label: const Text('Guardar')),
          ),
      ],
    ),
    body: loading
        ? const Center(child: Cargando())
        : error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: C.muted),
              ),
            ),
          )
        : Padding(
            padding: const EdgeInsets.all(12),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0C0A09),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: C.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: TextField(
                controller: c,
                scrollController: scroll,
                maxLines: null,
                expands: true,
                autocorrect: false,
                enableSuggestions: false,
                smartDashesType: SmartDashesType.disabled,
                smartQuotesType: SmartQuotesType.disabled,
                keyboardType: TextInputType.multiline,
                textAlignVertical: TextAlignVertical.top,
                style: const TextStyle(fontFamily: 'monospace', fontFamilyFallback: ['Menlo', 'Consolas', 'Courier New'], fontSize: 13, height: 1.45),
                decoration: const InputDecoration(border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, contentPadding: EdgeInsets.all(12)),
              ),
            ),
          ),
  );
}

/* ------------------------------------------------------------------- uso */

class _Uso extends StatefulWidget {
  const _Uso({required this.server});
  final Map<String, dynamic> server;
  @override
  State<_Uso> createState() => _UsoState();
}

class _UsoState extends State<_Uso> with AutomaticKeepAliveClientMixin {
  String range = '24h';
  Key key = UniqueKey();

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final id = widget.server['id'];
    final limits = widget.server['limits'] as Map<String, dynamic>? ?? {};
    return Loader<Map<String, dynamic>>(
      key: key,
      load: () => serverCall(context, () => Api.i.get('/servers/$id/usage/history?range=$range')),
      builder: (context, d, reload) {
        final pts = (d['points'] as List? ?? []).cast<Map<String, dynamic>>();
        List<double?> col(String k) => pts.map((p) => (p[k] as num?)?.toDouble()).toList();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: '24h', label: Text('24 horas')),
                ButtonSegment(value: '7d', label: Text('7 días')),
              ],
              selected: {range},
              onSelectionChanged: (s) => setState(() {
                range = s.first;
                key = UniqueKey();
              }),
            ),
            const SizedBox(height: 16),
            _Chart(title: 'CPU', unit: '%', values: col('cpu'), max: (limits['cpu'] as num?)?.toDouble()),
            const SizedBox(height: 12),
            _Chart(title: 'RAM', unit: 'MB', values: col('memory'), max: (limits['memory'] as num?)?.toDouble()),
            const SizedBox(height: 12),
            _Chart(title: 'Disco', unit: 'MB', values: col('disk'), max: (limits['disk'] as num?)?.toDouble()),
            const SizedBox(height: 10),
            const Text('Los huecos son ratos en que el servidor estaba apagado.', style: TextStyle(color: C.muted, fontSize: 12)),
          ],
        );
      },
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart({required this.title, required this.unit, required this.values, this.max});
  final String title;
  final String unit;
  final List<double?> values;
  final double? max;

  @override
  Widget build(BuildContext context) {
    final real = values.whereType<double>().toList();
    final last = real.isEmpty ? null : real.last;
    final peak = real.isEmpty ? 0.0 : real.reduce(math.max);
    final top = (max != null && max! > 0) ? max! : (peak <= 0 ? 1.0 : peak * 1.15);
    String f(double v) => unit == 'MB' ? _mb(v) : '${v.toStringAsFixed(0)} $unit';
    return Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              Text(last == null ? 'Sin datos' : 'Ahora ${f(last)} · máx. ${f(peak)}', style: const TextStyle(color: C.muted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 110,
            width: double.infinity,
            child: CustomPaint(painter: _LinePainter(values, top, C.pink)),
          ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.v, this.top, this.color);
  final List<double?> v;
  final double top;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = C.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = size.height * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (v.length < 2) return;
    final line = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: .30), color.withValues(alpha: 0)]).createShader(Offset.zero & size);
    Path? p;
    Path? a;
    double? lastX;
    void close() {
      if (p != null && a != null && lastX != null) {
        canvas.drawPath(
          a!
            ..lineTo(lastX, size.height)
            ..close(),
          fill,
        );
        canvas.drawPath(p!, line);
      }
      p = null;
      a = null;
    }

    for (var i = 0; i < v.length; i++) {
      final x = size.width * i / (v.length - 1);
      final val = v[i];
      if (val == null) {
        close();
        continue;
      }
      final y = size.height - (val / top).clamp(0.0, 1.0) * size.height;
      if (p == null) {
        p = Path()..moveTo(x, y);
        a = Path()
          ..moveTo(x, size.height)
          ..lineTo(x, y);
      } else {
        p!.lineTo(x, y);
        a!.lineTo(x, y);
      }
      lastX = x;
    }
    close();
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => old.v != v || old.top != top;
}
