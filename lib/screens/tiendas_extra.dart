import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import 'pagar.dart';
import '../i18n.dart';

/// Soy Cinammon Premium y la tienda de Minecraft dentro de la app (1.6.0, 2026-12-17).
/// Antes abrían store.cinammon.net/soy y /minecraft/tienda. Se paga con la pantalla de factura de la app (FacturaScreen).
/// Datos: /api/app/v1/tienda/soy y /tienda/minecraft (AppCuentaController → PanelAppStoreController de la tienda).

List<Map<String, dynamic>> _l(dynamic v) => (v as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
String _err(Object e) => e is ApiError ? e.message : 'Sin conexión. Prueba otra vez.';

Color _hex(String? h, Color fb) {
  if (h == null || h.length != 7 || !h.startsWith('#')) return fb;
  final v = int.tryParse(h.substring(1), radix: 16);
  return v == null ? fb : Color(0xFF000000 | v);
}

String _fecha(String? iso) {
  final t = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  if (t == null) return '';
  const m = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];
  return '${t.day} de ${m[t.month - 1]} de ${t.year}';
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.color);
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: color.withValues(alpha: .13), borderRadius: BorderRadius.circular(99), border: Border.all(color: color.withValues(alpha: .4))),
    child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11.5)),
  );
}

/// Factura pendiente con Pagar y Cancelar.
class _Pendiente extends StatelessWidget {
  const _Pendiente({required this.inv, required this.onChanged});
  final Map<String, dynamic> inv;
  final Future<void> Function() onChanged;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Box(
      color: Color.alphaBlend(C.amber.withValues(alpha: .10), C.card),
      child: Row(children: [
        const Icon(LucideIcons.clock, color: C.amber),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${inv['concept']}', style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('Sin pagar · ${inv['number']} · ${money(inv['amount'] as num)}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
          ]),
        ),
        TextButton(
          onPressed: () async {
            try {
              final r = await Api.i.post('/tienda/facturas/${inv['id']}/cancelar', {});
              if (context.mounted) toast(context, '${r['message'] ?? 'Cancelada.'}');
            } catch (e) {
              if (context.mounted) toast(context, _err(e));
            }
            await onChanged();
          },
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => FacturaScreen(id: inv['id'] as int)));
            await onChanged();
          },
          child: const Text('Pagar'),
        ),
      ]),
    ),
  );
}

/* ================================================================== Soy Cinammon Premium */

class SoyPremiumScreen extends StatefulWidget {
  const SoyPremiumScreen({super.key});
  @override
  State<SoyPremiumScreen> createState() => _SoyPremiumScreenState();
}

class _SoyPremiumScreenState extends State<SoyPremiumScreen> {
  int _v = 0;
  bool busy = false;

  Future<void> _reload() async => setState(() => _v++);

  Future<void> _comprar() async {
    setState(() => busy = true);
    try {
      final j = await Api.i.post('/tienda/soy', {});
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => FacturaScreen(id: j['invoice'] as int)));
      await _reload();
    } catch (e) {
      if (mounted) toast(context, _err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Soy Premium')),
    body: Loader<Map<String, dynamic>>(
      key: ValueKey(_v),
      load: () => Api.i.get('/tienda/soy'),
      builder: (context, d, reload) {
        final until = d['until'] as String?;
        final why = d['why'] as String?;
        final pending = d['pending'] as Map<String, dynamic>?;
        final gratis = why != null && why != 'pagado';
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Soy Cinammon',
              icon: LucideIcons.gem,
              title: 'Premium',
              sub: 'Todo lo que era gratis sigue siéndolo. Premium añade los diseños, efectos y extras de abajo.',
            ),
            const SizedBox(height: 12),
            if (why != null)
              Box(
                color: C.tint,
                child: Row(children: [
                  const IconTile(LucideIcons.badgeCheck, color: C.green, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Tienes Premium', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      Text(
                        until != null ? 'Pagado hasta el ${_fecha(until)}.' : '${d['why_label'] ?? ''}, mientras lo seas.',
                        style: const TextStyle(color: C.muted),
                      ),
                    ]),
                  ),
                ]),
              ),
            if (pending != null) ...[const SizedBox(height: 10), _Pendiente(inv: pending, onChanged: _reload)],
            const SectionTitle('Lo que incluye'),
            Box(
              child: Column(children: [
                for (final p in (d['perks'] as List? ?? []))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(LucideIcons.check, size: 17, color: C.green),
                      const SizedBox(width: 10),
                      Expanded(child: Text('$p', style: const TextStyle(height: 1.4))),
                    ]),
                  ),
              ]),
            ),
            const SizedBox(height: 14),
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(money(d['eur'] as num? ?? 1.49), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
                  const Padding(padding: EdgeInsets.only(bottom: 6, left: 6), child: Text('al mes', style: TextStyle(color: C.muted))),
                ]),
                const SizedBox(height: 4),
                Text(
                  gratis
                      ? 'Ya lo tienes sin pagar. Si lo pagas, te queda aunque dejes de tenerlo gratis.'
                      : (until != null ? 'Si pagas otro mes ahora, se suma a lo que te queda.' : 'Sin permanencia: paga un mes y, si no renuevas, vuelves a Gratis sin perder nada de lo guardado.'),
                  style: const TextStyle(color: C.muted, height: 1.4, fontSize: 13),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: busy ? null : (pending != null ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => FacturaScreen(id: pending['id'] as int))).then((_) => _reload()) : _comprar),
                  icon: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(LucideIcons.shoppingCart, size: 18),
                  label: Text(pending != null ? 'Pagar la factura pendiente' : (until != null ? 'Pagar otro mes' : 'Hazte Premium')),
                ),
              ]),
            ),
          ],
        );
      },
    ),
  );
}

/* ================================================================== Tienda de Minecraft */

class MinecraftTiendaScreen extends StatefulWidget {
  const MinecraftTiendaScreen({super.key});
  @override
  State<MinecraftTiendaScreen> createState() => _MinecraftTiendaScreenState();
}

class _MinecraftTiendaScreenState extends State<MinecraftTiendaScreen> {
  int _v = 0;
  bool busy = false;

  Future<void> _reload() async => setState(() => _v++);

  Color _rareza(String? r) => switch (r) { 'épico' => const Color(0xFFC084FC), 'raro' => C.cyan, _ => C.muted };

  /// Elegir cómo pagar: cinetas (al momento) o euros (factura).
  Future<void> _comprar(String what, String name, num? eur, int? coins, int saldo) async {
    final pay = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          const SizedBox(height: 4),
          const Text('Es para siempre y solo cambia el aspecto: no da ventajas en los juegos.', style: TextStyle(color: C.muted, fontSize: 13)),
          const SizedBox(height: 16),
          if (coins != null && coins > 0)
            FilledButton.icon(
              onPressed: saldo >= coins ? () => Navigator.pop(ctx, 'coins') : null,
              icon: const Cineta(size: 20),
              label: Text(saldo >= coins ? 'Pagar con $coins cinetas' : 'Te faltan ${coins - saldo} cinetas'),
            ),
          if (eur != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: () => Navigator.pop(ctx, 'eur'), icon: const Icon(LucideIcons.creditCard, size: 18), label: Text('Pagar ${money(eur)}')),
          ],
        ]),
      ),
    );
    if (pay == null || !mounted) return;
    setState(() => busy = true);
    try {
      final j = await Api.i.post('/tienda/minecraft', {'what': what, 'pay': pay});
      if (!mounted) return;
      if (j['invoice'] != null) {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => FacturaScreen(id: j['invoice'] as int)));
      } else {
        toast(context, '${j['message'] ?? 'Hecho.'}');
      }
      await _reload();
    } catch (e) {
      if (mounted) toast(context, _err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _abrirCaja() async {
    setState(() => busy = true);
    try {
      final j = await Api.i.post('/tienda/minecraft/caja', {});
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          icon: Icon(j['item'] != null ? LucideIcons.gift : LucideIcons.coins, size: 40, color: C.pink),
          title: Text(j['item'] != null ? '¡${j['name']}!' : 'Caja misteriosa'),
          content: Text('${j['msg'] ?? ''}${j['cat'] != null ? '\n${j['cat']} · ${j['rarity']}' : ''}', textAlign: TextAlign.center),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('¡Bien!'))],
        ),
      );
      await _reload();
    } catch (e) {
      if (mounted) toast(context, _err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _item(Map<String, dynamic> it, int saldo) {
    final owned = it['owned'] == true;
    final byRank = it['rank'] != null;
    return Box(
      padding: const EdgeInsets.all(12),
      onTap: owned || byRank || busy ? null : () => _comprar('${it['id']}', '${it['name']}', it['eur'] as num?, (it['coins'] as num?)?.toInt(), saldo),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(
          child: Image.network('${it['img']}', height: 64, filterQuality: FilterQuality.none, errorBuilder: (_, _, _) => const SizedBox(height: 64, child: Icon(LucideIcons.box, color: C.muted))),
        ),
        const SizedBox(height: 8),
        Text('${it['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
        Text('${it['desc']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 12, height: 1.3)),
        const Spacer(),
        if (owned)
          const _Pill('Lo tienes', C.green)
        else if (byRank)
          const _Pill('Con rango', C.amber)
        else
          Row(children: [
            const Cineta(size: 16),
            const SizedBox(width: 4),
            Text('${it['coins']}', style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('  o ${money(it['eur'] as num)}', style: const TextStyle(color: C.muted, fontSize: 12)),
          ]),
        if (!owned && it['rarity'] != null) ...[const SizedBox(height: 4), Text('${it['rarity']}', style: TextStyle(color: _rareza('${it['rarity']}'), fontSize: 11.5, fontWeight: FontWeight.w700))],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tienda de Minecraft')),
    body: Loader<Map<String, dynamic>>(
      key: ValueKey(_v),
      load: () => Api.i.get('/tienda/minecraft'),
      builder: (context, d, reload) {
        final saldo = (d['coins'] as num?)?.toInt() ?? 0;
        final box = (d['box'] as Map?) ?? {};
        final boxes = (d['boxes'] as num?)?.toInt() ?? 0;
        final items = _l(d['items']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Lobby de Minecraft',
              icon: LucideIcons.shoppingBag,
              title: 'Tienda de Minecraft',
              sub: 'Rangos, sombreros, estelas, mascotas y efectos para el lobby. Todo es para siempre y solo de aspecto.',
            ),
            const SizedBox(height: 12),
            Box(
              color: C.tint,
              child: Row(children: [
                const Cineta(size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('$saldo cinetas', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                    Text(d['rank'] != null ? 'Tu rango: ${d['rank']}' : 'Aún no tienes rango de Minecraft', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                  ]),
                ),
                TextButton(onPressed: () => openStore(context, 'coins'), child: const Text('Conseguir')),
              ]),
            ),
            for (final p in _l(d['pending'])) ...[const SizedBox(height: 8), _Pendiente(inv: p, onChanged: _reload)],
            const SectionTitle('Rangos'),
            for (final r in _l(d['ranks']))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  color: r['popular'] == true ? C.tint : null,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(LucideIcons.crown, color: _hex(r['color'] as String?, C.pink)),
                      const SizedBox(width: 8),
                      Text('${r['name']}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: _hex(r['color'] as String?, C.pink))),
                      if (r['popular'] == true) ...[const SizedBox(width: 8), _Pill('El más elegido', C.pink)],
                      const Spacer(),
                      if (r['owned'] == true)
                        const _Pill('Lo tienes', C.green)
                      else
                        Text(money((r['price'] as Map?)?['eur'] as num? ?? r['eur'] as num), style: const TextStyle(fontWeight: FontWeight.w900)),
                    ]),
                    const SizedBox(height: 8),
                    for (final p in (r['perks'] as List? ?? []))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Icon(LucideIcons.check, size: 15, color: C.green),
                          const SizedBox(width: 8),
                          Expanded(child: Text('$p', style: const TextStyle(fontSize: 13.5))),
                        ]),
                      ),
                    if (r['owned'] != true && r['price'] != null) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton(
                          onPressed: busy
                              ? null
                              : () => _comprar('${r['id']}', 'Rango ${r['name']}', (r['price'] as Map)['eur'] as num, ((r['price'] as Map)['coins'] as num).toInt(), saldo),
                          child: Text(d['rank'] != null ? 'Subir a ${r['name']}' : 'Comprar'),
                        ),
                      ),
                    ],
                  ]),
                ),
              ),
            const SectionTitle('Caja misteriosa'),
            Box(
              child: Row(children: [
                Image.network('${box['img']}', height: 56, filterQuality: FilterQuality.none, errorBuilder: (_, _, _) => const Icon(LucideIcons.package, size: 40, color: C.muted)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Algo que aún no tienes, al azar', style: TextStyle(fontWeight: FontWeight.w800)),
                    Text('Tienes $boxes ${boxes == 1 ? 'caja' : 'cajas'} · ${box['coins']} cinetas o ${money(box['eur'] as num? ?? 0.99)}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 8),
            Row(children: [
              if (boxes > 0) ...[
                Expanded(child: FilledButton.icon(onPressed: busy ? null : _abrirCaja, icon: const Icon(LucideIcons.gift, size: 18), label: const Text('Abrir una'))),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy ? null : () => _comprar('caja', 'Caja misteriosa', box['eur'] as num?, (box['coins'] as num?)?.toInt(), saldo),
                  icon: const Icon(LucideIcons.shoppingCart, size: 18),
                  label: const Text('Comprar caja'),
                ),
              ),
            ]),
            for (final c in _l(d['cats'])) ...[
              SectionTitle('${c['name']}'),
              Text('${c['desc']}', style: const TextStyle(color: C.muted, fontSize: 13)),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: .78,
                children: [for (final it in items.where((i) => i['cat'] == c['id'])) _item(it, saldo)],
              ),
            ],
          ],
        );
      },
    ),
  );
}
