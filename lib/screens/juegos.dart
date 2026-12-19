import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_windows/webview_windows.dart' as win;

import '../api.dart';
import '../nombres.dart';
import '../ui.dart';
import '../web.dart' show webInside, isCinammon;
import '../i18n.dart';

/// Juegos Cinammon en la app (2026-12-17): catálogo, salas y ranking con pantalla propia. Los juegos se juegan en
/// tiempo real con el servidor de juegos, así que «Jugar» abre la sala de juegos.cinammon.net a pantalla completa
/// dentro de la app (sin barra de web), ya con la sesión iniciada: la API da un vale de un solo uso
/// (POST /juegos/entrar → juegos.cinammon.net/callback?t=…&sala=…). Datos: AppJuegosController (GET /juegos).

List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};

Color _hex(String? h) {
  final s = (h ?? '').replaceAll('#', '');
  final v = int.tryParse(s.length == 6 ? 'FF$s' : s, radix: 16);
  return v == null ? C.pink : Color(v);
}

IconData _icono(String n) => switch (n) {
  'circle-help' => LucideIcons.circleQuestionMark,
  'pencil' => LucideIcons.pencil,
  'spade' => LucideIcons.spade,
  'venetian-mask' => LucideIcons.venetianMask,
  'grid-3x3' => LucideIcons.grid3x3,
  'crown' => LucideIcons.crown,
  'ship' => LucideIcons.ship,
  'hand' => LucideIcons.hand,
  'ferris-wheel' => LucideIcons.ferrisWheel,
  'film' => LucideIcons.film,
  _ => LucideIcons.gamepad2,
};

String _n(num v) {
  final s = v.toInt().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// Abre una sala (nueva o la del código) a pantalla completa. [juego]: si se puede empezar sin más gente, se abre
/// ese juego al entrar.
Future<void> jugarJuegos(BuildContext context, {String? sala, String? juego, String? titulo}) async {
  try {
    final d = await Api.i.post('/juegos/entrar', {'sala': ?sala});
    final url = '${d['url']}';
    if (!context.mounted) return;
    if (!webInside) {
      // Linux: sin visor dentro de la app, al navegador
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => JuegoScreen(url: url, sala: '${d['sala']}', link: '${d['link']}', juego: juego, titulo: titulo),
    ));
  } catch (e) {
    if (context.mounted) toast(context, e is ApiError ? e.message : 'No se ha podido abrir la sala. Prueba otra vez.');
  }
}

/* ================================================================ catálogo */

/// Portada de los juegos: juegos.cinammon.net/ (sin ?sala).
class JuegosScreen extends StatelessWidget {
  const JuegosScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Juegos')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/juegos'),
      builder: (context, d, reload) {
        final games = _l(d['games']);
        final extra = _l(d['extra']);
        final me = _m(d['me']);
        final online = d['online'] == true;
        final rooms = (d['rooms'] as num?)?.toInt() ?? 0;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Juegos Cinammon',
              icon: LucideIcons.gamepad2,
              title: 'Minijuegos',
              sub: 'Trivial, impostor, cuatro en raya, damas y más para jugar con tus amigos en tiempo real. Crea una sala y pásales el enlace.',
            ),
            const SizedBox(height: 8),
            Box(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: online ? C.green : const Color(0xFFF87171))),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    !online ? 'Los juegos no responden ahora mismo. Prueba en un rato.' : rooms == 0 ? 'Ahora no hay salas abiertas: crea la primera.' : rooms == 1 ? '1 sala abierta ahora mismo' : '$rooms salas abiertas ahora mismo',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 10, runSpacing: 10, children: [
              FilledButton.icon(onPressed: () => jugarJuegos(context, titulo: 'Sala nueva'), icon: const Icon(LucideIcons.plus, size: 18), label: const Text('Sala nueva')),
              OutlinedButton.icon(onPressed: () => _unirse(context), icon: const Icon(LucideIcons.logIn, size: 18), label: const Text('Unirme con un código')),
            ]),
            if (me['week'] != null || me['season'] != null) ...[
              const SectionTitle('Tu puesto'),
              Row(children: [
                Expanded(child: _Puesto(titulo: 'Esta semana', fila: _m(me['week']))),
                const SizedBox(width: 10),
                Expanded(child: _Puesto(titulo: 'Temporada', fila: _m(me['season']))),
              ]),
            ],
            const SectionTitle('Juegos'),
            _Rejilla(games: games),
            if (extra.isNotEmpty) ...[
              const SectionTitle('Además'),
              _Rejilla(games: extra),
            ],
            const SectionTitle('Ranking'),
            _Ranking(r: _m(d['ranking']), me: '${me['id']}'),
            const SectionTitle('Cómo funciona'),
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final t in (d['rules'] as List? ?? []))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Padding(padding: const EdgeInsets.only(top: 2), child: Icon(LucideIcons.check, size: 16, color: C.pink)),
                      const SizedBox(width: 10),
                      Expanded(child: Text('$t', style: const TextStyle(height: 1.4))),
                    ]),
                  ),
              ]),
            ),
          ],
        );
      },
    ),
  );

  static Future<void> _unirse(BuildContext context) async {
    final ctrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Unirme a una sala'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.none,
          decoration: InputDecoration(hintText: tr('Código o enlace de la sala'), prefixIcon: Icon(LucideIcons.hash)),
          onSubmitted: (v) => Navigator.pop(c, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Entrar')),
        ],
      ),
    );
    if (code == null || !context.mounted) return;
    // Vale el código (ABC123) o el enlace entero (juegos.cinammon.net/?sala=abc123)
    var s = code.trim();
    final q = Uri.tryParse(s)?.queryParameters['sala'];
    if (q != null) s = q;
    s = s.toLowerCase();
    if (!RegExp(r'^[a-z0-9]{4,12}$').hasMatch(s)) {
      toast(context, 'El código no es válido: son entre 4 y 12 letras o números.');
      return;
    }
    await jugarJuegos(context, sala: s, titulo: 'Sala ${s.toUpperCase()}');
  }
}

class _Puesto extends StatelessWidget {
  const _Puesto({required this.titulo, required this.fila});
  final String titulo;
  final Map<String, dynamic> fila;
  @override
  Widget build(BuildContext context) => Box(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(titulo, style: const TextStyle(color: C.muted, fontSize: 12.5)),
      const SizedBox(height: 4),
      Text(fila.isEmpty ? 'Sin puesto' : 'N.º ${fila['pos']}', style: orbitron(size: 18, weight: 800)),
      if (fila.isNotEmpty) Text('${_n(fila['points'] ?? 0)} puntos · ${fila['wins']} victorias', style: const TextStyle(color: C.muted, fontSize: 12.5)),
    ]),
  );
}

class _Rejilla extends StatelessWidget {
  const _Rejilla({required this.games});
  final List<Map<String, dynamic>> games;
  @override
  Widget build(BuildContext context) => GridView(
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 380, mainAxisExtent: 196, mainAxisSpacing: 10, crossAxisSpacing: 10),
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    children: [for (final g in games) _Tarjeta(g: g)],
  );
}

class _Chip extends StatelessWidget {
  const _Chip(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 13, color: C.muted),
    const SizedBox(width: 4),
    Text(text, style: const TextStyle(color: C.muted, fontSize: 12.5)),
  ]);
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.g});
  final Map<String, dynamic> g;

  int get min => (g['min'] as num?)?.toInt() ?? 1;

  void _jugar(BuildContext context) => jugarJuegos(context, juego: min <= 1 ? '${g['key']}' : null, titulo: '${g['name']}');

  void _detalle(BuildContext context) {
    final color = _hex('${g['color']}');
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: C.card,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconTile(_icono('${g['icon']}'), color: color, size: 48),
              const SizedBox(width: 14),
              Expanded(child: Text('${g['name']}', style: orbitron(size: 18, weight: 800))),
            ]),
            const SizedBox(height: 14),
            Text('${g['desc']}', style: const TextStyle(height: 1.45, fontSize: 15)),
            const SizedBox(height: 12),
            Wrap(spacing: 16, runSpacing: 6, children: [
              _Chip(LucideIcons.users, '${g['players']}'),
              _Chip(LucideIcons.clock, '${g['time']}'),
            ]),
            if (min > 1) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: C.tint, borderRadius: BorderRadius.circular(12)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(LucideIcons.info, size: 17, color: C.pink),
                  const SizedBox(width: 10),
                  Expanded(child: Text('Hacen falta $min personas. Abre una sala, pasa el enlace con el botón de copiar y empezad cuando estéis todos.', style: const TextStyle(height: 1.4))),
                ]),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(c);
                  _jugar(context);
                },
                icon: const Icon(LucideIcons.play, size: 18),
                label: Text(min > 1 ? 'Abrir una sala' : 'Jugar'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = _hex('${g['color']}');
    return Box(
      padding: const EdgeInsets.all(14),
      onTap: () => _detalle(context),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(_icono('${g['icon']}'), color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${g['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 2),
              Wrap(spacing: 12, children: [_Chip(LucideIcons.users, '${g['players']}'), _Chip(LucideIcons.clock, '${g['time']}')]),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Expanded(child: Text('${g['desc']}', maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, height: 1.4, fontSize: 13.5))),
        Row(children: [
          const Spacer(),
          FilledButton.tonalIcon(
            onPressed: () => _jugar(context),
            icon: const Icon(LucideIcons.play, size: 16),
            label: const Text('Jugar'),
          ),
        ]),
      ]),
    );
  }
}

class _Ranking extends StatefulWidget {
  const _Ranking({required this.r, required this.me});
  final Map<String, dynamic> r;
  final String me;
  @override
  State<_Ranking> createState() => _RankingState();
}

class _RankingState extends State<_Ranking> {
  String kind = 'week';

  @override
  Widget build(BuildContext context) {
    final rows = _l(widget.r[kind]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'week', label: Text('Esta semana'), icon: Icon(LucideIcons.calendarDays, size: 16)),
          ButtonSegment(value: 'season', label: Text('Temporada'), icon: Icon(LucideIcons.trophy, size: 16)),
        ],
        selected: {kind},
        onSelectionChanged: (s) => setState(() => kind = s.first),
      ),
      const SizedBox(height: 10),
      if (rows.isEmpty)
        Box(
          child: Row(children: [
            const Icon(LucideIcons.trophy, color: C.muted),
            const SizedBox(width: 12),
            Expanded(child: Text(kind == 'week' ? 'Nadie ha puntuado esta semana todavía. ¡Juega una partida y estrena el ranking!' : 'Todavía no hay nadie en el ranking.', style: const TextStyle(color: C.muted))),
          ]),
        )
      else
        Box(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            for (var i = 0; i < rows.length; i++) _fila(i, rows[i]),
          ]),
        ),
    ]);
  }

  Widget _fila(int i, Map<String, dynamic> r) {
    final mine = '${r['uid']}' == widget.me;
    final medal = switch (i) { 0 => C.amber, 1 => const Color(0xFFCBD5E1), 2 => const Color(0xFFD97706), _ => C.muted };
    return Container(
      color: mine ? C.tint : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(children: [
        SizedBox(width: 28, child: Text('${i + 1}', style: orbitron(size: 14, weight: 800, color: medal))),
        Avatar(url: r['avatar'] as String?, name: '${r['name']}', size: 34),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Nombre('${r['name']}', foto: r['avatar'], sufijo: mine ? ' (tú)' : '', style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('${r['games']} ${r['games'] == 1 ? 'partida' : 'partidas'}', style: const TextStyle(color: C.muted, fontSize: 12)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${r['wins']} ${r['wins'] == 1 ? 'victoria' : 'victorias'}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          Text('${_n(r['points'] ?? 0)} puntos', style: const TextStyle(color: C.muted, fontSize: 12)),
        ]),
      ]),
    );
  }
}

/* ================================================================ sala a pantalla completa */

/// Abre una sala con su enlace (juegos.cinammon.net/?sala=abc123): pide el vale y entra. Para enlaces de fuera.
class JuegoSalaScreen extends StatefulWidget {
  const JuegoSalaScreen({super.key, required this.sala});
  final String sala;
  @override
  State<JuegoSalaScreen> createState() => _JuegoSalaScreenState();
}

class _JuegoSalaScreenState extends State<JuegoSalaScreen> {
  String? error;
  Map<String, dynamic>? d;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => error = null);
    try {
      final r = await Api.i.post('/juegos/entrar', {'sala': widget.sala});
      if (!mounted) return;
      if (!webInside) {
        await launchUrl(Uri.parse('${r['url']}'), mode: LaunchMode.externalApplication);
        if (mounted) Navigator.of(context).maybePop();
        return;
      }
      setState(() => d = r);
    } catch (e) {
      if (mounted) setState(() => error = e is ApiError ? e.message : 'No se ha podido abrir la sala.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (d != null) return JuegoScreen(url: '${d!['url']}', sala: '${d!['sala']}', link: '${d!['link']}', titulo: 'Sala ${widget.sala.toUpperCase()}');
    return Scaffold(
      appBar: AppBar(title: Text('Sala ${widget.sala.toUpperCase()}')),
      body: Center(
        child: error == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(LucideIcons.cloudOff, size: 46, color: C.muted),
                  const SizedBox(height: 12),
                  Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(onPressed: _load, icon: const Icon(LucideIcons.refreshCw), label: const Text('Reintentar')),
                ]),
              ),
      ),
    );
  }
}

/// La sala de juegos a pantalla completa, sin barra de web. Arriba a la izquierda (sobre el logo, que en la app no hace falta), un botón pequeño para copiar el
/// enlace de la sala y otro para salir. [url] es la dirección del vale (callback?t=…), que guarda la sesión en el
/// visor y lleva a la sala. [juego]: juego que se abre solo al entrar (los que se pueden jugar sin más gente).
class JuegoScreen extends StatefulWidget {
  const JuegoScreen({super.key, required this.url, required this.sala, required this.link, this.juego, this.titulo});
  final String url, sala, link;
  final String? juego, titulo;
  @override
  State<JuegoScreen> createState() => _JuegoScreenState();
}

const _host = 'juegos.cinammon.net';

/// Se mete en la página al cargar: quita los enlaces a otras webs de la cabecera (dentro de la app sobran) y,
/// si hay un juego pedido, lo abre como si se pulsara su tarjeta, en cuanto la sala está conectada.
String _js(String? juego) => '''
(function(){
  try {
    if (!document.getElementById('cin-app-css')) {
      var s = document.createElement('style'); s.id = 'cin-app-css';
      s.textContent = '#mlinks,.mlinks,.back-main{display:none!important}';
      (document.head || document.documentElement).appendChild(s);
    }
    var g = ${juego == null ? 'null' : '"${juego.replaceAll(RegExp(r'[^a-z]'), '')}"'};
    if (!g || window.__cinAppStarted) return;
    window.__cinAppStarted = true;
    var n = 0, t = setInterval(function(){
      var a = window.__app;
      if (++n > 60) return clearInterval(t);
      if (!a || !a.ws || a.ws.readyState !== 1 || !a.S) return;
      clearInterval(t);
      if (a.S.game) return;
      var b = document.querySelector('[data-act="open"][data-game="' + g + '"]');
      if (b) b.click();
    }, 250);
  } catch (e) {}
})();
''';

class _JuegoScreenState extends State<JuegoScreen> {
  WebViewController? web;
  final winWeb = win.WebviewController();
  final subs = <StreamSubscription>[];
  bool winReady = false;
  bool loading = true;
  bool showTools = true;

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid || Platform.isIOS) SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    if (Platform.isWindows) {
      _startWindows();
    } else {
      _startWebview();
    }
  }

  @override
  void dispose() {
    if (Platform.isAndroid || Platform.isIOS) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    for (final s in subs) {
      s.cancel();
    }
    if (Platform.isWindows) winWeb.dispose();
    super.dispose();
  }

  /// ¿Qué hacer con una dirección a la que quiere ir la página? true = dejarla cargar aquí.
  bool _dentro(String url) {
    final u = Uri.tryParse(url);
    if (u == null) return false;
    if (!const ['http', 'https'].contains(u.scheme)) {
      if (const ['about', 'data', 'blob', 'javascript'].contains(u.scheme)) return true;
      launchUrl(u, mode: LaunchMode.externalApplication); // mailto:, discord://…
      return false;
    }
    if (u.host == _host) {
      // Sin sesión, la página manda a /entrar (panel): se pide otro vale a la app en vez de ir a iniciar sesión
      if (u.path == '/entrar') {
        _nuevoVale(u.queryParameters['sala']);
        return false;
      }
      return true;
    }
    // «Salir» y el logo llevan a cinammon.net: en la app es cerrar la sala
    if (u.host == 'cinammon.net' && (u.path.isEmpty || u.path == '/')) {
      if (mounted) Navigator.of(context).maybePop();
      return false;
    }
    // Otras webs de Cinammon: su pantalla de la app (o su web dentro); lo demás, fuera
    if (mounted) {
      if (isCinammon(u)) {
        openUrl(context, url);
      } else {
        launchUrl(u, mode: LaunchMode.externalApplication);
      }
    }
    return false;
  }

  Future<void> _nuevoVale(String? sala) async {
    try {
      final d = await Api.i.post('/juegos/entrar', {'sala': sala ?? widget.sala});
      final url = '${d['url']}';
      if (Platform.isWindows) {
        await winWeb.loadUrl(url);
      } else {
        await web?.loadRequest(Uri.parse(url));
      }
    } catch (_) {
      if (mounted) toast(context, 'No se ha podido entrar en la sala.');
    }
  }

  void _startWebview() {
    final w = WebViewController()..setJavaScriptMode(JavaScriptMode.unrestricted);
    if (!Platform.isMacOS) w.setBackgroundColor(C.bg);
    w
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) => mounted ? setState(() => loading = true) : null,
        onPageFinished: (url) {
          if (mounted) setState(() => loading = false);
          if (Uri.tryParse(url)?.host == _host) w.runJavaScript(_js(widget.juego)).catchError((_) {});
        },
        onNavigationRequest: (r) => !r.isMainFrame || _dentro(r.url) ? NavigationDecision.navigate : NavigationDecision.prevent,
      ))
      ..loadRequest(Uri.parse(widget.url));
    web = w;
  }

  Future<void> _startWindows() async {
    try {
      await winWeb.initialize();
      await winWeb.setPopupWindowPolicy(win.WebviewPopupWindowPolicy.deny);
      await winWeb.setBackgroundColor(C.bg);
      subs
        ..add(winWeb.url.listen((u) {
          // WebView2 no deja frenar la navegación antes: si se va de la sala, se vuelve atrás y se abre aparte
          if (Uri.tryParse(u)?.host != _host && !u.startsWith('about:') && !_dentro(u)) winWeb.goBack();
        }))
        ..add(winWeb.loadingState.listen((s) {
          if (mounted) setState(() => loading = s == win.LoadingState.loading);
          if (s == win.LoadingState.navigationCompleted) winWeb.executeScript(_js(widget.juego)).catchError((_) => null);
        }));
      await winWeb.loadUrl(widget.url);
      if (mounted) setState(() => winReady = true);
    } catch (_) {
      // Sin WebView2: al navegador
      await launchUrl(Uri.parse(widget.url), mode: LaunchMode.externalApplication);
      if (mounted) Navigator.of(context).maybePop();
    }
  }

  void _copiar() {
    Clipboard.setData(ClipboardData(text: widget.link));
    toast(context, 'Enlace de la sala ${widget.sala.toUpperCase()} copiado. Pásalo a quien quieras.');
  }

  @override
  Widget build(BuildContext context) {
    final Widget view = Platform.isWindows
        ? (winReady ? win.Webview(winWeb) : const SizedBox())
        : web == null
            ? const SizedBox()
            : WebViewWidget(controller: web!);
    return Scaffold(
      backgroundColor: C.bg,
      body: Stack(children: [
        Positioned.fill(child: SafeArea(child: view)),
        if (loading) Positioned(top: 0, left: 0, right: 0, child: SafeArea(child: LinearProgressIndicator(minHeight: 2, color: C.pink, backgroundColor: Colors.transparent))),
        Positioned(
          left: 8,
          top: 8,
          child: SafeArea(
            child: Material(
              color: Colors.black.withValues(alpha: .55),
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (showTools) ...[
                  IconButton(tooltip: tr('Copiar el enlace de la sala'), visualDensity: VisualDensity.compact, onPressed: _copiar, icon: const Icon(LucideIcons.link, size: 18, color: Colors.white)),
                  IconButton(tooltip: tr('Salir de la sala'), visualDensity: VisualDensity.compact, onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(LucideIcons.x, size: 18, color: Colors.white)),
                ],
                IconButton(
                  tooltip: showTools ? 'Esconder' : 'Opciones',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => showTools = !showTools),
                  icon: Icon(showTools ? LucideIcons.chevronLeft : LucideIcons.ellipsis, size: 18, color: Colors.white),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}
