import 'dart:async';

import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';
import '../ui.dart';
import 'servidores.dart' show serverCall;
import '../i18n.dart';

/// Consola de un servidor, igual que la de la web (panel.cinammon.net/servers/{id}/console):
/// título con Iniciar · Reiniciar · Detener, datos del servidor, ventana de terminal con el logo
/// de Cinammon, colores de la consola, comandos rápidos y barra para escribir con historial.
class Consola extends StatefulWidget {
  const Consola({super.key, required this.server});
  final Map<String, dynamic> server;
  @override
  State<Consola> createState() => _ConsolaState();
}

/// Colores de la terminal, como en la web. El primero sigue a la temporada.
Map<String, List<Color>> get _themes => {
  'temporada': [C.pink, C.purple, C.amber],
  'cyan': const [Color(0xFF22D3EE), Color(0xFFA78BFA), Color(0xFFF472B6)],
  'matrix': const [Color(0xFF4ADE80), Color(0xFF22D3EE), Color(0xFFA3E635)],
  'sunset': const [Color(0xFFFB923C), Color(0xFFF472B6), Color(0xFFFACC15)],
  'hielo': const [Color(0xFF93C5FD), Color(0xFFE0F2FE), Color(0xFFA5B4FC)],
};

const _mono = 'monospace';
const _monoFallback = ['Menlo', 'Consolas', 'DejaVu Sans Mono', 'Courier New'];

class _ConsolaState extends State<Consola> with AutomaticKeepAliveClientMixin {
  Map<String, dynamic>? d;
  String? error;
  Timer? t;
  bool sending = false;
  String? powering; // botón de encendido en curso (reporte #12: no se veía que estaba haciendo algo)
  bool auto = true;
  bool expanded = false;
  String theme = 'temporada';
  DateTime? clearedAt;
  String clearedLogs = '';
  final cmd = TextEditingController();
  final focus = FocusNode();
  final scroll = ScrollController();
  final history = <String>[];
  int hIndex = -1;

  int get id => widget.server['id'] as int;
  String get slug {
    final s = '${widget.server['name'] ?? 'servidor'}'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
    return s.isEmpty ? 'servidor' : (s.length > 18 ? s.substring(0, 18) : s);
  }

  List<Color> get tc => _themes[theme] ?? _themes['temporada']!;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final v = p.getString('consola.tema');
      if (v != null && _themes.containsKey(v) && mounted) setState(() => theme = v);
    });
    _load(first: true);
    t = Timer.periodic(const Duration(seconds: 3), (_) => _load());
    scroll.addListener(() {
      if (!scroll.hasClients) return;
      final atEnd = scroll.position.pixels >= scroll.position.maxScrollExtent - 40;
      if (!atEnd && auto && scroll.position.userScrollDirection != ScrollDirection.idle) setState(() => auto = false);
    });
  }

  @override
  void dispose() {
    t?.cancel();
    scroll.dispose();
    cmd.dispose();
    focus.dispose();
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
      if (auto) _toEnd();
    } on ApiError catch (e) {
      if (mounted) setState(() => error = e.message);
      if (e.status == 403 || e.status == 423) t?.cancel();
    } catch (_) {
      if (mounted && d == null) setState(() => error = 'Sin conexión. Revisa internet.');
    }
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
  });

  Future<void> _power(String a) async {
    if (a == 'kill' || a == 'stop') {
      final kill = a == 'kill';
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: C.card,
          title: Text(kill ? '¿Forzar el apagado?' : '¿Detener el servidor?'),
          content: Text(kill ? 'Se corta de golpe, sin guardar. Úsalo solo si no se apaga normal.' : 'Se apagará y la gente conectada saldrá del servidor.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444), foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(c, true),
              child: Text(kill ? 'Forzar' : 'Detener'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    if (powering != null) return;
    setState(() => powering = a);
    try {
      await serverCall(context, () => Api.i.post('/servers/$id/power', {'action': a}));
      if (mounted)
        toast(context, switch (a) {
          'start' => 'Iniciando…',
          'restart' => 'Reiniciando…',
          'stop' => 'Deteniendo…',
          _ => 'Apagado forzado',
        });
      _load();
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => powering = null);
    }
  }

  Future<void> _send([String? text]) async {
    final c = (text ?? cmd.text).trim();
    if (c.isEmpty || sending) return;
    setState(() => sending = true);
    try {
      await serverCall(context, () => Api.i.post('/servers/$id/command', {'command': c}));
      if (history.isEmpty || history.last != c) history.add(c);
      if (history.length > 50) history.removeAt(0);
      hIndex = -1;
      if (text == null) cmd.clear();
      auto = true;
      Future.delayed(const Duration(milliseconds: 600), _load);
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  void _hist(int dir) {
    if (history.isEmpty) return;
    hIndex = hIndex == -1 ? (dir < 0 ? history.length - 1 : -1) : hIndex + dir;
    if (hIndex >= history.length) hIndex = -1;
    if (hIndex < -1) hIndex = 0;
    cmd.text = hIndex == -1 ? '' : history[hIndex];
    cmd.selection = TextSelection.collapsed(offset: cmd.text.length);
  }

  String get _logs {
    final all = '${d?['logs'] ?? ''}';
    if (clearedAt == null) return all;
    // Tras «Limpiar» solo se ve lo que llega después (como en la web)
    return all.startsWith(clearedLogs) ? all.substring(clearedLogs.length).replaceFirst(RegExp(r'^\n'), '') : all;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (d == null) {
      return Center(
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
      );
    }
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final pad = wide ? 20.0 : 12.0;
    if (expanded) {
      return Padding(padding: EdgeInsets.all(pad), child: _terminal(wide, full: true));
    }
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(pad, pad, pad, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(wide),
            SizedBox(height: wide ? 18 : 12),
            _info(wide),
            SizedBox(height: wide ? 18 : 12),
            SizedBox(height: (box.maxHeight * (wide ? .78 : .82)).clamp(420.0, 900.0), child: _terminal(wide)),
          ],
        ),
      ),
    );
  }

  /* -------------------------------------------------- título y botones */

  Widget _header(bool wide) {
    final state = '${d!['state']}';
    final on = state == 'running' || state == 'starting';
    final stopping = state == 'stopping';
    final title = Text(
      'CONSOLA',
      style: TextStyle(
        fontSize: wide ? 30 : 24,
        fontWeight: FontWeight.w900,
        letterSpacing: 3,
        color: tc[0],
        shadows: [Shadow(color: tc[0].withValues(alpha: .45), blurRadius: 14)],
      ),
    );
    final buttons = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _powerBtn('Iniciar', LucideIcons.play, const Color(0xFF22C55E), on || stopping ? null : () => _power('start'), compact: !wide, action: 'start'),
        _powerBtn('Reiniciar', LucideIcons.rotateCw, C.text, on ? () => _power('restart') : null, compact: !wide, outline: true, action: 'restart'),
        stopping
            ? _powerBtn('Forzar', LucideIcons.zap, const Color(0xFFEF4444), () => _power('kill'), compact: !wide, action: 'kill')
            : _powerBtn('Detener', LucideIcons.square, const Color(0xFFEF4444), on ? () => _power('stop') : null, compact: !wide, onLong: on ? () => _power('kill') : null, action: 'stop'),
      ],
    );
    return Row(children: [title, const Spacer(), buttons]);
  }

  Widget _powerBtn(String label, IconData icon, Color color, VoidCallback? onTap, {bool compact = false, bool outline = false, VoidCallback? onLong, String? action}) {
    final busy = powering != null && (powering == action || (powering == 'kill' && action == 'stop'));
    if (powering != null) {
      onTap = null; // mientras va una orden, los botones esperan
      onLong = null;
    }
    final enabled = onTap != null || busy;
    final c = enabled ? color : color.withValues(alpha: .4);
    return Tooltip(
      message: onLong != null ? '$label (mantén pulsado para forzar el apagado)' : label,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLong,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(horizontal: compact ? 11 : 16, vertical: compact ? 9 : 10),
          decoration: BoxDecoration(
            color: outline ? Colors.transparent : c.withValues(alpha: enabled ? .14 : .06),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: outline ? C.line.withValues(alpha: enabled ? 1 : .5) : c.withValues(alpha: enabled ? .7 : .25),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              busy ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: c)) : Icon(icon, size: 16, color: c),
              if (!compact) ...[
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(color: c, fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /* -------------------------------------------------- datos del servidor */

  Widget _info(bool wide) {
    final s = widget.server;
    final state = '${d!['state']}';
    final u = d!['utilization'] as Map<String, dynamic>?;
    final l = s['limits'] as Map<String, dynamic>? ?? {};
    final up = (u?['uptime'] as num?)?.toInt();
    final stateLabel = switch (state) {
      'running' => 'En línea',
      'starting' => 'Iniciando',
      'stopping' => 'Deteniéndose',
      _ => 'Apagado',
    };
    final stateColor = switch (state) {
      'running' => const Color(0xFF4ADE80),
      'starting' || 'stopping' => C.amber,
      _ => const Color(0xFFF87171),
    };
    String mib(num? b) => b == null ? '—' : (b / 1048576).toStringAsFixed(1);
    final cpuLim = (l['cpu'] as num? ?? 0) > 0 ? '${l['cpu']} %' : '∞';
    final memLim = (l['memory'] as num? ?? 0) > 0 ? '${l['memory']} MiB' : '∞';
    final diskLim = (l['disk'] as num? ?? 0) > 0 ? '${((l['disk'] as num) / 1024).toStringAsFixed(1)} GiB' : '∞';
    final cells = <Widget>[
      _metric('Nombre', Text('${s['name']}', maxLines: 1, style: _val)),
      _metric(
        'Estado',
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: stateColor,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: stateColor, blurRadius: 6)],
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '$stateLabel${state == 'running' && up != null && up > 0 ? ' · ${_uptime(up)}' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _val.copyWith(color: stateColor),
              ),
            ),
          ],
        ),
      ),
      _metric(
        'Dirección',
        s['address'] == null
            ? Text('—', style: _val)
            : InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: '${s['address']}'));
                  toast(context, 'Dirección copiada.');
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text('${s['address']}', maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right, style: _val),
                    ),
                    const SizedBox(width: 6),
                    Icon(LucideIcons.copy, size: 14, color: tc[0]),
                  ],
                ),
              ),
      ),
      _metric('CPU', Text('${u == null ? '—' : (u['cpu_absolute'] as num? ?? 0).toStringAsFixed(2)} % / $cpuLim', style: _val)),
      _metric('Memoria', Text('${mib(u?['memory_bytes'] as num?)} MiB / $memLim', maxLines: 1, style: _val)),
      _metric('Almacenamiento', Text('${u == null ? '—' : ((u['disk_bytes'] as num? ?? 0) / 1073741824).toStringAsFixed(2)} GiB / $diskLim', maxLines: 1, style: _val)),
    ];
    final cols = wide ? 3 : 2;
    return Container(
      padding: EdgeInsets.all(wide ? 14 : 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0710),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tc[0].withValues(alpha: .35)),
      ),
      child: Column(
        children: [
          for (var r = 0; r < cells.length; r += cols) ...[
            if (r > 0) SizedBox(height: wide ? 10 : 8),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < cols; c++) ...[if (c > 0) SizedBox(width: wide ? 10 : 8), Expanded(child: r + c < cells.length ? cells[r + c] : const SizedBox())],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  TextStyle get _val => const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: C.text);

  Widget _metric(String label, Widget value) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final lab = Text(
      label.toUpperCase(),
      style: TextStyle(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700, color: tc[0]),
    );
    return Container(
      padding: EdgeInsets.symmetric(horizontal: wide ? 16 : 12, vertical: wide ? 16 : 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .35),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: tc[0].withValues(alpha: .25)),
      ),
      child: wide
          ? Row(
              children: [
                lab,
                const SizedBox(width: 12),
                Expanded(
                  child: Align(alignment: Alignment.centerRight, child: value),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                lab,
                const SizedBox(height: 4),
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: value),
              ],
            ),
    );
  }

  /* -------------------------------------------------- terminal */

  Widget _terminal(bool wide, {bool full = false}) {
    final state = '${d!['state']}';
    final running = state == 'running';
    final on = running || state == 'starting';
    final logs = _logs;
    final lines = logs.isEmpty ? 0 : '\n'.allMatches(logs).length + 1;
    final bot = '${widget.server['category']}'.toLowerCase().contains('bot') || '${widget.server['game']}'.toLowerCase().contains('discord');
    final quick = bot ? ['status', 'test', 'ping', 'ayuda', 'stop'] : ['status', 'help', 'info', 'stop'];
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF07050C),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: full ? tc[0] : tc[0].withValues(alpha: .4)),
        boxShadow: [
          BoxShadow(
            color: tc[0].withValues(alpha: full ? .3 : .12),
            blurRadius: full ? 60 : 30,
          ),
        ],
      ),
      child: Column(
        children: [
          // Barra de la ventana
          Container(
            padding: EdgeInsets.symmetric(horizontal: wide ? 16 : 10, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFF0D0915),
              border: Border(bottom: BorderSide(color: tc[0].withValues(alpha: .25))),
            ),
            child: Row(
              children: [
                for (final c in const [Color(0xFFFF5F56), Color(0xFFFFBD2E), Color(0xFF27C93F)]) ...[
                  Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                ],
                const SizedBox(width: 6),
                Icon(LucideIcons.terminal, size: 14, color: tc[0]),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'cinammon@$slug:~\$',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: _mono, fontFamilyFallback: _monoFallback, fontSize: 12.5, fontWeight: FontWeight.w700, color: C.text),
                  ),
                ),
                if (wide) ...[const SizedBox(width: 10), _livePill(state), const SizedBox(width: 10), Text('$lines líneas', style: const TextStyle(fontSize: 12, color: C.muted))],
                const Spacer(),
                if (wide) ...[
                  for (final e in _themes.entries)
                    Padding(
                      padding: const EdgeInsets.only(left: 5),
                      child: Tooltip(
                        message: e.key == 'temporada' ? 'Colores de la temporada' : e.key,
                        child: InkWell(
                          onTap: () {
                            setState(() => theme = e.key);
                            SharedPreferences.getInstance().then((p) => p.setString('consola.tema', e.key));
                          },
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(colors: e.value),
                              border: theme == e.key ? Border.all(color: Colors.white, width: 2) : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                ],
                _tool(LucideIcons.copy, 'Copiar', () {
                  Clipboard.setData(ClipboardData(text: logs.replaceAll(_ansi, '')));
                  toast(context, 'Consola copiada.');
                }, wide),
                _tool(clearedAt == null ? LucideIcons.trash2 : LucideIcons.rotateCcw, clearedAt == null ? 'Limpiar' : 'Restaurar', () {
                  setState(() {
                    if (clearedAt == null) {
                      clearedAt = DateTime.now();
                      clearedLogs = '${d?['logs'] ?? ''}';
                    } else {
                      clearedAt = null;
                      clearedLogs = '';
                    }
                  });
                }, wide),
                _tool(full ? LucideIcons.minimize2 : LucideIcons.maximize2, full ? 'Reducir' : 'Expandir', () => setState(() => expanded = !expanded), wide),
                _tool(
                  LucideIcons.arrowDownToLine,
                  'Auto-scroll',
                  () {
                    setState(() => auto = !auto);
                    if (auto) _toEnd();
                  },
                  wide,
                  active: auto,
                ),
              ],
            ),
          ),
          // Texto de la consola
          Expanded(
            child: SelectionArea(
              child: ListView(
                controller: scroll,
                padding: EdgeInsets.all(wide ? 22 : 12),
                children: [
                  _banner(state, wide),
                  if (clearedAt != null)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        '[Vista despejada. Los nuevos registros aparecerán aquí. Pulsa «Restaurar» para ver los anteriores]',
                        style: TextStyle(fontStyle: FontStyle.italic, color: C.muted, fontSize: 12),
                      ),
                    ),
                  Text.rich(
                    TextSpan(
                      children: [
                        ..._ansiSpans(logs.isEmpty && clearedAt == null ? (on ? 'Esperando registros…' : '') : logs),
                        if (running)
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: _Cursor(color: tc[0]),
                          ),
                      ],
                    ),
                    style: TextStyle(fontFamily: _mono, fontFamilyFallback: _monoFallback, fontSize: wide ? 13 : 11.5, height: 1.35, color: const Color(0xFFE5E5E5)),
                  ),
                ],
              ),
            ),
          ),
          // Rápidos y barra de comandos
          Container(
            padding: EdgeInsets.fromLTRB(wide ? 20 : 10, 10, wide ? 20 : 10, 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: tc[0].withValues(alpha: .2))),
              color: const Color(0xFF09060F),
            ),
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Icon(LucideIcons.zap, size: 12, color: C.muted),
                      const SizedBox(width: 4),
                      const Text(
                        'RÁPIDOS',
                        style: TextStyle(fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w700, color: C.muted),
                      ),
                      const SizedBox(width: 10),
                      for (final q in quick)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: on && !sending ? () => _send(q) : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: tc[0].withValues(alpha: .08),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: tc[0].withValues(alpha: .35)),
                              ),
                              child: Text(
                                '/$q',
                                style: TextStyle(fontFamily: _mono, fontFamilyFallback: _monoFallback, fontSize: 12, color: on ? tc[0] : tc[0].withValues(alpha: .4)),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(1.2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(colors: on ? tc : const [Color(0xFF334155), Color(0xFF1E293B)]),
                  ),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: wide ? 14 : 10, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFF07050D), borderRadius: BorderRadius.circular(11)),
                    child: Row(
                      children: [
                        if (wide)
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: 'cinammon@ ',
                                  style: TextStyle(color: tc[0].withValues(alpha: .8)),
                                ),
                                TextSpan(
                                  text: slug,
                                  style: TextStyle(color: tc[0]),
                                ),
                                const TextSpan(
                                  text: ' ~ ',
                                  style: TextStyle(color: C.muted),
                                ),
                              ],
                            ),
                            style: const TextStyle(fontFamily: _mono, fontFamilyFallback: _monoFallback, fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                        Text(
                          '❯ ',
                          style: TextStyle(fontFamily: _mono, fontFamilyFallback: _monoFallback, fontWeight: FontWeight.w900, color: tc[2]),
                        ),
                        Expanded(
                          child: CallbackShortcuts(
                            bindings: {const SingleActivator(LogicalKeyboardKey.arrowUp): () => _hist(-1), const SingleActivator(LogicalKeyboardKey.arrowDown): () => _hist(1)},
                            child: TextField(
                              controller: cmd,
                              focusNode: focus,
                              enabled: on,
                              onSubmitted: (_) {
                                _send();
                                focus.requestFocus();
                              },
                              cursorColor: tc[0],
                              style: const TextStyle(fontFamily: _mono, fontFamilyFallback: _monoFallback, fontSize: 13.5),
                              decoration: InputDecoration(
                                hintText: on ? (wide ? 'Escribe un comando… (list, tps, say, stop)' : 'Escribe un comando…') : 'Inicia el servidor para mandar comandos',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                filled: false,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ),
                        if (!wide && history.isNotEmpty)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: tr('Comando anterior'),
                            onPressed: on ? () => _hist(-1) : null,
                            icon: const Icon(LucideIcons.history, size: 17, color: C.muted),
                          ),
                        if (wide) ...[
                          _key('↑'),
                          const SizedBox(width: 3),
                          _key('↓'),
                          const SizedBox(width: 6),
                          const Text('historial', style: TextStyle(fontSize: 11, color: C.muted)),
                          const SizedBox(width: 12),
                        ],
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: on && !sending ? () => _send() : null,
                          child: Opacity(
                            opacity: on && !sending ? 1 : .35,
                            child: Container(
                              padding: EdgeInsets.symmetric(horizontal: wide ? 16 : 11, vertical: 9),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                gradient: LinearGradient(colors: [tc[0], tc[1]]),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(LucideIcons.send, size: 15, color: Color(0xFF07050D)),
                                  if (wide) ...[
                                    const SizedBox(width: 7),
                                    const Text(
                                      'Ejecutar',
                                      style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF07050D), fontSize: 13),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _key(String k) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: C.line),
    ),
    child: Text(k, style: const TextStyle(fontSize: 10, color: C.muted)),
  );

  Widget _tool(IconData icon, String label, VoidCallback onTap, bool wide, {bool active = false}) {
    final c = active ? tc[0] : C.text;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Tooltip(
        message: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(7),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: wide ? 10 : 7, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              color: active ? tc[0].withValues(alpha: .12) : Colors.transparent,
              border: Border.all(color: active ? tc[0].withValues(alpha: .6) : C.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: c),
                if (wide) ...[const SizedBox(width: 6), Text(label, style: TextStyle(fontSize: 12, color: c))],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _livePill(String state) {
    final (label, color) = switch (state) {
      'running' => ('EN LÍNEA', const Color(0xFF4ADE80)),
      'starting' => ('INICIANDO', C.amber),
      'stopping' => ('DETENIENDO', C.amber),
      _ => ('APAGADO', const Color(0xFFF87171)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: .5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: .8, color: color),
          ),
        ],
      ),
    );
  }

  /// Logo de Cinammon y datos del servidor arriba de los registros, como en la web.
  Widget _banner(String state, bool wide) {
    final running = state == 'running';
    final (label, color) = switch (state) {
      'running' => ('ONLINE', const Color(0xFF4ADE80)),
      'starting' => ('INICIANDO', C.amber),
      _ => ('OFFLINE', const Color(0xFFF87171)),
    };
    const logo = '╔═╗╦╔╗╔╔═╗╔╦╗╔╦╗╔═╗╔╗╔    ╔╗╔╔═╗╔╦╗\n║  ║║║║╠═╣║║║║║║║ ║║║║    ║║║║╣  ║ \n╚═╝╩╝╚╝╩ ╩╩ ╩╩ ╩╚═╝╝╚╝  o ╝╚╝╚═╝ ╩ ';
    final small = TextStyle(fontSize: wide ? 13 : 11.5, height: 1.5, color: C.muted, fontFamily: _mono, fontFamilyFallback: _monoFallback);
    TextSpan kv(String k, String v, Color c) => TextSpan(
      children: [
        TextSpan(
          text: '$k ',
          style: TextStyle(color: c, fontWeight: FontWeight.w700),
        ),
        TextSpan(
          text: v,
          style: const TextStyle(color: Colors.white),
        ),
      ],
    );
    const sep = TextSpan(
      text: '  |  ',
      style: TextStyle(color: Color(0xFF52525B)),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: ShaderMask(
              shaderCallback: (r) => LinearGradient(colors: tc).createShader(r),
              child: Text(
                logo,
                style: TextStyle(
                  fontFamily: _mono,
                  fontFamilyFallback: _monoFallback,
                  fontSize: wide ? 26 : 16,
                  height: 1.05,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  shadows: [Shadow(color: tc[0].withValues(alpha: .6), blurRadius: 12)],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 1,
            width: wide ? 560 : 260,
            decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, tc[0].withValues(alpha: .7), Colors.transparent])),
          ),
          const SizedBox(height: 8),
          Text(
            'C I N A M M O N . N E T',
            style: TextStyle(fontSize: wide ? 13 : 10.5, letterSpacing: 5, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: const BoxDecoration(
                  border: Border.symmetric(horizontal: BorderSide(color: Color(0xFF3F3F46))),
                ),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '● $label   ',
                        style: TextStyle(color: color, fontWeight: FontWeight.w800),
                      ),
                      kv('Web:', 'https://cinammon.net', tc[0]),
                      sep,
                      kv('Nodo:', '${widget.server['node'] ?? 'Nodo Cinammon'}', tc[0]),
                      const TextSpan(text: '\n'),
                      kv('✓ Servidor:', '${widget.server['name']}', C.amber),
                      sep,
                      kv('Egg:', '${widget.server['game'] ?? '—'}', const Color(0xFFE879F9)),
                    ],
                  ),
                  style: small,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: '➜ ',
                    style: TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.w800),
                  ),
                  TextSpan(
                    text: running ? 'Servidor iniciado correctamente en cinammon.net' : 'Servidor detenido. Pulsa Iniciar para arrancarlo',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
              style: small,
            ),
          ),
        ],
      ),
    );
  }

  /* -------------------------------------------------- colores ANSI */

  static final _ansi = RegExp(r'\x1B\[[0-9;?]*[ -/]*[@-~]');
  static final _sgr = RegExp(r'\x1B\[([0-9;]*)m');

  static const _base = [Color(0xFF3F3F46), Color(0xFFF87171), Color(0xFF4ADE80), Color(0xFFFACC15), Color(0xFF60A5FA), Color(0xFFE879F9), Color(0xFF22D3EE), Color(0xFFE5E5E5)];
  static const _bright = [Color(0xFF71717A), Color(0xFFFCA5A5), Color(0xFF86EFAC), Color(0xFFFDE047), Color(0xFF93C5FD), Color(0xFFF0ABFC), Color(0xFF67E8F9), Color(0xFFFFFFFF)];

  Color _c256(int n) {
    if (n < 8) return _base[n];
    if (n < 16) return _bright[n - 8];
    if (n >= 232) {
      final v = 8 + (n - 232) * 10;
      return Color.fromARGB(255, v, v, v);
    }
    final i = n - 16;
    int s(int x) => x == 0 ? 0 : 55 + x * 40;
    return Color.fromARGB(255, s(i ~/ 36), s((i ~/ 6) % 6), s(i % 6));
  }

  /// Convierte los colores de la consola (códigos ANSI) en trozos de texto con color.
  List<InlineSpan> _ansiSpans(String text) {
    final out = <InlineSpan>[];
    Color? fg;
    var bold = false;
    var pos = 0;
    void add(String s) {
      if (s.isEmpty) return;
      out.add(
        TextSpan(
          text: s,
          style: TextStyle(color: fg, fontWeight: bold ? FontWeight.w700 : null),
        ),
      );
    }

    for (final m in _sgr.allMatches(text)) {
      add(text.substring(pos, m.start).replaceAll(_ansi, ''));
      pos = m.end;
      final codes = m.group(1)!.isEmpty ? [0] : m.group(1)!.split(';').map((e) => int.tryParse(e) ?? 0).toList();
      for (var i = 0; i < codes.length; i++) {
        final c = codes[i];
        if (c == 0) {
          fg = null;
          bold = false;
        } else if (c == 1) {
          bold = true;
        } else if (c == 22) {
          bold = false;
        } else if (c >= 30 && c <= 37) {
          fg = _base[c - 30];
        } else if (c >= 90 && c <= 97) {
          fg = _bright[c - 90];
        } else if (c == 39) {
          fg = null;
        } else if (c == 38 && i + 2 < codes.length && codes[i + 1] == 5) {
          fg = _c256(codes[i + 2]);
          i += 2;
        } else if (c == 38 && i + 4 < codes.length && codes[i + 1] == 2) {
          fg = Color.fromARGB(255, codes[i + 2].clamp(0, 255), codes[i + 3].clamp(0, 255), codes[i + 4].clamp(0, 255));
          i += 4;
        }
      }
    }
    add(text.substring(pos).replaceAll(_ansi, ''));
    return out;
  }

  static String _uptime(int ms) {
    final s = ms ~/ 1000;
    final dd = s ~/ 86400, h = (s % 86400) ~/ 3600, m = (s % 3600) ~/ 60;
    if (dd > 0) return '${dd}d ${h}h';
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }
}

/// Cursor que parpadea al final de la consola cuando el servidor está encendido.
class _Cursor extends StatefulWidget {
  const _Cursor({required this.color});
  final Color color;
  @override
  State<_Cursor> createState() => _CursorState();
}

class _CursorState extends State<_Cursor> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..repeat(reverse: true);
  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: a,
    child: Container(
      margin: const EdgeInsets.only(left: 4),
      width: 8,
      height: 14,
      decoration: BoxDecoration(
        color: widget.color,
        boxShadow: [BoxShadow(color: widget.color, blurRadius: 8)],
      ),
    ),
  );
}
