import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import 'pagar.dart';
import '../i18n.dart';

/// Tienda: planes por categoría, cinetas (premio diario, misiones, comprar e historial) y mis compras (1.1.3).
class TiendaScreen extends StatelessWidget {
  const TiendaScreen({super.key, this.tab = 0});
  final int tab;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    initialIndex: tab,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Tienda', style: TextStyle(fontWeight: FontWeight.w800)),
        bottom: TabBar(
          indicatorColor: C.pink,
          labelColor: C.text,
          tabs: [
            Tab(text: 'Planes'),
            Tab(text: 'Cinetas'),
            Tab(text: 'Mis compras'),
          ],
        ),
      ),
      body: const TabBarView(children: [_Planes(), _Cinetas(), ComprasScreen(embedded: true)]),
    ),
  );
}

class _Planes extends StatefulWidget {
  const _Planes();
  @override
  State<_Planes> createState() => _PlanesState();
}

class _PlanesState extends State<_Planes> {
  String? cat;

  @override
  Widget build(BuildContext context) => Loader<Map<String, dynamic>>(
    load: () => Api.i.get('/plans'),
    builder: (context, d, reload) {
      final cats = ((d['plans'] as Map?)?['categories'] as List? ?? []).cast<Map<String, dynamic>>();
      if (cats.isEmpty)
        return const Center(
          child: Text('La tienda no responde ahora mismo.', style: TextStyle(color: C.muted)),
        );
      final cur = cats.firstWhere((c) => c['key'] == cat, orElse: () => cats.first);
      final plans = (cur['plans'] as List? ?? []).cast<Map<String, dynamic>>().where((p) => p['coin_cost'] == null).toList();
      return Column(
        children: [
          SizedBox(
            height: 54,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              children: [
                for (final c in cats)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${c['title']}'),
                      selected: c['key'] == cur['key'],
                      selectedColor: C.pink.withValues(alpha: .25),
                      onSelected: (_) => setState(() => cat = '${c['key']}'),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                if ((cur['tagline'] ?? '') != '')
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
                    child: Text('${cur['tagline']}', style: const TextStyle(color: C.muted)),
                  ),
                for (final p in plans)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Box(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlanScreen(plan: p))),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text('${p['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                    ),
                                    if (p['popular'] == true) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(color: C.pink.withValues(alpha: .2), borderRadius: BorderRadius.circular(99)),
                                        child: Text(
                                          'Popular',
                                          style: TextStyle(color: C.pink, fontSize: 11, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(_specs(p), style: const TextStyle(color: C.muted, fontSize: 13)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                money((p['price'] as num?) ?? 0),
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: C.cyan),
                              ),
                              const Text('al mes', style: TextStyle(color: C.muted, fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

String _specs(Map<String, dynamic> p) {
  final parts = <String>[];
  final ram = p['ram_mb'] as num?;
  if (ram != null && ram > 0) parts.add(ram >= 1024 ? '${(ram / 1024).toStringAsFixed(ram % 1024 == 0 ? 0 : 1)} GB RAM' : '$ram MB RAM');
  final cpu = p['cpu_pct'] as num?;
  if (cpu != null && cpu > 0) parts.add('${(cpu / 100).toStringAsFixed(cpu % 100 == 0 ? 0 : 1)} CPU');
  final disk = p['storage_gb'] as num?;
  if (disk != null && disk > 0) parts.add('$disk GB disco');
  return parts.isEmpty ? ((p['features'] as List?)?.take(2).join(' · ') ?? '') : parts.join(' · ');
}

/// Detalle de un plan: precio por período, nombre y comprar (se paga en la web segura de la tienda).
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key, required this.plan});
  final Map<String, dynamic> plan;
  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  final name = TextEditingController();
  String? cycle;
  String? egg;
  bool buying = false;

  Future<void> buy(Map<String, dynamic> q) async {
    final rank = q['plan']?['rank'] == true;
    if (!rank && name.text.trim().isEmpty) {
      toast(context, 'Pon un nombre para tu servidor.');
      return;
    }
    final eggs = (q['egg_choices'] as List? ?? []);
    if (eggs.isNotEmpty && egg == null) {
      toast(context, 'Elige qué quieres instalar.');
      return;
    }
    setState(() => buying = true);
    try {
      final j = await Api.i.post('/order', {'plan_id': widget.plan['id'], 'cycle': cycle, if (!rank) 'name': name.text.trim(), if (egg != null) 'egg': egg});
      if (!mounted) return;
      final id = (j['invoice_id'] as num?)?.toInt();
      if (id != null) {
        await abrirFactura(context, id);
      } else {
        final url = (j['pay_url'] ?? j['checkout_url']) as String?;
        if (url != null) await openUrl(context, url, external: true);
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => buying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.plan;
    return Scaffold(
      appBar: AppBar(title: Text('${p['name']}')),
      body: Loader<Map<String, dynamic>>(
        load: () => Api.i.post('/quote', {'plan_id': p['id']}),
        builder: (context, q, reload) {
          final cycles = (q['cycles'] as List? ?? []).cast<Map<String, dynamic>>();
          cycle ??= cycles.any((c) => c['key'] == 'monthly') ? 'monthly' : (cycles.isNotEmpty ? '${cycles.first['key']}' : null);
          final eggs = (q['egg_choices'] as List? ?? []);
          final rank = q['plan']?['rank'] == true;
          final sel = cycles.where((c) => c['key'] == cycle).firstOrNull;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_specs(p), style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    for (final f in (p['features'] as List? ?? []))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            const Icon(LucideIcons.check, size: 16, color: C.green),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text('$f', style: const TextStyle(color: C.muted)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (q['store_blocked'] == true)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Box(
                    child: Text('La tienda está en mantenimiento ahora mismo. Prueba cuando termine.', style: TextStyle(color: C.amber)),
                  ),
                ),
              const SectionTitle('Período'),
              for (final c in cycles)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Box(
                    color: c['key'] == cycle ? C.tintStrong : null,
                    onTap: () => setState(() => cycle = '${c['key']}'),
                    child: Row(
                      children: [
                        Icon(c['key'] == cycle ? LucideIcons.circleDot : LucideIcons.circle, color: c['key'] == cycle ? C.pink : C.muted),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('${c['label']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        if ((c['discount'] as num? ?? 0) > 0)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Text(
                              money((c['base'] as num?) ?? 0),
                              style: const TextStyle(color: C.muted, decoration: TextDecoration.lineThrough, fontSize: 13),
                            ),
                          ),
                        Text(
                          money((c['price'] as num?) ?? 0),
                          style: const TextStyle(fontWeight: FontWeight.w900, color: C.cyan),
                        ),
                      ],
                    ),
                  ),
                ),
              if (sel != null && (sel['discount'] as num? ?? 0) > 0)
                Text(
                  '-${sel['discount']}% · ${sel['reason'] ?? 'Descuento'}',
                  style: const TextStyle(color: C.green, fontWeight: FontWeight.w700),
                ),
              if (!rank) ...[
                const SectionTitle('Nombre del servidor'),
                TextField(
                  controller: name,
                  maxLength: 60,
                  decoration: InputDecoration(hintText: tr('Mi servidor')),
                ),
              ],
              if (eggs.isNotEmpty) ...[
                const SectionTitle('¿Qué quieres instalar?'),
                DropdownButtonFormField<String>(
                  initialValue: egg,
                  isExpanded: true,
                  items: [for (final e in eggs) DropdownMenuItem(value: e is Map ? '${e['value'] ?? e['name']}' : '$e', child: Text(e is Map ? '${e['label'] ?? e['name']}' : '$e'))],
                  onChanged: (v) => setState(() => egg = v),
                ),
              ],
              const SizedBox(height: 22),
              FilledButton(
                onPressed: buying || cycle == null || q['store_blocked'] == true ? null : () => buy(q),
                child: buying
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : Text(sel == null ? 'Comprar' : 'Comprar por ${money((sel['price'] as num?) ?? 0)}'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Al comprar eliges cómo pagar. Tu servidor se crea al confirmarse el pago.',
                textAlign: TextAlign.center,
                style: TextStyle(color: C.muted, fontSize: 12),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Cinetas extends StatefulWidget {
  const _Cinetas();
  @override
  State<_Cinetas> createState() => _CinetasState();
}

class _CinetasState extends State<_Cinetas> {
  static const reasons = {
    'checkin': 'Premio diario',
    'discord_bonus': 'Premio de Discord',
    'discord': 'Discord',
    'purchase': 'Compra',
    'referral': 'Invitación',
    'mission': 'Misión',
    'renewal': 'Renovación',
    'refund': 'Devolución',
    'admin': 'Ajuste del equipo',
  };
  bool busy = false;

  Future<void> _hacer(Future<Map<String, dynamic>> Function() f, Future<void> Function() reload) async {
    setState(() => busy = true);
    try {
      final r = await f();
      if (mounted) toast(context, '${r['message'] ?? 'Hecho.'}');
      await reload();
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Loader<Map<String, dynamic>>(
    load: () async {
      final r = await Future.wait([Api.i.get('/tienda/cinetas'), Api.i.get('/coins')]);
      return {...r[0], 'items': r[1]['items']};
    },
    builder: (context, d, reload) {
      final items = (d['items'] as List? ?? []).cast<Map<String, dynamic>>();
      final ck = (d['checkin'] as Map?)?.cast<String, dynamic>() ?? {};
      final rewards = (ck['rewards'] as List? ?? []).map((e) => (e as num).toInt()).toList();
      final streak = (ck['streak'] as num?)?.toInt() ?? 0;
      final missions = (d['missions'] as List? ?? []).cast<Map<String, dynamic>>();
      final ready = missions.where((m) => m['ready'] == true).length;
      final packs = (d['packs'] as List? ?? []).cast<Map<String, dynamic>>();
      final pending = (d['pending'] as List? ?? []).cast<Map<String, dynamic>>();
      final reset = Duration(seconds: (d['missions_reset'] as num?)?.toInt() ?? 0);
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Box(
            color: C.tint,
            child: Column(
              children: [
                const Cineta(size: 64),
                const SizedBox(height: 6),
                Text('${d['coins'] ?? 0}', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900)),
                const Text('cinetas', style: TextStyle(color: C.muted)),
                const SizedBox(height: 6),
                Text('Hoy has ganado ${d['earned_today'] ?? 0} de ${d['daily_cap'] ?? 0} posibles', style: const TextStyle(color: C.muted, fontSize: 12)),
              ],
            ),
          ),
          const SectionTitle('Premio diario'),
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < rewards.length; i++)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: i < streak ? C.pink.withValues(alpha: .25) : C.bg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: i == streak && ck['done'] != true ? C.pink : C.line),
                          ),
                          child: Column(
                            children: [
                              Text('Día ${i + 1}', style: const TextStyle(color: C.muted, fontSize: 10)),
                              Text('+${rewards[i]}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: ck['done'] == true || busy ? null : () => _hacer(() => Api.i.post('/tienda/premio-diario', {}), reload),
                    icon: Icon(ck['done'] == true ? LucideIcons.circleCheck : LucideIcons.gift),
                    label: Text(ck['done'] == true ? 'Ya lo has recogido hoy. Vuelve mañana' : 'Recoger el premio de hoy'),
                  ),
                ),
              ],
            ),
          ),
          SectionTitle('Misiones de hoy · cambian en ${reset.inHours} h ${reset.inMinutes % 60} min'),
          Box(
            child: Column(
              children: [
                for (final m in missions)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          m['done'] == true ? LucideIcons.circleCheck : (m['ready'] == true ? LucideIcons.gift : LucideIcons.circle),
                          color: m['done'] == true ? C.green : (m['ready'] == true ? C.amber : C.muted),
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${m['label']}',
                            style: TextStyle(fontWeight: FontWeight.w600, decoration: m['done'] == true ? TextDecoration.lineThrough : null),
                          ),
                        ),
                        Text(
                          '+${m['reward']}',
                          style: const TextStyle(fontWeight: FontWeight.w800, color: C.cyan),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: ready == 0 || busy ? null : () => _hacer(() => Api.i.post('/tienda/misiones', {}), reload),
                    child: Text(ready == 0 ? 'Termina una misión para cobrarla' : 'Cobrar $ready ${ready == 1 ? 'misión' : 'misiones'}'),
                  ),
                ),
              ],
            ),
          ),
          if (pending.isNotEmpty) ...[
            const SectionTitle('Compras sin pagar'),
            for (final p in pending)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  onTap: () async {
                    await abrirFactura(context, (p['id'] as num).toInt());
                    await reload();
                  },
                  child: Row(
                    children: [
                      const Icon(LucideIcons.clock, color: C.amber),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('${p['concept']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      Text(money((p['amount'] as num?) ?? 0), style: const TextStyle(fontWeight: FontWeight.w800)),
                      const Icon(LucideIcons.chevronRight, color: C.muted),
                    ],
                  ),
                ),
              ),
          ],
          const SectionTitle('Comprar cinetas'),
          GridView.count(
            crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.25,
            children: [
              for (final p in packs)
                Box(
                  onTap: busy
                      ? null
                      : () async {
                          setState(() => busy = true);
                          try {
                            final j = await Api.i.post('/tienda/cinetas/comprar', {'pack': p['key']});
                            if (context.mounted) await abrirFactura(context, (j['id'] as num).toInt());
                            await reload();
                          } on ApiError catch (e) {
                            if (context.mounted) toast(context, e.message);
                          }
                          if (mounted) setState(() => busy = false);
                        },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Cineta(size: 30),
                      const SizedBox(height: 4),
                      Text('${p['coins']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                      if (((p['bonus'] as num?) ?? 0) > 0)
                        Text(
                          '+${p['bonus']} de regalo',
                          style: const TextStyle(color: C.green, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      Text('${p['name']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(
                        money(((p['price'] as Map?)?['eur'] as num?) ?? 0),
                        style: const TextStyle(fontWeight: FontWeight.w800, color: C.cyan),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SectionTitle('Historial'),
          if (items.isEmpty)
            const Box(
              child: Text('Aún no tienes movimientos.', style: TextStyle(color: C.muted)),
            ),
          for (final t in items.take(40))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Box(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Icon((t['amount'] as num) >= 0 ? LucideIcons.arrowDown : LucideIcons.arrowUp, color: (t['amount'] as num) >= 0 ? C.green : C.pink),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t['detail'] != null && '${t['detail']}'.isNotEmpty ? '${t['detail']}' : (reasons[t['reason']] ?? '${t['reason']}'), style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text('${reasons[t['reason']] ?? t['reason']} · ${ago(t['at'] as String?)}', style: const TextStyle(color: C.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    Text(
                      '${(t['amount'] as num) > 0 ? '+' : ''}${t['amount']}',
                      style: TextStyle(fontWeight: FontWeight.w800, color: (t['amount'] as num) >= 0 ? C.green : C.pink),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}
