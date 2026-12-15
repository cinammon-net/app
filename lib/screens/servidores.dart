import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';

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
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Tienes el bloqueo de seguridad activo. Escribe tu código para abrir tus servidores durante 30 minutos.', style: TextStyle(color: C.muted)),
          const SizedBox(height: 14),
          TextField(
            controller: ctrl,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: 'Código', errorText: error),
            onSubmitted: (_) => Navigator.of(ctx).pop(null),
          ),
        ]),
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

String _mb(num mb) => mb >= 1024 ? '${(mb / 1024).toStringAsFixed(mb >= 10240 ? 0 : 1)} GB' : '${mb.round()} MB';
String _bytes(num b) => _mb(b / 1048576);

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
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
    ]),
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

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Servidores', style: TextStyle(fontWeight: FontWeight.w800))),
        body: Loader<Map<String, dynamic>>(
          key: key,
          load: () => Api.i.get('/servers?scope=$scope'),
          builder: (context, d, reload) {
            final list = (d['servers'] as List? ?? []).cast<Map<String, dynamic>>();
            return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
              if (d['staff'] == true)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'mine', label: Text('Míos'), icon: Icon(LucideIcons.user)),
                      ButtonSegment(value: 'all', label: Text('Todos'), icon: Icon(LucideIcons.server)),
                    ],
                    selected: {scope},
                    onSelectionChanged: (s) => setState(() {
                      scope = s.first;
                      key = UniqueKey();
                    }),
                  ),
                ),
              if (list.isEmpty)
                Box(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Todavía no tienes servidores', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 4),
                    const Text('Crea uno en la tienda: hay planes gratis con cinetas.', style: TextStyle(color: C.muted)),
                    const SizedBox(height: 12),
                    FilledButton.icon(onPressed: () => openStore(context, 'store'), icon: const Icon(LucideIcons.store), label: const Text('Ir a la tienda')),
                  ]),
                ),
              for (final s in list) _ServerCard(s: s, onBack: reload),
            ]);
          },
        ),
      );
}

class _ServerCard extends StatefulWidget {
  const _ServerCard({required this.s, required this.onBack});
  final Map<String, dynamic> s;
  final Future<void> Function() onBack;
  @override
  State<_ServerCard> createState() => _ServerCardState();
}

class _ServerCardState extends State<_ServerCard> {
  Map<String, dynamic>? usage;
  Timer? t;

  @override
  void initState() {
    super.initState();
    _usage();
    t = Timer.periodic(const Duration(seconds: 15), (_) => _usage());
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Box(
        onTap: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => ServidorScreen(server: s)));
          widget.onBack();
        },
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 46,
                height: 46,
                color: C.tint,
                child: s['icon'] != null
                    ? Image.network('${s['icon']}', fit: BoxFit.cover, errorBuilder: (_, _, _) => Icon(_catIcon('${s['category']}'), color: C.pink))
                    : Icon(_catIcon('${s['category']}'), color: C.pink),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${s['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Text('${s['game']} · ${s['plan']}${s['mine'] == true ? '' : ' · de ${s['owner']}'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 13)),
              ]),
            ),
            _statePill(state),
          ]),
          if (u != null && state == 'running') ...[
            const SizedBox(height: 12),
            Row(children: [
              _mini(LucideIcons.cpu, '${(u['cpu_absolute'] as num).toStringAsFixed(0)} %'),
              _mini(LucideIcons.memoryStick, '${_bytes(u['memory_bytes'] as num)}${(limits['memory'] ?? 0) > 0 ? ' / ${_mb(limits['memory'] as num)}' : ''}'),
              if (players != null) _mini(LucideIcons.users, '${players['online']} / ${players['max']}'),
            ]),
          ],
          if (s['address'] != null) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: '${s['address']}'));
                toast(context, 'Dirección copiada');
              },
              child: Row(children: [
                const Icon(LucideIcons.copy, size: 14, color: C.muted),
                const SizedBox(width: 6),
                Flexible(child: Text('${s['address']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 13, fontFamily: 'monospace'))),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _mini(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 15, color: C.pink),
          const SizedBox(width: 5),
          Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      );
}

/* ------------------------------------------------------------------ un servidor */

class ServidorScreen extends StatelessWidget {
  const ServidorScreen({super.key, required this.server});
  final Map<String, dynamic> server;

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text('${server['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              IconButton(tooltip: 'Abrir en la web', onPressed: () => openUrl(context, '${server['web']}'), icon: const Icon(LucideIcons.globe, size: 20)),
            ],
            bottom: TabBar(
              indicatorColor: C.pink,
              labelColor: C.pink,
              unselectedLabelColor: C.muted,
              tabs: const [
                Tab(icon: Icon(LucideIcons.terminal, size: 18), text: 'Consola'),
                Tab(icon: Icon(LucideIcons.folder, size: 18), text: 'Archivos'),
                Tab(icon: Icon(LucideIcons.chartLine, size: 18), text: 'Uso'),
              ],
            ),
          ),
          body: TabBarView(children: [
            _Consola(server: server),
            _Archivos(server: server),
            _Uso(server: server),
          ]),
        ),
      );
}

/* ---------------------------------------------------------------- consola */

class _Consola extends StatefulWidget {
  const _Consola({required this.server});
  final Map<String, dynamic> server;
  @override
  State<_Consola> createState() => _ConsolaState();
}

class _ConsolaState extends State<_Consola> with AutomaticKeepAliveClientMixin {
  Map<String, dynamic>? d;
  String? error;
  Timer? t;
  bool sending = false;
  final cmd = TextEditingController();
  final scroll = ScrollController();
  bool stick = true;

  int get id => widget.server['id'] as int;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load(first: true);
    t = Timer.periodic(const Duration(seconds: 3), (_) => _load());
    scroll.addListener(() => stick = scroll.position.pixels >= scroll.position.maxScrollExtent - 40);
  }

  @override
  void dispose() {
    t?.cancel();
    scroll.dispose();
    cmd.dispose();
    super.dispose();
  }

  Future<void> _load({bool first = false}) async {
    try {
      final r = first ? await serverCall(context, () => Api.i.get('/servers/$id/runtime')) : await Api.i.get('/servers/$id/runtime');
      if (!mounted) return;
      setState(() {
        d = r;
        error = null;
      });
      if (stick) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
        });
      }
    } on ApiError catch (e) {
      if (mounted) setState(() => error = e.message);
      if (e.status == 403 || e.status == 423) t?.cancel();
    } catch (_) {
      if (mounted && d == null) setState(() => error = 'Sin conexión. Revisa internet.');
    }
  }

  Future<void> _power(String a) async {
    if (a == 'kill') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: C.card,
          title: const Text('¿Forzar el apagado?'),
          content: const Text('Se corta de golpe, sin guardar. Úsalo solo si no se apaga normal.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Forzar')),
          ],
        ),
      );
      if (ok != true) return;
    }
    try {
      await serverCall(context, () => Api.i.post('/servers/$id/power', {'action': a}));
      if (mounted) {
        toast(context, switch (a) { 'start' => 'Encendiendo…', 'restart' => 'Reiniciando…', 'stop' => 'Apagando…', _ => 'Apagado forzado' });
      }
      _load();
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _send() async {
    final c = cmd.text.trim();
    if (c.isEmpty || sending) return;
    setState(() => sending = true);
    try {
      await serverCall(context, () => Api.i.post('/servers/$id/command', {'command': c}));
      cmd.clear();
      stick = true;
      Future.delayed(const Duration(milliseconds: 600), _load);
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  static final _ansi = RegExp(r'\x1B\[[0-9;?]*[ -/]*[@-~]');

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (d == null) {
      return Center(
        child: error != null
            ? Padding(padding: const EdgeInsets.all(28), child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: C.muted)))
            : const CircularProgressIndicator(),
      );
    }
    final state = '${d!['state']}';
    final u = d!['utilization'] as Map<String, dynamic>?;
    final limits = widget.server['limits'] as Map<String, dynamic>? ?? {};
    final logs = '${d!['logs'] ?? ''}'.replaceAll(_ansi, '');
    final on = state == 'running' || state == 'starting';
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(children: [
          Row(children: [
            _statePill(state),
            const Spacer(),
            if (!on) FilledButton.icon(onPressed: () => _power('start'), icon: const Icon(LucideIcons.play, size: 16), label: const Text('Encender')),
            if (on && MediaQuery.sizeOf(context).width >= 480) ...[
              OutlinedButton.icon(onPressed: () => _power('restart'), icon: const Icon(LucideIcons.rotateCw, size: 16), label: const Text('Reiniciar')),
              const SizedBox(width: 8),
              FilledButton.icon(onPressed: () => _power('stop'), icon: const Icon(LucideIcons.square, size: 16), label: const Text('Apagar')),
              IconButton(tooltip: 'Forzar apagado', onPressed: () => _power('kill'), icon: const Icon(LucideIcons.zap, size: 18, color: C.muted)),
            ] else if (on) ...[
              // Móvil: solo iconos, que no caben los tres botones con texto
              IconButton.outlined(tooltip: 'Reiniciar', onPressed: () => _power('restart'), icon: const Icon(LucideIcons.rotateCw, size: 18)),
              const SizedBox(width: 6),
              IconButton.filled(tooltip: 'Apagar', onPressed: () => _power('stop'), icon: const Icon(LucideIcons.square, size: 18)),
              IconButton(tooltip: 'Forzar apagado', onPressed: () => _power('kill'), icon: const Icon(LucideIcons.zap, size: 18, color: C.muted)),
            ],
          ]),
          if (u != null) ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _Gauge(icon: LucideIcons.cpu, label: 'CPU', value: '${(u['cpu_absolute'] as num? ?? 0).toStringAsFixed(0)} %', pct: limits['cpu'] != null && (limits['cpu'] as num) > 0 ? (u['cpu_absolute'] as num? ?? 0) / (limits['cpu'] as num) : null)),
              const SizedBox(width: 8),
              Expanded(child: _Gauge(icon: LucideIcons.memoryStick, label: 'RAM', value: _bytes(u['memory_bytes'] as num? ?? 0), pct: (limits['memory'] ?? 0) > 0 ? (u['memory_bytes'] as num? ?? 0) / 1048576 / (limits['memory'] as num) : null)),
              const SizedBox(width: 8),
              Expanded(child: _Gauge(icon: LucideIcons.hardDrive, label: 'Disco', value: _bytes(u['disk_bytes'] as num? ?? 0), pct: (limits['disk'] ?? 0) > 0 ? (u['disk_bytes'] as num? ?? 0) / 1048576 / (limits['disk'] as num) : null)),
            ]),
          ],
        ]),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: const Color(0xFF07040C), borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
          child: SelectionArea(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.all(12),
              children: [Text(logs.isEmpty ? 'La consola está vacía.' : logs, style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, height: 1.35, color: Color(0xFFD4D4DE)))],
            ),
          ),
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: cmd,
                enabled: on,
                onSubmitted: (_) => _send(),
                style: const TextStyle(fontFamily: 'monospace'),
                decoration: InputDecoration(hintText: on ? 'Escribe un comando…' : 'Enciende el servidor para mandar comandos', prefixIcon: const Icon(LucideIcons.chevronRight, size: 18), isDense: true),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(onPressed: on && !sending ? _send : null, icon: const Icon(LucideIcons.send, size: 18)),
          ]),
        ),
      ),
    ]);
  }
}

class _Gauge extends StatelessWidget {
  const _Gauge({required this.icon, required this.label, required this.value, this.pct});
  final IconData icon;
  final String label;
  final String value;
  final double? pct;
  @override
  Widget build(BuildContext context) {
    final p = pct == null ? null : pct!.clamp(0.0, 1.0);
    final color = p == null || p < .7 ? C.pink : (p < .9 ? const Color(0xFFF59E0B) : const Color(0xFFEF4444));
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(icon, size: 14, color: C.muted), const SizedBox(width: 5), Text(label, style: const TextStyle(color: C.muted, fontSize: 12))]),
        const SizedBox(height: 4),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
        if (p != null) ...[
          const SizedBox(height: 6),
          ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: p, minHeight: 4, color: color, backgroundColor: C.line)),
        ],
      ]),
    );
  }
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
        content: TextField(controller: c, autofocus: true, decoration: InputDecoration(labelText: label), onSubmitted: (v) => Navigator.pop(ctx, v.trim())),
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
      await Navigator.push(context, MaterialPageRoute(builder: (_) => _Editor(serverId: id, file: _join(n))));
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
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800))),
          ListTile(
            leading: const Icon(LucideIcons.pencil),
            title: const Text('Cambiar nombre'),
            onTap: () async {
              Navigator.pop(ctx);
              final n = await _ask('Cambiar nombre', 'Nombre nuevo', name);
              if (n != null && n.isNotEmpty && n != name) _action({'action': 'rename', 'files': [name], 'name': n}, 'Nombre cambiado');
            },
          ),
          if (f['directory'] != true && RegExp(r'\.(zip|tar|gz|tgz|rar|7z)$', caseSensitive: false).hasMatch(name))
            ListTile(
              leading: const Icon(LucideIcons.packageOpen),
              title: const Text('Descomprimir aquí'),
              onTap: () {
                Navigator.pop(ctx);
                _action({'action': 'decompress', 'files': [name], 'name': name}, 'Descomprimido');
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
              if (ok == true) _action({'action': 'delete', 'files': [name]}, 'Borrado');
            },
          ),
        ]),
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
            child: Column(mainAxisSize: MainAxisSize.min, children: [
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
            ]),
          ),
        ),
        child: const Icon(LucideIcons.plus, color: Colors.white),
      ),
      body: Column(children: [
        SizedBox(
          height: 46,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            TextButton.icon(onPressed: () => _open(''), icon: const Icon(LucideIcons.house, size: 16), label: const Text('Inicio')),
            for (var i = 0; i < parts.length; i++) ...[
              const Center(child: Icon(LucideIcons.chevronRight, size: 14, color: C.muted)),
              TextButton(onPressed: () => _open(parts.sublist(0, i + 1).join('/')), child: Text(parts[i])),
            ],
          ]),
        ),
        Expanded(
          child: items == null
              ? Center(child: error != null ? Padding(padding: const EdgeInsets.all(28), child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: C.muted))) : const CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: () => _open(dir),
                  child: ListView(padding: const EdgeInsets.fromLTRB(8, 0, 8, 90), children: [
                    if (dir.isNotEmpty)
                      ListTile(
                        leading: const Icon(LucideIcons.cornerLeftUp, color: C.muted),
                        title: const Text('..'),
                        onTap: () => _open(parts.length > 1 ? parts.sublist(0, parts.length - 1).join('/') : ''),
                      ),
                    if (items!.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Esta carpeta está vacía.', textAlign: TextAlign.center, style: TextStyle(color: C.muted))),
                    for (final f in items!)
                      ListTile(
                        leading: Icon(f['directory'] == true ? LucideIcons.folder : LucideIcons.fileText, color: f['directory'] == true ? C.pink : C.muted),
                        title: Text('${f['name']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: f['directory'] == true ? null : Text(_bytes(f['size'] as num? ?? 0), style: const TextStyle(color: C.muted, fontSize: 12)),
                        trailing: f['private'] == true ? const Icon(LucideIcons.lock, size: 16, color: C.muted) : IconButton(icon: const Icon(LucideIcons.ellipsisVertical, size: 18), onPressed: () => _menu(f)),
                        onLongPress: f['private'] == true ? null : () => _menu(f),
                        onTap: () {
                          if (f['directory'] == true) {
                            _open(_join('${f['name']}'));
                          } else if (f['private'] == true) {
                            toast(context, 'Este archivo es privado y no se abre desde aquí.');
                          } else {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => _Editor(serverId: id, file: _join('${f['name']}')))).then((_) => _open(dir));
                          }
                        },
                      ),
                  ]),
                ),
        ),
      ]),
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
  final c = TextEditingController();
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
          title: Text(widget.file.split('/').last, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            if (error == null && !loading)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: FilledButton.icon(onPressed: saving ? null : _save, icon: const Icon(LucideIcons.save, size: 16), label: const Text('Guardar')),
              ),
          ],
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(child: Padding(padding: const EdgeInsets.all(28), child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: C.muted))))
                : Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      controller: c,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.4),
                      decoration: const InputDecoration(border: OutlineInputBorder(), filled: true, fillColor: Color(0xFF07040C)),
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
        return ListView(padding: const EdgeInsets.all(16), children: [
          SegmentedButton<String>(
            segments: const [ButtonSegment(value: '24h', label: Text('24 horas')), ButtonSegment(value: '7d', label: Text('7 días'))],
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
        ]);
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
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const Spacer(),
          Text(last == null ? 'Sin datos' : 'Ahora ${f(last)} · máx. ${f(peak)}', style: const TextStyle(color: C.muted, fontSize: 12)),
        ]),
        const SizedBox(height: 10),
        SizedBox(height: 110, width: double.infinity, child: CustomPaint(painter: _LinePainter(values, top, C.pink))),
      ]),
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
    final fill = Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: .30), color.withValues(alpha: 0)]).createShader(Offset.zero & size);
    Path? p;
    Path? a;
    double? lastX;
    void close() {
      if (p != null && a != null && lastX != null) {
        canvas.drawPath(a!..lineTo(lastX, size.height)..close(), fill);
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
