import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';
import '../avisos.dart';
import '../season.dart';
import '../ui.dart';
import '../update.dart';
import '../web.dart';
import 'economia.dart';
import 'pais_idioma.dart';
import '../i18n.dart';

/// Inicio: saludo, cinetas, lo que vence, avisos y novedades.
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
    // Todas las secciones de la app (1.8.4): si fallan, Inicio sale igual
    Map<String, dynamic> webs = {};
    try {
      webs = await Api.i.get('/webs');
    } catch (_) {}
    return {...me, 'avisos': avisos, 'update': await up, 'webs': webs['groups']};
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
          final cl = d['changelog'] as Map<String, dynamic>?;
          final eco = d['eco'] as Map<String, dynamic>?;
          final up = d['update'] as Map<String, String>?;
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
                action: IconButton.filledTonal(
                  tooltip: tr('Todas las webs'),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WebsScreen())),
                  style: IconButton.styleFrom(backgroundColor: const Color(0xCC0C0814)),
                  icon: Icon(LucideIcons.layoutGrid, color: C.pink),
                ),
              ),
              const SizedBox(height: 18),
              if (d['locale'] is Map) ...[
                PaisIdioma(locale: (d['locale'] as Map).cast<String, dynamic>(), reload: reload),
                const SizedBox(height: 10),
              ],
              // Cinetas
              Box(
                onTap: () => go('tienda'),
                color: C.tint,
                child: Row(
                  children: [
                    const Cineta(size: 54),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${store?['coins'] ?? '—'}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
                          Text(store == null ? 'La tienda no responde ahora mismo' : 'cinetas · racha de ${store['streak'] ?? 0} días', style: const TextStyle(color: C.muted)),
                        ],
                      ),
                    ),
                    const Icon(LucideIcons.chevronRight, color: C.muted),
                  ],
                ),
              ),
              if (eco != null) ...[
                const SizedBox(height: 10),
                Box(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EconomiaScreen())),
                  child: Row(
                    children: [
                      const Cinabrio(size: 50),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${eco['cartera']}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                            Text('cinabrios · ${eco['camara']} en la cámara · nivel ${eco['nivel']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                          ],
                        ),
                      ),
                      if (eco['puesto'] != null)
                        Text(
                          '#${eco['puesto']}',
                          style: const TextStyle(fontWeight: FontWeight.w900, color: C.amber),
                        ),
                      Icon(LucideIcons.chevronRight, color: C.muted),
                    ],
                  ),
                ),
              ],
              if (d['stats'] is Map) Estadisticas(stats: (d['stats'] as Map).cast<String, dynamic>(), go: go, parte: 'mine'),
              if (avisos.isNotEmpty) ...[
                const SectionTitle('Avisos'),
                for (final a in avisos.take(1))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Box(
                      onTap: a['kind'] == 'ticket' ? () => go('tickets') : (a['kind'] == 'renewal' ? () => openStore(context, 'renewals') : null),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(_icon('${a['kind']}'), color: _color('${a['kind']}')),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${a['title']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text('${a['body']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                              ],
                            ),
                          ),
                          Text(ago(a['at'] as String?), style: const TextStyle(color: C.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
              ],
              if (d['stats'] is Map) Estadisticas(stats: (d['stats'] as Map).cast<String, dynamic>(), go: go, parte: 'all'),
              // Todo a la vista (1.8.4, «todo debería ser visible»): sin la propia página de inicio, que ya es esta
              ...WebsScreen.grupos([
                // Comunidad, la primera: es donde están las sugerencias
                for (final g in [...(d['webs'] as List? ?? []).cast<Map<String, dynamic>>()]..sort((a, b) => (a['title'] == 'Comunidad' ? 0 : 1) - (b['title'] == 'Comunidad' ? 0 : 1)))
                  {
                    ...g,
                    'webs': [for (final w in (g['webs'] as List).cast<Map<String, dynamic>>()) if (w['host'] != 'cinammon.net') w],
                  },
              ]),
              if (avisos.length > 1) ...[
                const SectionTitle('Más avisos'),
                for (final a in avisos.skip(1).take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Box(
                      onTap: a['kind'] == 'ticket' ? () => go('tickets') : (a['kind'] == 'renewal' ? () => openStore(context, 'renewals') : null),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(_icon('${a['kind']}'), color: _color('${a['kind']}')),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${a['title']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text('${a['body']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                              ],
                            ),
                          ),
                          Text(ago(a['at'] as String?), style: const TextStyle(color: C.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
              ],
              if (orders.isNotEmpty) ...[
                const SectionTitle('Tus servicios'),
                for (final o in orders.take(4))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Box(
                      child: Row(
                        children: [
                          Icon(o['free'] == true ? LucideIcons.gift : LucideIcons.server, color: C.cyan),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${o['name'] ?? 'Servicio'}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text(_renews(o), style: const TextStyle(color: C.muted, fontSize: 13)),
                              ],
                            ),
                          ),
                          _Status('${o['status']}'),
                        ],
                      ),
                    ),
                  ),
                TextButton.icon(onPressed: () => openStore(context, 'renewals'), icon: const Icon(LucideIcons.repeat), label: const Text('Ver renovaciones')),
              ],
              if (cl != null) ...[
                SectionTitle('Novedades · ${cl['version']}'),
                Box(
                  onTap: () => openUrl(context, '${cl['url']}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${cl['title']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 8),
                      for (final c in (cl['changes'] as List? ?? []).take(4))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: EdgeInsets.only(top: 3),
                                child: Icon(LucideIcons.sparkles, size: 14, color: C.pink),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(c is Map ? '${c['text'] ?? c['title'] ?? ''}' : '$c', style: const TextStyle(color: C.muted)),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        'Ver todas las novedades',
                        style: TextStyle(color: C.pink, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    ),
  );

  static String _renews(Map<String, dynamic> o) {
    final t = DateTime.tryParse('${o['renews_at']}')?.toLocal();
    if (t == null) return o['free'] == true ? 'Gratis' : '';
    final days = t.difference(DateTime.now()).inDays;
    return days < 0 ? 'Venció el ${t.day}/${t.month}' : (days == 0 ? 'Se renueva hoy' : 'Se renueva en $days ${days == 1 ? 'día' : 'días'}');
  }

  static IconData _icon(String k) => switch (k) {
    'ticket' => LucideIcons.messagesSquare,
    'renewal' => LucideIcons.calendarSync,
    _ => LucideIcons.wrench,
  };
  static Color _color(String k) => switch (k) {
    'ticket' => C.pink,
    'renewal' => C.amber,
    _ => C.cyan,
  };
}

class _Status extends StatelessWidget {
  const _Status(this.s);
  final String s;
  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (s) {
      'active' => ('Activo', C.green),
      'pending' => ('Pendiente', C.amber),
      'suspended' => ('Suspendido', Color(0xFFEF4444)),
      _ => (s, C.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: .15), borderRadius: BorderRadius.circular(99)),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}
