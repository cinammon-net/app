import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import 'package:shared_preferences/shared_preferences.dart';

import '../adornos.dart';
import '../api.dart';
import '../avisos.dart';
import '../season.dart';
import '../ui.dart';
import '../update.dart';
import '../web.dart';
import 'economia.dart';
import 'estadisticas.dart';
import 'pais_idioma.dart';
import '../i18n.dart';

/// Inicio (1.8.7, «solo quiero estadísticas»): tu ficha, los avisos en la campana y las estadísticas con gráficos.
class InicioScreen extends StatelessWidget {
  const InicioScreen({super.key, required this.go});
  final void Function(String tab) go;

  Future<Map<String, dynamic>> _load() async {
    final up = checkUpdate();
    final me = await Api.i.get('/me');
    // El idioma y el país elegidos en la web o en otro aparato también valen aquí
    final loc = me['locale'];
    if (loc is Map) {
      final p = await SharedPreferences.getInstance();
      if (loc['lang'] != null && loc['lang'] != I18n.i.lang) {
        try {
          await I18n.i.fijos(((await Api.i.get('/idioma'))['fijos'] as List? ?? []).cast<String>());
        } catch (_) {}
        await I18n.i.cambia('${loc['lang']}');
      }
      if (loc['country'] != null && loc['auto'] != true && loc['country'] != p.getString('pais')) {
        await p.setString('pais', '${loc['country']}');
        unawaited(Season.i.refresh());
      }
    }
    List<Map<String, dynamic>> avisos = [];
    try {
      avisos = await Avisos.i.list();
    } catch (_) {}
    return {...me, 'avisos': avisos, 'update': await up};
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Loader<Map<String, dynamic>>(
        load: _load,
        builder: (context, d, reload) {
          final user = d['user'] as Map<String, dynamic>;
          final store = d['store'] as Map<String, dynamic>?;
          final orders = (store?['orders'] as List? ?? []).cast<Map<String, dynamic>>();
          final avisos = (d['avisos'] as List).cast<Map<String, dynamic>>();
          final eco = d['eco'] as Map<String, dynamic>?;
          final up = d['update'] as Map<String, String>?;
          final prox = orders.where((o) => o['status'] == 'active').map((o) => DateTime.tryParse('${o['renews_at']}')?.toLocal()).nonNulls.fold<DateTime?>(null, (a, b) => a == null || b.isBefore(a) ? b : a);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              if (up != null) ...[
                Box(
                  color: C.tint,
                  child: Row(
                    children: [
                      Icon(LucideIcons.download, color: C.pink, size: 26),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Versión ${up['version']} disponible', style: const TextStyle(fontWeight: FontWeight.w800)),
                            const Text('Tienes la $appVersion. Se descarga y se instala sola.', style: TextStyle(color: C.muted, fontSize: 13)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(onPressed: () => installUpdate(context, up), child: const Text('Actualizar')),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Portada(
                user: user,
                action: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (avisos.isNotEmpty) ...[
                    IconButton.filledTonal(
                      tooltip: tr('Avisos'),
                      onPressed: () => _avisos(context, avisos),
                      style: IconButton.styleFrom(backgroundColor: const Color(0xCC0C0814)),
                      icon: Badge(label: Text('${avisos.length}'), child: Icon(LucideIcons.bell, color: C.pink)),
                    ),
                    const SizedBox(width: 6),
                  ],
                  IconButton.filledTonal(
                    tooltip: tr('Todas las webs'),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WebsScreen())),
                    style: IconButton.styleFrom(backgroundColor: const Color(0xCC0C0814)),
                    icon: Icon(LucideIcons.layoutGrid, color: C.pink),
                  ),
                ]),
              ),
              const SizedBox(height: 18),
              PanelEstadisticas(
                go: go,
                cabecera: d['locale'] is Map ? PaisIdioma(locale: (d['locale'] as Map).cast<String, dynamic>(), reload: reload) : null,
                mios: [
                Dato(dibujo: const Cineta(size: 30), n: store == null ? '—' : cifra(store['coins'] as num? ?? 0), t: 'Cinetas', sub: (store?['streak'] as num? ?? 0) > 0 ? 'racha ${store!['streak']}' : null, onTap: () => go('tienda')),
                if (eco != null)
                  Dato(
                    dibujo: const Cinabrio(size: 30),
                    n: cifra(eco['cartera'] as num? ?? 0),
                    t: 'Cinabrios',
                    sub: eco['puesto'] != null ? '#${eco['puesto']}' : null,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EconomiaScreen())),
                  ),
                if (prox != null) Dato(icon: LucideIcons.calendarSync, n: _dias(prox), t: 'Próxima renovación', onTap: () => openStore(context, 'renewals')),
              ]),
              const PieAdornos(),
            ],
          );
        },
      ),
    ),
  );

  static String _dias(DateTime t) {
    final n = t.difference(DateTime.now()).inDays;
    return n < 0 ? tr('Vencida') : (n == 0 ? tr('Hoy') : tr('$n ${n == 1 ? 'día' : 'días'}'));
  }

  void _avisos(BuildContext context, List<Map<String, dynamic>> l) => showModalBottomSheet<void>(
    context: context,
    backgroundColor: C.card,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .7),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          children: [
            const Text('Avisos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            for (final a in l)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(_icon('${a['kind']}'), color: _color('${a['kind']}')),
                title: Text('${a['title']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${a['body']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                trailing: Text(ago(a['at'] as String?), style: const TextStyle(color: C.muted, fontSize: 12)),
                onTap: switch (a['kind']) {
                  'ticket' => () {
                    Navigator.pop(c);
                    go('tickets');
                  },
                  'renewal' => () {
                    Navigator.pop(c);
                    openStore(context, 'renewals');
                  },
                  // Anuncios del equipo (2026-12-21): abren su enlace, p. ej. las noticias de cinammon.net/posts
                  'news' when a['url'] is String => () {
                    Navigator.pop(c);
                    openUrl(context, a['url'] as String, title: tr('Noticias'));
                  },
                  _ => null,
                },
              ),
          ],
        ),
      ),
    ),
  );

  static IconData _icon(String k) => switch (k) {
    'ticket' => LucideIcons.messagesSquare,
    'renewal' => LucideIcons.calendarSync,
    'news' => LucideIcons.newspaper,
    _ => LucideIcons.wrench,
  };
  static Color _color(String k) => switch (k) {
    'ticket' => C.pink,
    'renewal' => C.amber,
    'news' => C.pink,
    _ => C.cyan,
  };
}
