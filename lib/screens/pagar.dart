import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import '../i18n.dart';

/// Pagar una factura y Mis compras con pantallas propias (1.1.3).
/// Transferencia y Bizum se pagan aquí (datos para copiar, aviso y justificante). PayPal y cripto abren su
/// página de pago en el navegador, ya con la sesión de la tienda: así lo piden ellos.

List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};

String fechaCorta(String? iso) {
  final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  if (d == null) return '';
  const meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
  return '${d.day} ${meses[d.month - 1]} ${d.year}';
}

const _estados = {
  'pending': ('Sin pagar', C.amber),
  'awaiting': ('Revisando el pago', C.cyan),
  'paid': ('Pagada', C.green),
  'cancelled': ('Cancelada', C.muted),
  'refunded': ('Devuelta', C.muted),
  'expired': ('Caducada', C.muted),
};

class EstadoFactura extends StatelessWidget {
  const EstadoFactura(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) {
    final e = _estados[status] ?? (status, C.muted);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: e.$2.withValues(alpha: .15), borderRadius: BorderRadius.circular(99)),
      child: Text(
        e.$1,
        style: TextStyle(color: e.$2, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

/// Abre la página de pago de una factura (la usa también la compra de un plan o de cinetas).
Future<void> abrirFactura(BuildContext context, int id) => Navigator.push(context, MaterialPageRoute(builder: (_) => FacturaScreen(id: id)));

class FacturaScreen extends StatefulWidget {
  const FacturaScreen({super.key, required this.id});
  final int id;
  @override
  State<FacturaScreen> createState() => _FacturaScreenState();
}

class _FacturaScreenState extends State<FacturaScreen> {
  String? metodo;
  final nota = TextEditingController();
  File? proof;
  bool busy = false;

  Future<void> _enlace(String con) async {
    try {
      final j = await Api.i.get('/tienda/facturas/${widget.id}/enlace?con=$con');
      if (mounted) await openUrl(context, '${j['url']}', external: true);
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _accion(Future<Map<String, dynamic>> Function() f, Future<void> Function() reload, {bool salir = false}) async {
    setState(() => busy = true);
    try {
      final r = await f();
      if (!mounted) return;
      toast(context, '${r['message'] ?? 'Hecho.'}');
      if (salir) {
        Navigator.pop(context);
      } else {
        await reload();
      }
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } catch (_) {
      if (mounted) toast(context, 'Sin conexión. Prueba otra vez.');
    }
    if (mounted) setState(() => busy = false);
  }

  Future<File?> _elegir() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 2000);
    return x == null ? null : File(x.path);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Pagar', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/tienda/facturas/${widget.id}'),
      builder: (context, d, reload) {
        final inv = _m(d['invoice']);
        final methods = _l(d['methods']);
        final status = '${inv['status']}';
        final abierta = status == 'pending';
        metodo ??= methods.isEmpty ? null : '${methods.first['key']}';
        final sel = methods.firstWhere((m) => m['key'] == metodo, orElse: () => {});
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Box(
              color: C.tint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('${inv['concept']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                      ),
                      EstadoFactura(status),
                    ],
                  ),
                  if ((inv['plan'] ?? '').toString().isNotEmpty && inv['plan'] != inv['concept']) Text('${inv['plan']}', style: const TextStyle(color: C.muted)),
                  const SizedBox(height: 10),
                  Text(
                    money((inv['amount'] as num?) ?? 0),
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: C.cyan),
                  ),
                  Text('Factura ${inv['number']}${inv['due_at'] != null && abierta ? ' · vence el ${fechaCorta('${inv['due_at']}')}' : ''}', style: const TextStyle(color: C.muted, fontSize: 13)),
                  if ((inv['admin_note'] ?? '').toString().isNotEmpty) ...[const SizedBox(height: 8), Text('Nota del equipo: ${inv['admin_note']}', style: const TextStyle(color: C.amber))],
                ],
              ),
            ),
            if (status == 'paid') ...[
              const SizedBox(height: 14),
              const Box(
                child: Row(
                  children: [
                    Icon(LucideIcons.circleCheck, color: C.green),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text('Pagada. ¡Gracias!', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
              if (d['document'] == true) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(onPressed: () => _enlace('doc'), icon: const Icon(LucideIcons.fileText), label: const Text('Ver la factura para imprimir o guardar')),
              ],
            ],
            if (status == 'awaiting') ...[
              const SizedBox(height: 14),
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Hemos recibido tu aviso de pago', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                      inv['has_proof'] == true
                          ? 'Con justificante. Activamos tu servicio en cuanto confirmemos el ingreso.'
                          : 'Activamos tu servicio en cuanto confirmemos el ingreso. Si subes el justificante, va más rápido.',
                      style: const TextStyle(color: C.muted),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () async {
                              final f = await _elegir();
                              if (f == null) return;
                              await _accion(() => Api.i.multipart('/tienda/facturas/${widget.id}/justificante', {}, fileField: 'proof', files: [f]), reload);
                            },
                      icon: const Icon(LucideIcons.imageUp),
                      label: Text(inv['has_proof'] == true ? 'Cambiar el justificante' : 'Subir justificante'),
                    ),
                  ],
                ),
              ),
            ],
            if (abierta && d['owner_free'] == true) ...[
              const SizedBox(height: 14),
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Eres Owner: no pagas', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    const Text('Se da por pagada a 0 € y se activa ya.', style: TextStyle(color: C.muted)),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: busy ? null : () => _accion(() => Api.i.post('/tienda/facturas/${widget.id}/gratis', {}), reload),
                      icon: const Icon(LucideIcons.badgeCheck),
                      label: const Text('Activar sin pagar'),
                    ),
                  ],
                ),
              ),
            ],
            if (abierta) ...[
              const SectionTitle('Cómo quieres pagar'),
              if (methods.isEmpty)
                const Box(
                  child: Text('Ahora mismo no hay métodos de pago disponibles. Prueba más tarde.', style: TextStyle(color: C.muted)),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final m in methods) ChoiceChip(label: Text('${m['label']}'), selected: metodo == m['key'], onSelected: (_) => setState(() => metodo = '${m['key']}'))],
              ),
              const SizedBox(height: 12),
              if (metodo == 'paypal' || metodo == 'crypto')
                Box(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        metodo == 'paypal' ? 'Se abre PayPal en el navegador para que apruebes el pago.' : 'Se abre la página de pago con criptomonedas en el navegador.',
                        style: const TextStyle(color: C.muted),
                      ),
                      const SizedBox(height: 4),
                      const Text('Al terminar, tu servicio se activa solo. Vuelve a la app y toca «Comprobar».', style: TextStyle(color: C.muted, fontSize: 13)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(onPressed: () => _enlace('$metodo'), icon: const Icon(LucideIcons.externalLink), label: Text('Pagar con ${sel['label']}')),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(onPressed: reload, child: const Text('Comprobar')),
                        ],
                      ),
                    ],
                  ),
                ),
              if (metodo == 'transfer' || metodo == 'bizum') ...[
                Box(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(metodo == 'bizum' ? 'Haz un Bizum con estos datos' : 'Haz la transferencia con estos datos', style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      for (final e in _m(sel['details']).entries) _Dato(e.key, '${e.value}'),
                      _Dato('Importe', money((inv['amount'] as num?) ?? 0).replaceAll(' €', ''), sufijo: ' €'),
                      _Dato('Concepto', '${inv['number']}'),
                      const SizedBox(height: 4),
                      const Text('Pon el número de factura en el concepto para que sepamos qué pagas.', style: TextStyle(color: C.muted, fontSize: 12)),
                    ],
                  ),
                ),
                const SectionTitle('Cuando lo hayas hecho'),
                TextField(
                  controller: nota,
                  maxLength: 255,
                  decoration: InputDecoration(labelText: metodo == 'bizum' ? 'Tu nombre o teléfono del Bizum' : 'A nombre de quién está la transferencia'),
                ),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final f = await _elegir();
                        if (f != null) setState(() => proof = f);
                      },
                      icon: const Icon(LucideIcons.imageUp),
                      label: Text(proof == null ? 'Justificante (opcional)' : 'Cambiar justificante'),
                    ),
                    if (proof != null) ...[const SizedBox(width: 8), const Icon(LucideIcons.circleCheck, color: C.green, size: 20)],
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () {
                          if (nota.text.trim().isEmpty) {
                            toast(context, metodo == 'bizum' ? 'Pon tu nombre o el teléfono del Bizum.' : 'Pon a nombre de quién está la transferencia.');
                            return;
                          }
                          _accion(
                            () => Api.i.multipart(
                              '/tienda/facturas/${widget.id}/avisar',
                              {'method': '$metodo', 'payer_note': nota.text.trim()},
                              fileField: 'proof',
                              files: proof == null ? const [] : [proof!],
                            ),
                            reload,
                          );
                        },
                  icon: const Icon(LucideIcons.send),
                  label: const Text('Ya he pagado'),
                ),
              ],
              if (d['can_cancel'] == true) ...[
                const SizedBox(height: 18),
                TextButton(
                  onPressed: busy ? null : () => _accion(() => Api.i.post('/tienda/facturas/${widget.id}/cancelar', {}), reload, salir: true),
                  child: const Text('Cancelar esta compra', style: TextStyle(color: Color(0xFFEF4444))),
                ),
              ],
            ],
          ],
        );
      },
    ),
  );
}

class _Dato extends StatelessWidget {
  const _Dato(this.k, this.v, {this.sufijo = ''});
  final String k, v, sufijo;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        SizedBox(
          width: 92,
          child: Text(k, style: const TextStyle(color: C.muted, fontSize: 13)),
        ),
        Expanded(
          child: SelectableText('$v$sufijo', style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: tr('Copiar'),
          onPressed: () {
            Clipboard.setData(ClipboardData(text: v));
            toast(context, '$k copiado.');
          },
          icon: const Icon(LucideIcons.copy, size: 16),
        ),
      ],
    ),
  );
}

/// Mis compras: lo que caduca (renovar) y todas las facturas.
class ComprasScreen extends StatelessWidget {
  const ComprasScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final body = Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/tienda/compras'),
      builder: (context, d, reload) {
        final ren = _l(d['renewals']);
        final inv = _l(d['invoices']);
        Future<void> ir(int id) async {
          await abrirFactura(context, id);
          await reload();
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            const SectionTitle('Renovaciones'),
            if (ren.isEmpty)
              const Box(
                child: Text('No tienes nada que caduque.', style: TextStyle(color: C.muted)),
              ),
            for (final r in ren)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _Renovacion(r: r, coins: (d['coins'] as num?)?.toInt() ?? 0, reload: reload, ir: ir),
              ),
            const SectionTitle('Facturas'),
            if (inv.isEmpty)
              const Box(
                child: Text('Aún no tienes facturas.', style: TextStyle(color: C.muted)),
              ),
            for (final i in inv)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  onTap: i['kind'] == 'receipt' ? null : () => ir((i['id'] as num).toInt()),
                  child: Row(
                    children: [
                      Icon(i['kind'] == 'receipt' ? LucideIcons.coins : (i['kind'] == 'coins' ? LucideIcons.coins : LucideIcons.receiptText), color: C.pink),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${i['concept']}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text('${i['number']} · ${fechaCorta('${i['created_at']}')}', style: const TextStyle(color: C.muted, fontSize: 12)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(i['kind'] == 'receipt' ? '${i['coins'] ?? 'Cinetas'}' : money((i['amount'] as num?) ?? 0), style: const TextStyle(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          EstadoFactura('${i['status']}'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
    if (embedded) return body;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis compras', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: body,
    );
  }
}

class _Renovacion extends StatelessWidget {
  const _Renovacion({required this.r, required this.coins, required this.reload, required this.ir});
  final Map<String, dynamic> r;
  final int coins;
  final Future<void> Function() reload;
  final Future<void> Function(int) ir;

  @override
  Widget build(BuildContext context) {
    final kind = '${r['kind']}';
    final date = DateTime.tryParse('${r['date']}')?.toLocal();
    final dias = date?.difference(DateTime.now()).inDays;
    final inv = r['invoice'] == null ? null : _m(r['invoice']);
    final suspended = r['suspended'] == true;
    return Box(
      color: suspended ? const Color(0x22EF4444) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(switch (kind) {
                'rank' => LucideIcons.crown,
                'domain' => LucideIcons.globe,
                'vps' => LucideIcons.hardDrive,
                'free' => LucideIcons.gift,
                _ => LucideIcons.server,
              }, color: suspended ? const Color(0xFFEF4444) : C.cyan),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('${r['sub']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                  ],
                ),
              ),
              if (r['price'] != null) Text('${money((r['price'] as num?) ?? 0)}/${r['unit'] ?? 'mes'}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            suspended
                ? 'Suspendido: renuévalo para volver a usarlo.'
                : (date == null
                      ? ''
                      : (dias! < 0 ? 'Caducado el ${fechaCorta('${r['date']}')}' : 'Caduca el ${fechaCorta('${r['date']}')} (${dias == 0 ? 'hoy' : 'en $dias ${dias == 1 ? 'día' : 'días'}'})')),
            style: TextStyle(color: suspended || (dias ?? 99) <= 3 ? const Color(0xFFF97316) : C.muted, fontSize: 13),
          ),
          const SizedBox(height: 10),
          if (kind == 'free')
            _RenovarGratis(r: r, coins: coins, reload: reload)
          else if (inv != null && inv['status'] != 'paid')
            FilledButton.icon(
              onPressed: () => ir((inv['id'] as num).toInt()),
              icon: const Icon(LucideIcons.creditCard, size: 18),
              label: Text(inv['status'] == 'awaiting' ? 'Ver el pago en revisión' : 'Pagar ${money((inv['amount'] as num?) ?? 0)}'),
            )
          else if (kind == 'server' || kind == 'rank')
            OutlinedButton.icon(
              onPressed: () async {
                try {
                  final j = await Api.i.post('/tienda/renovar', {'order_id': r['order_id']});
                  await ir((j['id'] as num).toInt());
                } on ApiError catch (e) {
                  if (context.mounted) toast(context, e.message);
                }
              },
              icon: const Icon(LucideIcons.repeat, size: 18),
              label: Text(r['invoice_on'] != null ? 'Renovar ya (la factura sale sola el ${fechaCorta('${r['invoice_on']}')})' : 'Renovar ya'),
            )
          else
            const Text('Su factura aparece aquí cuando toque renovarlo.', style: TextStyle(color: C.muted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _RenovarGratis extends StatelessWidget {
  const _RenovarGratis({required this.r, required this.coins, required this.reload});
  final Map<String, dynamic> r;
  final int coins;
  final Future<void> Function() reload;

  @override
  Widget build(BuildContext context) {
    final durs = _m(r['durations']);
    if (r['can_renew'] != true) return const Text('Se puede renovar en los 3 últimos días.', style: TextStyle(color: C.muted, fontSize: 12));
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in durs.entries)
          OutlinedButton(
            onPressed: (e.value as num) > coins
                ? null
                : () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: Text('Renovar ${e.key} días'),
                        content: Text('Cuesta ${e.value} cinetas. Tienes $coins.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
                          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Renovar')),
                        ],
                      ),
                    );
                    if (ok != true || !context.mounted) return;
                    try {
                      final j = await Api.i.post('/tienda/gratis/renovar', {'order_id': r['order_id'], 'days': int.parse(e.key), 'expected': e.value, 'until': r['until']});
                      if (context.mounted) toast(context, '${j['message']}');
                      await reload();
                    } on ApiError catch (err) {
                      if (context.mounted) toast(context, err.message);
                    }
                  },
            child: Text('${e.key} días · ${e.value} cinetas'),
          ),
      ],
    );
  }
}
