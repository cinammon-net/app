import 'dart:io';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'api.dart';
import 'screens/bots.dart' show ServidorBotScreen;
import 'screens/bots_otros.dart' show OtroBotScreen;
import 'ui.dart';

/// Las webs de Cinammon se abren dentro de la app: en móvil y Mac con webview_flutter, en Windows con WebView2
/// (web_windows.dart, desde la 1.0.7). En Linux, en el navegador.
bool get webInside => Platform.isAndroid || Platform.isIOS || Platform.isMacOS || Platform.isWindows;

bool isCinammon(Uri u) => u.host == 'cinammon.net' || u.host.endsWith('.cinammon.net');

/// Una web de Cinammon dentro de la app, con su barra: atrás, recargar y abrir en el navegador.
/// Lo que no es de Cinammon (PayPal, Discord…) se abre fuera solo si no se puede dentro.
class WebPage extends StatefulWidget {
  const WebPage({super.key, required this.url, this.title});
  final String url;
  final String? title;
  @override
  State<WebPage> createState() => _WebPageState();
}

class _WebPageState extends State<WebPage> {
  late final WebViewController web;
  String title = '';
  int progress = 0;
  bool canBack = false;

  @override
  void initState() {
    super.initState();
    title = widget.title ?? Uri.parse(widget.url).host;
    web = WebViewController()..setJavaScriptMode(JavaScriptMode.unrestricted);
    // En Mac el visor no admite color de fondo y lanza un error: la pantalla se quedaba en gris (1.0.6)
    if (!Platform.isMacOS) web.setBackgroundColor(C.bg);
    web
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) => mounted ? setState(() => progress = p) : null,
        onPageFinished: (_) async {
          final t = await web.getTitle();
          final b = await web.canGoBack();
          if (mounted) {
            setState(() {
              if (t != null && t.isNotEmpty) title = t.split(' — ').first.split(' · ').first;
              canBack = b;
            });
          }
        },
        onNavigationRequest: (r) {
          final u = Uri.tryParse(r.url);
          if (u == null) return NavigationDecision.prevent;
          // Marcos de dentro de la página (widget de Discord, anuncios…) y direcciones internas (about:blank, data:,
          // blob:) se quedan dentro. Antes about:blank iba «fuera» y el Mac preguntaba con qué abrirlo (1.0.8).
          if (!r.isMainFrame || const ['http', 'https', 'about', 'data', 'blob', 'javascript'].contains(u.scheme)) {
            return NavigationDecision.navigate;
          }
          // Enlaces de apps (mailto:, discord://, intent://…), fuera
          launchUrl(u, mode: LaunchMode.externalApplication);
          return NavigationDecision.prevent;
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !canBack,
        onPopInvokedWithResult: (popped, _) async {
          if (!popped && await web.canGoBack()) web.goBack();
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            actions: [
              IconButton(tooltip: 'Recargar', onPressed: () => web.reload(), icon: const Icon(LucideIcons.refreshCw, size: 20)),
              IconButton(
                tooltip: 'Abrir en el navegador',
                onPressed: () async {
                  final u = await web.currentUrl();
                  launchUrl(Uri.parse(u ?? widget.url), mode: LaunchMode.externalApplication);
                },
                icon: const Icon(LucideIcons.externalLink, size: 20),
              ),
            ],
            bottom: progress < 100
                ? PreferredSize(preferredSize: const Size.fromHeight(2), child: LinearProgressIndicator(value: progress / 100, minHeight: 2, color: C.pink, backgroundColor: Colors.transparent))
                : null,
          ),
          body: WebViewWidget(controller: web),
        ),
      );
}

/// Menú con todas las webs de Cinammon por temas (la misma lista que el desplegable «Webs» de la web).
class WebsScreen extends StatelessWidget {
  const WebsScreen({super.key});

  static IconData icon(String n) => switch (n) {
        'house' => LucideIcons.house,
        'shopping-cart' => LucideIcons.shoppingCart,
        'award' => LucideIcons.award,
        'megaphone' => LucideIcons.megaphone,
        'handshake' => LucideIcons.handshake,
        'user' => LucideIcons.user,
        'star' => LucideIcons.star,
        'trophy' => LucideIcons.trophy,
        'heart' => LucideIcons.heart,
        'rocket' => LucideIcons.rocket,
        'tag' => LucideIcons.tag,
        'link' => LucideIcons.link,
        'bot' => LucideIcons.bot,
        'terminal' => LucideIcons.terminal,
        'copy' => LucideIcons.copy,
        'music' => LucideIcons.music,
        'radio' => LucideIcons.radio,
        'shield' => LucideIcons.shield,
        'activity' => LucideIcons.activity,
        'layers' => LucideIcons.layers,
        'gem' => LucideIcons.gem,
        'trending-up' => LucideIcons.trendingUp,
        'book-open' => LucideIcons.bookOpen,
        'key-round' => LucideIcons.keyRound,
        'sparkles' => LucideIcons.sparkles,
        'palette' => LucideIcons.palette,
        'scale' => LucideIcons.scale,
        'message-circle' => LucideIcons.messageCircle,
        'server' => LucideIcons.server,
        _ => LucideIcons.globe,
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Webs de Cinammon', style: TextStyle(fontWeight: FontWeight.w800))),
        body: Loader<Map<String, dynamic>>(
          load: () async {
            final d = await Api.i.get('/webs');
            // Dónde está puesto cada bot (2026-12-17, «que se mostrara si ya está puesto»). Sin Discord vinculado, nada.
            try {
              d['bots'] = await Api.i.get('/bot/servidores');
            } catch (_) {}
            return d;
          },
          builder: (context, d, reload) {
            final groups = (d['groups'] as List? ?? []).cast<Map<String, dynamic>>();
            final bots = d['bots'] as Map<String, dynamic>?;
            return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
              SectionTitle('Panel'),
              _Tile(name: 'Panel de servidores', icon: LucideIcons.server, url: 'https://panel.cinammon.net'),
              for (final g in groups) ...[
                SectionTitle('${g['title']}'),
                GridView(
                  // Botones de la misma altura en el móvil y en el ordenador
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 240, mainAxisExtent: bots != null && g['title'] == 'Bots' ? 64 : 52, mainAxisSpacing: 8, crossAxisSpacing: 8),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final w in (g['webs'] as List).cast<Map<String, dynamic>>())
                      _Tile(name: '${w['name']}', icon: icon('${w['icon']}'), url: '${w['url']}', grid: true, bot: _botDe('${w['host']}'), bots: bots),
                  ],
                ),
              ],
            ]);
          },
        ),
      );
}

/// Clave del bot en /bot/servidores (presence) y nombre de su pantalla, según la web.
(String, String)? _botDe(String host) => switch (host) {
      'bot.cinammon.net' => ('bot', 'Cinammon'),
      'musica.cinammon.net' => ('musica', 'Cinammon Music'),
      'live.cinammon.net' => ('live', 'Cinammon Live'),
      'security.cinammon.net' => ('security', 'Cinammon Security'),
      _ => null,
    };

class _Tile extends StatelessWidget {
  const _Tile({required this.name, required this.icon, required this.url, this.grid = false, this.bot, this.bots});
  final String name;
  final IconData icon;
  final String url;
  final bool grid;
  final (String, String)? bot;
  final Map<String, dynamic>? bots;

  /// Tus servidores donde está puesto este bot.
  List<Map<String, dynamic>> get _puesto {
    if (bot == null || bots == null) return const [];
    final pres = (bots!['presence'] as Map?) ?? const {};
    return ((bots!['servers'] as List?) ?? const []).cast<Map<String, dynamic>>().where((s) => (pres['${s['id']}'] as Map?)?[bot!.$1] == true).toList();
  }

  void _abrir(BuildContext context, Map<String, dynamic> s) {
    final g = '${s['id']}', n = '${s['name']}';
    final b = {'musica': 'musica', 'live': 'noticias', 'security': 'seguridad'}[bot!.$1];
    Navigator.push(context, MaterialPageRoute(builder: (_) => b == null ? ServidorBotScreen(g: g, name: n) : OtroBotScreen(g: g, b: b, title: '${bot!.$2} · $n')));
  }

  Future<void> _tap(BuildContext context, List<Map<String, dynamic>> puesto) async {
    if (puesto.isEmpty) return openUrl(context, url, title: name);
    if (puesto.length == 1) return _abrir(context, puesto.first);
    final s = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      backgroundColor: C.card,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(padding: const EdgeInsets.all(16), child: Text('${bot!.$2} está en estos servidores', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
            for (final s in puesto)
              ListTile(
                leading: Avatar(url: s['icon'] as String?, name: '${s['name']}', size: 36),
                title: Text('${s['name']}'),
                subtitle: s['members'] != null ? Text('${s['members']} miembros', style: const TextStyle(color: C.muted)) : null,
                trailing: const Icon(LucideIcons.chevronRight, size: 18),
                onTap: () => Navigator.pop(c, s),
              ),
            ListTile(
              leading: Icon(LucideIcons.globe, color: C.pink),
              title: Text('Abrir la web de $name'),
              onTap: () {
                Navigator.pop(c);
                openUrl(context, url, title: name);
              },
            ),
          ]),
        ),
      ),
    );
    if (s != null && context.mounted) _abrir(context, s);
  }

  @override
  Widget build(BuildContext context) {
    final puesto = _puesto;
    final estado = bot != null && bots != null;
    return Padding(
      padding: EdgeInsets.only(bottom: grid ? 0 : 8),
      child: Box(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        onTap: () => _tap(context, puesto),
        child: Row(children: [
          Icon(icon, color: C.pink, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
              if (estado)
                Row(children: [
                  if (puesto.isNotEmpty) const Padding(padding: EdgeInsets.only(right: 4), child: Icon(LucideIcons.circleCheck, size: 12, color: C.green)),
                  Flexible(
                    child: Text(
                      puesto.isEmpty ? 'Sin poner' : (puesto.length == 1 ? 'Puesto en ${puesto.first['name']}' : 'Puesto en ${puesto.length} servidores'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: puesto.isEmpty ? C.muted : C.green),
                    ),
                  ),
                ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
