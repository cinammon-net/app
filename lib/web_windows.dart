import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_windows/webview_windows.dart';

import 'ui.dart';
import 'i18n.dart';

/// Las webs de Cinammon dentro de la app en Windows (1.0.7): webview_flutter no funciona en Windows, así que aquí
/// se usa WebView2, el visor de Microsoft que viene con Windows 10 y 11. Si no lo tiene, se abre en el navegador.
class WinWebPage extends StatefulWidget {
  const WinWebPage({super.key, required this.url, this.title});
  final String url;
  final String? title;
  @override
  State<WinWebPage> createState() => _WinWebPageState();
}

class _WinWebPageState extends State<WinWebPage> {
  final web = WebviewController();
  final subs = <StreamSubscription>[];
  String title = '';
  String current = '';
  bool ready = false;
  bool loading = true;
  bool canBack = false;

  @override
  void initState() {
    super.initState();
    title = widget.title ?? Uri.parse(widget.url).host;
    current = widget.url;
    _start();
  }

  Future<void> _start() async {
    try {
      await web.initialize();
      await web.setPopupWindowPolicy(WebviewPopupWindowPolicy.sameWindow); // target=_blank, en la misma ventana
      await web.setBackgroundColor(C.bg);
      subs
        ..add(web.title.listen((t) {
          if (mounted && t.isNotEmpty) setState(() => title = t.split(' — ').first.split(' · ').first);
        }))
        ..add(web.url.listen((u) => current = u))
        ..add(web.loadingState.listen((s) {
          if (mounted) setState(() => loading = s == LoadingState.loading);
        }))
        ..add(web.historyChanged.listen((h) {
          if (mounted) setState(() => canBack = h.canGoBack);
        }));
      await web.loadUrl(widget.url);
      if (mounted) setState(() => ready = true);
    } catch (_) {
      // Sin WebView2: al navegador, como antes
      await launchUrl(Uri.parse(widget.url), mode: LaunchMode.externalApplication);
      if (mounted) Navigator.of(context).maybePop();
    }
  }

  @override
  void dispose() {
    for (final s in subs) {
      s.cancel();
    }
    web.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !canBack,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && canBack) web.goBack();
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            actions: [
              if (canBack) IconButton(tooltip: tr('Atrás'), onPressed: () => web.goBack(), icon: const Icon(LucideIcons.arrowLeft, size: 20)),
              IconButton(tooltip: tr('Recargar'), onPressed: () => web.reload(), icon: const Icon(LucideIcons.refreshCw, size: 20)),
              IconButton(
                tooltip: tr('Abrir en el navegador'),
                onPressed: () => launchUrl(Uri.parse(current), mode: LaunchMode.externalApplication),
                icon: const Icon(LucideIcons.externalLink, size: 20),
              ),
            ],
            bottom: loading ? PreferredSize(preferredSize: const Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2, color: C.pink, backgroundColor: Colors.transparent)) : null,
          ),
          body: ready ? Webview(web) : Center(child: CircularProgressIndicator(color: C.pink)),
        ),
      );
}
