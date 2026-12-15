import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../avisos.dart';
import '../ui.dart';

/// Inicio: saludo, cinetas, lo que vence, avisos y novedades.
class InicioScreen extends StatelessWidget {
  const InicioScreen({super.key, required this.go});
  final void Function(int tab) go;

  Future<Map<String, dynamic>> _load() async {
    final me = await Api.i.get('/me');
    List<Map<String, dynamic>> avisos = [];
    try {
      avisos = await Avisos.i.list();
    } catch (_) {}
    return {...me, 'avisos': avisos};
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
              return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
                Row(children: [
                  Avatar(url: user['avatar'] as String?, name: '${user['name']}', size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('¡Hola, ${user['name']}!', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      Text('Cuenta nº ${user['id']}', style: const TextStyle(color: C.muted)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 18),
                // Cinetas
                Box(
                  onTap: () => go(1),
                  color: const Color(0xFF241330),
                  child: Row(children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [C.amber, Color(0xFFF59E0B)])),
                      child: const Icon(Icons.toll_rounded, color: Color(0xFF3B2300), size: 30),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${store?['coins'] ?? '—'}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
                        Text(store == null ? 'La tienda no responde ahora mismo' : 'cinetas · racha de ${store['streak'] ?? 0} días', style: const TextStyle(color: C.muted)),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: C.muted),
                  ]),
                ),
                if (orders.isNotEmpty) ...[
                  const SectionTitle('Tus servicios'),
                  for (final o in orders.take(4))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Box(
                        child: Row(children: [
                          Icon(o['free'] == true ? Icons.card_giftcard_rounded : Icons.dns_rounded, color: C.cyan),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${o['name'] ?? 'Servicio'}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text(_renews(o), style: const TextStyle(color: C.muted, fontSize: 13)),
                            ]),
                          ),
                          _Status('${o['status']}'),
                        ]),
                      ),
                    ),
                  TextButton.icon(onPressed: () => openStore(context, 'renewals'), icon: const Icon(Icons.autorenew_rounded), label: const Text('Ver renovaciones')),
                ],
                const SectionTitle('Avisos'),
                if (avisos.isEmpty)
                  const Box(child: Text('No tienes avisos nuevos. Aquí saldrán las respuestas de tus tickets, las renovaciones y los mantenimientos.', style: TextStyle(color: C.muted)))
                else
                  for (final a in avisos.take(6))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Box(
                        onTap: a['kind'] == 'ticket' ? () => go(2) : (a['kind'] == 'renewal' ? () => openStore(context, 'renewals') : null),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Icon(_icon('${a['kind']}'), color: _color('${a['kind']}')),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${a['title']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text('${a['body']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                            ]),
                          ),
                          Text(ago(a['at'] as String?), style: const TextStyle(color: C.muted, fontSize: 12)),
                        ]),
                      ),
                    ),
                if (cl != null) ...[
                  SectionTitle('Novedades · ${cl['version']}'),
                  Box(
                    onTap: () => openUrl(context, '${cl['url']}'),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${cl['title']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 8),
                      for (final c in (cl['changes'] as List? ?? []).take(4))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Padding(padding: EdgeInsets.only(top: 3), child: Icon(Icons.auto_awesome_rounded, size: 14, color: C.pink)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(c is Map ? '${c['text'] ?? c['title'] ?? ''}' : '$c', style: const TextStyle(color: C.muted))),
                          ]),
                        ),
                      const SizedBox(height: 4),
                      const Text('Ver todas las novedades', style: TextStyle(color: C.pink, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ],
              ]);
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
        'ticket' => Icons.forum_rounded,
        'renewal' => Icons.event_repeat_rounded,
        _ => Icons.build_circle_rounded,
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
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}
