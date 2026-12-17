import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';
import 'discord_ui.dart';
import 'ticket_msg.dart';
import 'ayuda.dart' as ayuda;
import 'servidores.dart';
import 'tickets.dart';

/// Gestión: lo del equipo de Cinammon dentro de la app, según el rol (2026-12-15).
/// Owner y Admin: pedidos y pagos, usuarios, tickets, reportes, estado, staff y equipo.
/// Moderator y Helper: usuarios, tickets, estado y su equipo.
class GestionScreen extends StatelessWidget {
  const GestionScreen({super.key, required this.data, required this.onReload});
  final Map<String, dynamic> data;
  final Future<void> Function() onReload;

  static const _info = <String, (IconData, String, String, String)>{
    // id: icono, título, qué hay, qué cuenta el número
    'pedidos': (LucideIcons.receiptText, 'Pedidos y pagos', 'Confirmar pagos y ver pedidos', 'por confirmar'),
    'tickets': (LucideIcons.headset, 'Tickets', 'Contestar y cerrar tickets', 'abiertos'),
    'usuarios': (LucideIcons.users, 'Usuarios', 'Cuentas, roles y servidores', 'cuentas'),
    'reportes': (LucideIcons.triangleAlert, 'Reportes', 'Fallos, usuarios y errores', 'sin revisar'),
    'estado': (LucideIcons.activity, 'Estado del VPS', 'Nodos, memoria y servicios', 'encendidos'),
    'staff': (LucideIcons.userCheck, 'Postulaciones', 'Quien quiere entrar al staff', 'por decidir'),
    'equipo': (LucideIcons.listTodo, 'Mi equipo', 'Tareas, propuestas y ausencias', ''),
  };

  @override
  Widget build(BuildContext context) {
    final sections = (data['sections'] as List? ?? []).cast<String>();
    final counts = (data['counts'] as Map?)?.cast<String, dynamic>() ?? {};
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: C.pink,
          onRefresh: onReload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Gestión', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                  ),
                  if (data['role'] != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: C.tint,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: C.pink.withValues(alpha: .4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.shieldCheck, size: 14, color: C.pink),
                          const SizedBox(width: 5),
                          Text(
                            '${data['role']}',
                            style: TextStyle(color: C.pink, fontWeight: FontWeight.w800, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              const Text('Lo que te toca según tu rol, sin salir de la app.', style: TextStyle(color: C.muted)),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: wide ? 3 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: wide ? 1.6 : 1.1,
                children: [
                  for (final s in sections)
                    if (_info.containsKey(s)) _SectionCard(id: s, info: _info[s]!, count: counts[s] as num?, onBack: onReload),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.id, required this.info, this.count, required this.onBack});
  final String id;
  final (IconData, String, String, String) info;
  final num? count;
  final Future<void> Function() onBack;

  Widget _page() => switch (id) {
    'pedidos' => const PedidosScreen(),
    'tickets' => const TicketsStaffScreen(),
    'usuarios' => const UsuariosScreen(),
    'reportes' => const ReportesScreen(),
    'estado' => const EstadoVpsScreen(),
    'staff' => const PostulacionesScreen(),
    _ => const EquipoScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final alert = (id == 'pedidos' || id == 'tickets' || id == 'reportes' || id == 'staff') && (count ?? 0) > 0;
    return Box(
      padding: const EdgeInsets.all(14),
      color: alert ? C.tint : null,
      onTap: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => _page()));
        onBack();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: C.pink.withValues(alpha: .15), borderRadius: BorderRadius.circular(10)),
                child: Icon(info.$1, color: C.pink, size: 20),
              ),
              const Spacer(),
              if (count != null && info.$4.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$count',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: alert ? C.pink : C.text),
                    ),
                    Text(info.$4, style: const TextStyle(fontSize: 10.5, color: C.muted)),
                  ],
                ),
            ],
          ),
          const Spacer(),
          Text(info.$2, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 2),
          Text(
            info.$3,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: C.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/* ============================================================ piezas comunes */

Widget _pill(String text, Color color) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
  decoration: BoxDecoration(
    color: color.withValues(alpha: .14),
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: color.withValues(alpha: .45)),
  ),
  child: Text(
    text,
    style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700),
  ),
);

Widget _empty(String text, {IconData icon = LucideIcons.inbox}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 30),
  child: Column(
    children: [
      Icon(icon, size: 44, color: C.muted),
      const SizedBox(height: 12),
      Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: C.muted),
      ),
    ],
  ),
);

/// Fila de filtros con una opción elegida.
class _Chips extends StatelessWidget {
  const _Chips({required this.options, required this.value, required this.onChanged});
  final List<(String, String)> options;
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final o in options)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(o.$2),
              selected: value == o.$1,
              onSelected: (_) => onChanged(o.$1),
              selectedColor: C.pink.withValues(alpha: .25),
              side: BorderSide(color: value == o.$1 ? C.pink.withValues(alpha: .6) : C.line),
              showCheckmark: false,
            ),
          ),
      ],
    ),
  );
}

Future<String?> _ask(BuildContext context, {required String title, required String hint, String ok = 'Enviar', bool required = true}) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      backgroundColor: C.card,
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        minLines: 2,
        maxLines: 6,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () {
            if (required && c.text.trim().isEmpty) return;
            Navigator.pop(d, c.text.trim());
          },
          child: Text(ok),
        ),
      ],
    ),
  );
}

Future<bool> _confirm(BuildContext context, String title, String body, {String ok = 'Sí'}) async =>
    await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: C.card,
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(ok)),
        ],
      ),
    ) ==
    true;

String _q(Map<String, String> p) => p.entries.where((e) => e.value.isNotEmpty).map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}').join('&');

/* ============================================================ pedidos y pagos */

class PedidosScreen extends StatelessWidget {
  const PedidosScreen({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Pedidos y pagos', style: TextStyle(fontWeight: FontWeight.w800)),
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Pagos'),
            Tab(text: 'Pedidos'),
          ],
        ),
      ),
      body: const TabBarView(children: [_Pagos(), _Pedidos()]),
    ),
  );
}

class _Pagos extends StatefulWidget {
  const _Pagos();
  @override
  State<_Pagos> createState() => _PagosState();
}

class _PagosState extends State<_Pagos> with AutomaticKeepAliveClientMixin {
  int v = 0;
  @override
  bool get wantKeepAlive => true;

  Future<void> _act(Map<String, dynamic> i, String action) async {
    String? note;
    if (action == 'confirm') {
      if (!await _confirm(
        context,
        '¿Confirmar el pago?',
        '${i['number']} · ${money(i['amount'] as num)} de ${i['user']?['name'] ?? 'cliente'}.\nSe marca como pagada y se activa lo que compró.',
        ok: 'Confirmar',
      ))
        return;
    } else {
      if (!mounted) return;
      note = await _ask(context, title: 'Rechazar el pago', hint: 'Motivo: lo verá el cliente (por ejemplo, no ha llegado la transferencia)', ok: 'Rechazar');
      if (note == null) return;
    }
    try {
      final r = await Api.i.post('/admin/payments/${i['id']}/$action', {if (note != null) 'admin_note': note});
      if (mounted) toast(context, '${r['message'] ?? 'Hecho.'}');
      setState(() => v++);
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Widget _invoice(Map<String, dynamic> i, {bool actions = false}) => Box(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('${i['concept'] ?? i['number']}', style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            Text(
              money(i['amount'] as num? ?? 0),
              style: TextStyle(fontWeight: FontWeight.w900, color: C.pink),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text('${i['number']} · ${i['user']?['name'] ?? '—'} · ${ago((i['updated_at'] ?? i['created_at']) as String?)}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
        if ((i['payer_note'] ?? '') != '')
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('«${i['payer_note']}»', style: const TextStyle(fontStyle: FontStyle.italic)),
          ),
        if ((i['reference'] ?? '') != '')
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Referencia: ${i['reference']}', style: const TextStyle(fontSize: 12.5)),
          ),
        if (i['has_proof'] == true)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Icon(LucideIcons.paperclip, size: 14, color: C.pink),
                const SizedBox(width: 5),
                const Text('Subió justificante', style: TextStyle(fontSize: 12.5)),
              ],
            ),
          ),
        if (actions) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(onPressed: () => _act(i, 'reject'), icon: const Icon(LucideIcons.x, size: 16), label: const Text('Rechazar')),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(onPressed: () => _act(i, 'confirm'), icon: const Icon(LucideIcons.check, size: 16), label: const Text('Confirmar')),
              ),
            ],
          ),
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Loader<Map<String, dynamic>>(
      key: ValueKey(v),
      load: () => Api.i.get('/admin/payments'),
      builder: (context, d, reload) {
        final awaiting = (d['awaiting'] as List? ?? []).cast<Map<String, dynamic>>();
        final unpaid = (d['unpaid'] as List? ?? []).cast<Map<String, dynamic>>();
        final recent = (d['recent'] as List? ?? []).cast<Map<String, dynamic>>();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            SectionTitle('Por confirmar (${awaiting.length})'),
            if (awaiting.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text('Nadie ha avisado de un pago. Todo al día.', style: TextStyle(color: C.muted)),
              ),
            for (final i in awaiting) _invoice(i, actions: true),
            SectionTitle('Sin pagar (${unpaid.length})'),
            if (unpaid.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text('No hay facturas pendientes.', style: TextStyle(color: C.muted)),
              ),
            for (final i in unpaid) _invoice(i),
            SectionTitle('Últimos pagos'),
            for (final i in recent) _invoice(i),
          ],
        );
      },
    );
  }
}

class _Pedidos extends StatefulWidget {
  const _Pedidos();
  @override
  State<_Pedidos> createState() => _PedidosState();
}

class _PedidosState extends State<_Pedidos> with AutomaticKeepAliveClientMixin {
  String tipo = '';
  String q = '';
  int page = 1;
  final search = TextEditingController();
  Timer? deb;
  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    deb?.cancel();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: TextField(
            controller: search,
            onChanged: (s) {
              deb?.cancel();
              deb = Timer(
                const Duration(milliseconds: 450),
                () => setState(() {
                  q = s.trim();
                  page = 1;
                }),
              );
            },
            decoration: const InputDecoration(hintText: 'Buscar por cliente, servidor o #número', prefixIcon: Icon(LucideIcons.search, size: 18), isDense: true),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _Chips(
            options: const [('', 'Todos'), ('pago', 'De pago'), ('gratis', 'Gratis'), ('dominio', 'Dominios'), ('regalo', 'Regalos'), ('publicidad', 'Publicidad'), ('boost', 'Boost')],
            value: tipo,
            onChanged: (t) => setState(() {
              tipo = t;
              page = 1;
            }),
          ),
        ),
        Expanded(
          child: Loader<Map<String, dynamic>>(
            key: ValueKey('$tipo|$q|$page'),
            load: () => Api.i.get('/admin/orders?${_q({'tipo': tipo, 'q': q, 'page': '$page'})}'),
            builder: (context, d, reload) {
              final orders = (d['orders'] as List? ?? []).cast<Map<String, dynamic>>();
              final t = (d['totals'] as Map?)?.cast<String, dynamic>() ?? {};
              final last = d['last'] as int? ?? 1;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _Stat(label: 'Pedidos', value: '${t['count'] ?? 0}'),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stat(label: 'Cobrado', value: money(t['paid'] as num? ?? 0)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stat(label: 'Pendiente', value: money(t['pending'] as num? ?? 0)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (orders.isEmpty) _empty('No hay pedidos con estos filtros.'),
                  for (final o in orders)
                    Box(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '#${o['num'] ?? o['id']}',
                                style: const TextStyle(color: C.muted, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${o['name'] ?? '—'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                              _pill('${o['status_label'] ?? o['status']}', o['status'] == 'active' ? C.green : (o['status'] == 'pending' ? C.amber : C.muted)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${o['user']?['name'] ?? '—'} · ${o['detail'] ?? ''} · ${o['cycle'] ?? ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: C.muted, fontSize: 12.5),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(
                                (o['price'] as num? ?? 0) > 0 ? money(o['price'] as num) : 'Gratis',
                                style: TextStyle(color: C.pink, fontWeight: FontWeight.w800),
                              ),
                              if ((o['owed'] as num? ?? 0) > 0) ...[const SizedBox(width: 8), Text('debe ${money(o['owed'] as num)}', style: const TextStyle(color: C.amber, fontSize: 12.5))],
                              const Spacer(),
                              if (o['invoice_status_label'] != null) Text('${o['invoice_status_label']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                              if (o['renews_at'] != null) Text('  · renueva ${_date(o['renews_at'] as String)}', style: const TextStyle(color: C.muted, fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  if (last > 1)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(onPressed: page > 1 ? () => setState(() => page--) : null, icon: const Icon(LucideIcons.chevronLeft)),
                        Text('Página $page de $last', style: const TextStyle(color: C.muted)),
                        IconButton(onPressed: page < last ? () => setState(() => page++) : null, icon: const Icon(LucideIcons.chevronRight)),
                      ],
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

String _date(String iso) {
  final d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return '';
  const m = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
  return '${d.day} ${m[d.month - 1]}';
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: C.card,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: C.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: C.muted, fontSize: 11.5)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        ),
      ],
    ),
  );
}

/* ============================================================ usuarios */

class UsuariosScreen extends StatefulWidget {
  const UsuariosScreen({super.key});
  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  String q = '';
  int page = 1;
  Timer? deb;

  @override
  void dispose() {
    deb?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Usuarios', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: TextField(
            onChanged: (s) {
              deb?.cancel();
              deb = Timer(
                const Duration(milliseconds: 450),
                () => setState(() {
                  q = s.trim();
                  page = 1;
                }),
              );
            },
            decoration: const InputDecoration(hintText: 'Nombre, correo, nº de cuenta o ID de Discord', prefixIcon: Icon(LucideIcons.search, size: 18), isDense: true),
          ),
        ),
        Expanded(
          child: Loader<Map<String, dynamic>>(
            key: ValueKey('$q|$page'),
            load: () => Api.i.get('/admin/users?${_q({'q': q, 'page': '$page'})}'),
            builder: (context, d, reload) {
              final users = (d['users'] as List? ?? []).cast<Map<String, dynamic>>();
              final last = d['last'] as int? ?? 1;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                    child: Text('${d['total'] ?? users.length} cuentas', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                  ),
                  if (users.isEmpty) _empty('Nadie coincide con la búsqueda.', icon: LucideIcons.userX),
                  for (final u in users) _UserTile(u: u),
                  if (last > 1)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(onPressed: page > 1 ? () => setState(() => page--) : null, icon: const Icon(LucideIcons.chevronLeft)),
                        Text('Página $page de $last', style: const TextStyle(color: C.muted)),
                        IconButton(onPressed: page < last ? () => setState(() => page++) : null, icon: const Icon(LucideIcons.chevronRight)),
                      ],
                    ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}

const _staffRoles = {'Owner', 'Admin', 'Moderator', 'Helper'};

class _UserTile extends StatelessWidget {
  const _UserTile({required this.u});
  final Map<String, dynamic> u;
  @override
  Widget build(BuildContext context) {
    final roles = (u['roles'] as List? ?? []).cast<String>();
    final top = roles.firstWhere(_staffRoles.contains, orElse: () => roles.isNotEmpty ? roles.first : '');
    return Box(
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => UsuarioScreen(id: u['id'] as int, name: '${u['name']}'),
        ),
      ),
      child: Row(
        children: [
          Avatar(url: u['avatar'] as String?, name: '${u['name']}', size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${u['name']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text('nº ${u['id']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                  ],
                ),
                Text(
                  '${u['email'] ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: C.muted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          if (top.isNotEmpty) _pill(top, _staffRoles.contains(top) ? C.pink : C.cyan),
          const SizedBox(width: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.server, size: 14, color: C.muted),
              const SizedBox(width: 3),
              Text('${u['servers'] ?? 0}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
            ],
          ),
        ],
      ),
    );
  }
}

class UsuarioScreen extends StatelessWidget {
  const UsuarioScreen({super.key, required this.id, required this.name});
  final int id;
  final String name;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/admin/users/$id'),
      builder: (context, d, reload) {
        final u = (d['user'] as Map).cast<String, dynamic>();
        final roles = (u['roles'] as List? ?? []).cast<String>();
        final servers = (d['servers'] as List? ?? []).cast<Map<String, dynamic>>();
        final tickets = (d['tickets'] as List? ?? []).cast<Map<String, dynamic>>();
        Widget row(IconData i, String k, String v, {bool copy = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Icon(i, size: 16, color: C.muted),
              const SizedBox(width: 10),
              Text(k, style: const TextStyle(color: C.muted)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  v,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if (copy)
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: v));
                    toast(context, 'Copiado.');
                  },
                  child: const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Icon(LucideIcons.copy, size: 14, color: C.muted),
                  ),
                ),
            ],
          ),
        );
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Row(
              children: [
                Avatar(url: u['avatar'] as String?, name: '${u['name']}', size: 64),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${u['name']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                      Text('Cuenta nº ${u['id']}', style: const TextStyle(color: C.muted)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final r in roles) _pill(r, _staffRoles.contains(r) ? C.pink : C.cyan)]),
            const SizedBox(height: 12),
            Box(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                children: [
                  row(LucideIcons.mail, 'Correo', '${u['email']}', copy: true),
                  row(LucideIcons.badgeCheck, 'Correo verificado', u['email_verified'] == true ? 'Sí' : 'No'),
                  row(LucideIcons.messageCircle, 'Discord', u['discord'] == true ? (u['discord_id'] != null ? '${u['discord_id']}' : 'Vinculado') : 'Sin vincular', copy: u['discord_id'] != null),
                  row(LucideIcons.shieldCheck, 'Doble factor', u['two_factor'] == true ? 'Activado' : 'No'),
                  row(LucideIcons.calendar, 'Cuenta creada', u['created_at'] != null ? ago(u['created_at'] as String) : '—'),
                ],
              ),
            ),
            SectionTitle('Servidores (${servers.length})'),
            if (servers.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text('No tiene servidores.', style: TextStyle(color: C.muted)),
              ),
            for (final s in servers)
              Box(
                padding: const EdgeInsets.all(12),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServidorScreen(server: s))),
                child: Row(
                  children: [
                    Icon(LucideIcons.server, color: C.pink, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${s['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${s['game']} · ${s['plan'] ?? ''}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    _pill(s['status'] == 'online' ? 'Encendido' : 'Apagado', s['status'] == 'online' ? C.green : C.muted),
                  ],
                ),
              ),
            SectionTitle('Últimos tickets'),
            if (tickets.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text('No ha abierto tickets.', style: TextStyle(color: C.muted)),
              ),
            for (final t in tickets) _TicketTile(t: t),
          ],
        );
      },
    ),
  );
}

/* ============================================================ tickets */

class TicketsStaffScreen extends StatefulWidget {
  const TicketsStaffScreen({super.key});
  @override
  State<TicketsStaffScreen> createState() => _TicketsStaffScreenState();
}

class _TicketsStaffScreenState extends State<TicketsStaffScreen> {
  String estado = 'abiertos';
  String q = '';
  int v = 0;
  Timer? deb;

  @override
  void dispose() {
    deb?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Tickets del equipo', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: TextField(
            onChanged: (s) {
              deb?.cancel();
              deb = Timer(const Duration(milliseconds: 450), () => setState(() => q = s.trim()));
            },
            decoration: const InputDecoration(hintText: 'Asunto, cliente o #número', prefixIcon: Icon(LucideIcons.search, size: 18), isDense: true),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _Chips(
            options: const [('abiertos', 'Sin cerrar'), ('open', 'Esperan al equipo'), ('pending', 'Esperan al cliente'), ('closed', 'Cerrados'), ('todos', 'Todos')],
            value: estado,
            onChanged: (e) => setState(() => estado = e),
          ),
        ),
        Expanded(
          child: Loader<Map<String, dynamic>>(
            key: ValueKey('$estado|$q|$v'),
            load: () => Api.i.get('/admin/tickets?${_q({'estado': estado, 'q': q})}'),
            builder: (context, d, reload) {
              final list = (d['tickets'] as List? ?? []).cast<Map<String, dynamic>>();
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  if (list.isEmpty) _empty(estado == 'abiertos' ? 'No hay tickets sin cerrar. ¡Buen trabajo!' : 'No hay tickets aquí.', icon: LucideIcons.partyPopper),
                  for (final t in list) _TicketTile(t: t, onBack: () => setState(() => v++)),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}

class _TicketTile extends StatelessWidget {
  const _TicketTile({required this.t, this.onBack});
  final Map<String, dynamic> t;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (t['status']) {
      'open' => ('Espera al equipo', C.amber),
      'pending' => ('Espera al cliente', C.cyan),
      _ => ('Cerrado', C.muted),
    };
    return Box(
      padding: const EdgeInsets.all(12),
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TicketChat(id: t['id'] as int, subject: '${t['subject']}', staff: true),
          ),
        );
        onBack?.call();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#${t['id']}',
                style: const TextStyle(color: C.muted, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${t['subject']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              _pill(label, color),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              if (t['user'] != null) '${t['user']}',
              '${t['category_label'] ?? ''}',
              if ((t['level'] ?? 1) as num > 1) 'Nivel ${t['level']}',
              if (t['messages'] != null) '${t['messages']} mensajes',
              ago(t['updated_at'] as String?),
            ].where((e) => e.isNotEmpty).join(' · '),
            style: const TextStyle(color: C.muted, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

/* ============================================================ reportes */

class ReportesScreen extends StatefulWidget {
  const ReportesScreen({super.key});
  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  String tab = 'fallos';
  String estado = 'abiertos';
  int v = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Reportes', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'fallos', label: Text('Fallos'), icon: Icon(LucideIcons.bug, size: 16)),
              ButtonSegment(value: 'usuarios', label: Text('Usuarios'), icon: Icon(LucideIcons.flag, size: 16)),
              ButtonSegment(value: 'errores', label: Text('Errores'), icon: Icon(LucideIcons.triangleAlert, size: 16)),
            ],
            selected: {tab},
            onSelectionChanged: (s) => setState(() => tab = s.first),
            showSelectedIcon: false,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: _Chips(options: const [('abiertos', 'Sin revisar'), ('todos', 'Todos')], value: estado, onChanged: (e) => setState(() => estado = e)),
        ),
        Expanded(
          child: Loader<Map<String, dynamic>>(
            key: ValueKey('$tab|$estado|$v'),
            load: () => Api.i.get('/admin/reports?tab=$tab&estado=$estado'),
            builder: (context, d, reload) {
              final items = (d['items'] as List? ?? []).cast<Map<String, dynamic>>();
              final statuses = (d['statuses'] as List? ?? []).cast<Map<String, dynamic>>();
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  if (items.isEmpty) _empty('Nada sin revisar aquí.', icon: LucideIcons.circleCheck),
                  for (final it in items)
                    Box(
                      padding: const EdgeInsets.all(14),
                      onTap: () async {
                        final cambio = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ReporteScreen(tab: tab, item: it, statuses: statuses)));
                        if (cambio == true && mounted) setState(() => v++);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text('${it['title']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                              ),
                              const SizedBox(width: 8),
                              _pill('${it['status_label']}', it['status'] == 'pending' || it['status'] == 'open' ? C.amber : (it['status'] == 'review' ? C.cyan : C.green)),
                            ],
                          ),
                          if ('${it['body'] ?? ''}'.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text('${it['body']}', maxLines: 6, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5)),
                            ),
                          const SizedBox(height: 6),
                          Text(
                            [
                              if ((it['who'] ?? '') != '') '${it['who']}',
                              if ((it['where'] ?? '') != '') '${it['where']}',
                              if (it['extra'] != null) '${it['extra']}',
                              ago(it['at'] as String?),
                            ].join(' · '),
                            style: const TextStyle(color: C.muted, fontSize: 12),
                          ),
                          if ((it['note'] ?? '') != '')
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text('Nota: ${it['note']}', style: TextStyle(color: C.pink, fontSize: 12.5)),
                            ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}

/// Un reporte entero, como un ticket: todo el texto, datos, capturas y el estado (2026-12-17).
final _look = TicketLook(null);

class ReporteScreen extends StatefulWidget {
  const ReporteScreen({super.key, required this.tab, required this.item, required this.statuses});
  final String tab;
  final Map<String, dynamic> item;
  final List<Map<String, dynamic>> statuses;
  @override
  State<ReporteScreen> createState() => _ReporteScreenState();
}

class _ReporteScreenState extends State<ReporteScreen> {
  late final Map<String, dynamic> it = Map.of(widget.item);
  String get tab => widget.tab;
  bool cambiado = false;

  // Conversación como en los tickets (2026-12-17): hilo de Discord en los fallos, notas del equipo en lo demás
  final text = TextEditingController();
  final scroll = ScrollController();
  final images = <File>[];
  List<Map<String, dynamic>> msgs = [];
  String? where;
  bool sending = false;
  bool cargado = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    _load();
    timer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  @override
  void dispose() {
    timer?.cancel();
    text.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool bajar = false}) async {
    try {
      final j = await Api.i.get('/admin/reports/$tab/${it['id']}/chat');
      if (!mounted) return;
      final before = msgs.length;
      setState(() {
        msgs = (j['messages'] as List? ?? []).cast<Map<String, dynamic>>();
        where = j['where'] as String?;
        cargado = true;
      });
      if (bajar || (before > 0 && msgs.length != before)) _bottom();
    } catch (_) {
      if (mounted && !cargado) setState(() => cargado = true);
    }
  }

  void _bottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  });

  Future<void> _pick() async {
    final files = await ImagePicker().pickMultiImage(imageQuality: 85, limit: 6);
    setState(() => images.addAll(files.map((f) => File(f.path)).take(6 - images.length)));
  }

  Future<void> _send() async {
    if (text.text.trim().isEmpty && images.isEmpty) return;
    setState(() => sending = true);
    try {
      await Api.i.multipart('/admin/reports/$tab/${it['id']}/chat', {'message': text.text.trim()}, fileField: 'images[]', files: images);
      text.clear();
      images.clear();
      await _load(bajar: true);
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Widget _composer() => SafeArea(
    top: false,
    child: Container(
      padding: const EdgeInsets.all(8),
      decoration: const BoxDecoration(
        color: C.bar,
        border: Border(top: BorderSide(color: C.line)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (images.isNotEmpty)
          SizedBox(
            height: 70,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final f in images)
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: Stack(children: [
                    ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(f, width: 62, height: 62, fit: BoxFit.cover)),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: GestureDetector(
                        onTap: () => setState(() => images.remove(f)),
                        child: const CircleAvatar(radius: 10, backgroundColor: Colors.black87, child: Icon(LucideIcons.x, size: 13)),
                      ),
                    ),
                  ]),
                ),
            ]),
          ),
        Row(children: [
          IconButton(onPressed: sending ? null : _pick, icon: const Icon(LucideIcons.image, color: C.muted)),
          Expanded(
            child: TextField(
              controller: text,
              minLines: 1,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: where == 'discord' ? 'Escribe en el hilo…' : 'Escribe una nota…',
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: C.pink),
            onPressed: sending ? null : _send,
            icon: sending
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(LucideIcons.send, color: Colors.white),
          ),
        ]),
      ]),
    ),
  );

  Future<void> _change(Map<String, dynamic> it, List<Map<String, dynamic>> statuses) async {
    final st = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Cambiar estado', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            for (final s in statuses)
              ListTile(
                leading: Icon(s['key'] == it['status'] ? LucideIcons.circleCheck : LucideIcons.circle, color: s['key'] == it['status'] ? C.pink : C.muted),
                title: Text('${s['label']}'),
                onTap: () => Navigator.pop(c, '${s['key']}'),
              ),
          ],
        )),
      ),
    );
    if (st == null || st == it['status'] || !mounted) return;
    String? note;
    if (tab != 'errores') {
      note = await _ask(context, title: 'Nota para el equipo (opcional)', hint: tab == 'usuarios' ? 'Qué medidas se tomaron' : 'Qué se hizo o por qué', ok: 'Guardar', required: false);
      if (note == null) return;
    }
    try {
      await Api.i.post('/admin/reports/$tab/${it['id']}', {'status': st, if (note != null && note.isNotEmpty) 'note': note});
      if (mounted) toast(context, 'Guardado. Se avisa a quien lo reportó como desde la web.');
      setState(() {
        cambiado = true;
        it['status'] = st;
        it['status_label'] = '${statuses.firstWhere((s) => s['key'] == st, orElse: () => {'label': st})['label']}';
        if (note != null && note.isNotEmpty) it['note'] = note;
      });
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Widget _seccion(String titulo, Widget child) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(titulo, style: const TextStyle(color: C.muted, fontSize: 12.5, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      child,
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final texto = '${it['full'] ?? it['body'] ?? ''}'.trim();
    final details = (it['details'] as List? ?? []).cast<Map>();
    final shots = (it['shots'] as num?)?.toInt() ?? 0;
    final st = '${it['status']}';
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, cambiado);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${{'fallos': 'Fallo', 'usuarios': 'Reporte', 'errores': 'Error'}[tab]} #${it['id']}', style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(
              [
                if ((it['who'] ?? '') != '') '${it['who']}',
                if ((it['where'] ?? '') != '') '${it['where']}',
                ago(it['at'] as String?),
              ].join(' · '),
              style: const TextStyle(color: C.muted, fontSize: 12),
            ),
          ]),
          actions: [
            TextButton.icon(
              onPressed: () => _change(it, widget.statuses),
              icon: const Icon(LucideIcons.refreshCw, size: 16),
              label: const Text('Estado'),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(16, 8, 16, 20), children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: SelectableText('${it['title']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
                  const SizedBox(width: 8),
                  _pill('${it['status_label']}', st == 'pending' || st == 'open' ? C.amber : (st == 'review' ? C.cyan : C.green)),
                ]),
                if (it['extra'] != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${it['extra']}', style: const TextStyle(color: C.muted, fontSize: 12.5))),
                if (texto.isNotEmpty)
                  _seccion(tab == 'errores' ? 'Qué ha pasado' : 'Lo que cuenta', Box(padding: const EdgeInsets.all(14), child: SelectableText(texto, style: const TextStyle(fontSize: 14, height: 1.4)))),
                if (shots > 0)
                  _seccion('Capturas', Wrap(spacing: 8, runSpacing: 8, children: [
                    for (var i = 0; i < shots; i++)
                      GestureDetector(
                        onTap: () => showDialog(
                          context: context,
                          builder: (c) => Dialog(
                            backgroundColor: Colors.black,
                            insetPadding: const EdgeInsets.all(12),
                            child: InteractiveViewer(child: Image.network('${Api.base}/admin/reports/fallos/${it['id']}/captura/$i', headers: Api.i.authHeaders)),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network('${Api.base}/admin/reports/fallos/${it['id']}/captura/$i', headers: Api.i.authHeaders, height: 130, fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox(width: 130, height: 130, child: Icon(LucideIcons.imageOff, color: C.muted))),
                        ),
                      ),
                  ])),
                for (final d in details)
                  _seccion(
                    '${d['label']}',
                    '${d['value']}'.startsWith('http')
                        ? InkWell(
                            onTap: () => openUrl(context, '${d['value']}', external: true),
                            child: Text('${d['value']}', style: const TextStyle(color: C.cyan, fontSize: 13.5)),
                          )
                        : Box(
                            padding: const EdgeInsets.all(12),
                            child: SelectableText('${d['value']}', style: TextStyle(fontSize: d['label'] == 'Traza' ? 11.5 : 13.5, fontFamily: d['label'] == 'Traza' ? 'monospace' : null)),
                          ),
                  ),
                if ((it['note'] ?? '') != '')
                  _seccion(tab == 'usuarios' ? 'Nota interna' : 'Nota para quien lo reportó', Text('${it['note']}', style: TextStyle(color: C.pink, fontSize: 13.5))),
                _seccion(
                  where == 'discord' ? 'Conversación en el hilo de Discord' : 'Conversación del equipo',
                  !cargado
                      ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
                      : msgs.isEmpty
                          ? Text(
                              where == 'discord' ? 'Aún no hay mensajes en el hilo.' : 'Aún no hay notas. Lo que escribas aquí solo lo ve el equipo.',
                              style: const TextStyle(color: C.muted, fontSize: 13),
                            )
                          : Column(children: [
                              // Como en los tickets (2026-12-17): foto con marco, insignia, rol con su color y reacciones
                              for (final m in msgs)
                                TicketMessage(
                                  look: _look,
                                  dc: m['dc'] is Map ? dm(m['dc']) : null,
                                  name: '${m['author']}',
                                  avatar: m['avatar'] as String?,
                                  text: '${m['text'] ?? ''}',
                                  images: (m['images'] as List? ?? []).cast<String>(),
                                  at: m['at'] as String?,
                                  team: m['team'] == true,
                                  bot: m['bot'] == true,
                                  reactions: dl(m['reactions']),
                                ),
                            ]),
                ),
                if (where == 'discord')
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text('Lo que escribas sale en el hilo como tarjeta del equipo y lo ve quien lo reportó.', style: TextStyle(color: C.muted, fontSize: 12)),
                  ),
              ]),
            ),
            _composer(),
          ]),
        ),
      ),
    );
  }
}

/* ============================================================ estado */

class EstadoVpsScreen extends StatelessWidget {
  const EstadoVpsScreen({super.key});

  static String _gb(num? b) => b == null ? '—' : '${(b / 1073741824).toStringAsFixed(1)} GB';
  static String _up(int s) {
    final d = s ~/ 86400, h = (s % 86400) ~/ 3600;
    return d > 0 ? '$d d $h h' : '$h h ${(s % 3600) ~/ 60} min';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Estado del VPS', style: TextStyle(fontWeight: FontWeight.w800)),
      actions: [
        IconButton(
          tooltip: 'Página de estado',
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ayuda.EstadoScreen())),
          icon: const Icon(LucideIcons.globe),
        ),
      ],
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/admin/status'),
      builder: (context, d, reload) {
        final nodes = (d['nodes'] as List? ?? []).cast<Map<String, dynamic>>();
        final services = (d['services'] as List? ?? []).cast<Map<String, dynamic>>();
        final srv = (d['servers'] as Map?)?.cast<String, dynamic>() ?? {};
        final vps = (d['vps'] as Map?)?.cast<String, dynamic>();
        Widget bar(String label, num? used, num? total, String text) {
          final p = used != null && total != null && total > 0 ? (used / total).clamp(0.0, 1.0).toDouble() : null;
          final color = p == null || p < .7 ? C.pink : (p < .9 ? C.amber : const Color(0xFFEF4444));
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(label, style: const TextStyle(color: C.muted)),
                    const Spacer(),
                    Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
                if (p != null) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: LinearProgressIndicator(value: p, minHeight: 6, color: color, backgroundColor: C.line),
                  ),
                ],
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: _Stat(label: 'Servidores encendidos', value: '${srv['running'] ?? 0} de ${srv['total'] ?? 0}'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Stat(label: 'Nodos en línea', value: '${nodes.where((n) => n['online'] == true).length} de ${nodes.length}'),
                ),
              ],
            ),
            if (vps != null) ...[
              const SectionTitle('Máquina'),
              Box(
                child: Column(
                  children: [
                    bar('Carga (1 / 5 / 15 min)', (vps['load'] as List?)?.first as num?, vps['cpus'] as num?, (vps['load'] as List?)?.join(' · ') ?? '—'),
                    bar('Memoria', vps['mem_used'] as num?, vps['mem_total'] as num?, '${_gb(vps['mem_used'] as num?)} de ${_gb(vps['mem_total'] as num?)}'),
                    bar('Disco', vps['disk_used'] as num?, vps['disk_total'] as num?, '${_gb(vps['disk_used'] as num?)} de ${_gb(vps['disk_total'] as num?)}'),
                    bar('Encendida desde hace', null, null, _up(vps['uptime'] as int? ?? 0)),
                  ],
                ),
              ),
            ],
            const SectionTitle('Nodos'),
            for (final n in nodes)
              Box(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: n['online'] == true ? C.green : const Color(0xFFEF4444)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${n['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(
                            [
                              n['online'] == true ? 'En línea · ${n['latency']} ms' : 'Sin respuesta',
                              '${n['running']} de ${n['servers']} servidores',
                              if (n['version'] != null) 'Wings ${n['version']}',
                            ].join(' · '),
                            style: const TextStyle(color: C.muted, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    if (n['maintenance'] == true) _pill('Mantenimiento', C.amber),
                  ],
                ),
              ),
            const SectionTitle('Servicios'),
            Box(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  for (final s in services)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(s['ok'] == true ? LucideIcons.circleCheck : LucideIcons.circleX, color: s['ok'] == true ? C.green : const Color(0xFFEF4444)),
                      title: Text('${s['name']}'),
                      trailing: Text(s['ok'] == true ? 'Funciona' : 'Falla', style: TextStyle(color: s['ok'] == true ? C.green : const Color(0xFFEF4444))),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

/* ============================================================ postulaciones */

class PostulacionesScreen extends StatefulWidget {
  const PostulacionesScreen({super.key});
  @override
  State<PostulacionesScreen> createState() => _PostulacionesScreenState();
}

class _PostulacionesScreenState extends State<PostulacionesScreen> {
  String estado = 'abiertas';
  int v = 0;

  Future<void> _decide(Map<String, dynamic> a, String st) async {
    final label = switch (st) {
      'accepted' => 'Aceptar (entra en prueba)',
      'confirmed' => 'Confirmar en el equipo',
      'rejected' => 'No aceptar',
      _ => 'Sacar del equipo',
    };
    final reason = await _ask(
      context,
      title: label,
      hint: st == 'accepted' || st == 'confirmed' ? 'Mensaje para la persona (opcional)' : 'Motivo: se le explica a la persona',
      ok: 'Hecho',
      required: st == 'rejected' || st == 'removed',
    );
    if (reason == null) return;
    try {
      await Api.i.post('/admin/staff/${a['id']}', {'status': st, if (reason.isNotEmpty) 'reason': reason});
      if (mounted) {
        toast(context, 'Hecho. El bot le avisa y cambia sus roles en Discord.');
        Navigator.maybePop(context);
      }
      setState(() => v++);
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  void _open(Map<String, dynamic> a) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.card,
    builder: (c) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .8,
      builder: (c, sc) => ListView(
        controller: sc,
        padding: const EdgeInsets.all(18),
        children: [
          Row(
            children: [
              Avatar(url: a['avatar'] as String?, name: '${a['name']}', size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${a['name']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                    Text('${a['position_label']} · ${a['status_label']}', style: const TextStyle(color: C.muted)),
                  ],
                ),
              ),
              if (a['ai_score'] != null) _pill('IA ${a['ai_score']}/100', (a['ai_score'] as num) >= 70 ? C.green : C.amber),
            ],
          ),
          if ((a['ai'] ?? '') != '') ...[const SectionTitle('Lo que dice la IA'), Text('${a['ai']}')],
          const SectionTitle('Respuestas'),
          for (final q in (a['answers'] as List? ?? []).cast<Map<String, dynamic>>())
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${q['q']}',
                    style: TextStyle(color: C.pink, fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 3),
                  SelectableText('${q['a']}'),
                ],
              ),
            ),
          if ((a['reason'] ?? '') != '') ...[
            const SectionTitle('Motivo'),
            Text('${a['reason']}'),
            if (a['decided_by'] != null) Text('Decidió: ${a['decided_by']}', style: const TextStyle(color: C.muted, fontSize: 12)),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (a['status'] == 'pending' || a['status'] == 'review') ...[
                FilledButton.icon(onPressed: () => _decide(a, 'accepted'), icon: const Icon(LucideIcons.check, size: 16), label: const Text('Aceptar')),
                OutlinedButton.icon(onPressed: () => _decide(a, 'rejected'), icon: const Icon(LucideIcons.x, size: 16), label: const Text('No aceptar')),
              ],
              if (a['status'] == 'accepted')
                FilledButton.icon(onPressed: () => _decide(a, 'confirmed'), icon: const Icon(LucideIcons.badgeCheck, size: 16), label: const Text('Confirmar en el equipo')),
              if (a['status'] == 'accepted' || a['status'] == 'confirmed')
                OutlinedButton.icon(onPressed: () => _decide(a, 'removed'), icon: const Icon(LucideIcons.userMinus, size: 16), label: const Text('Sacar del equipo')),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _tile(Map<String, dynamic> a) => Box(
    padding: const EdgeInsets.all(12),
    onTap: () => _open(a),
    child: Row(
      children: [
        Avatar(url: a['avatar'] as String?, name: '${a['name']}', size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${a['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
              Text('${a['position_label']} · ${ago(a['at'] as String?)}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
            ],
          ),
        ),
        _pill('${a['status_label']}', switch (a['status']) {
          'confirmed' => C.green,
          'accepted' => C.cyan,
          'rejected' || 'removed' => C.muted,
          _ => C.amber,
        }),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Staff', style: TextStyle(fontWeight: FontWeight.w800)),
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Postulaciones'),
            Tab(text: 'Equipo actual'),
          ],
        ),
      ),
      body: Loader<Map<String, dynamic>>(
        key: ValueKey('$estado|$v'),
        load: () => Api.i.get('/admin/staff?estado=$estado'),
        builder: (context, d, reload) {
          final apps = (d['apps'] as List? ?? []).cast<Map<String, dynamic>>();
          final team = (d['team'] as List? ?? []).cast<Map<String, dynamic>>();
          return TabBarView(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                children: [
                  _Chips(options: const [('abiertas', 'Por decidir'), ('todas', 'Todas'), ('rejected', 'No aceptadas')], value: estado, onChanged: (e) => setState(() => estado = e)),
                  const SizedBox(height: 8),
                  if (apps.isEmpty) _empty('No hay postulaciones por decidir.', icon: LucideIcons.userCheck),
                  for (final a in apps) _tile(a),
                ],
              ),
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                    child: Text('${team.length} personas en el equipo', style: const TextStyle(color: C.muted)),
                  ),
                  for (final a in team) _tile(a),
                ],
              ),
            ],
          );
        },
      ),
    ),
  );
}

/* ============================================================ mi equipo */

class EquipoScreen extends StatefulWidget {
  const EquipoScreen({super.key});
  @override
  State<EquipoScreen> createState() => _EquipoScreenState();
}

class _EquipoScreenState extends State<EquipoScreen> {
  Map<String, dynamic>? d;
  String? error;

  @override
  void initState() {
    super.initState();
    _do({'op': 'state'});
  }

  Future<void> _do(Map<String, dynamic> body, {String? done}) async {
    try {
      final j = await Api.i.post('/admin/team', body);
      if (!mounted) return;
      setState(() {
        d = j;
        error = null;
      });
      if (done != null) toast(context, done);
    } on ApiError catch (e) {
      if (!mounted) return;
      if (d == null) {
        setState(() => error = e.message);
      } else {
        toast(context, e.message);
      }
    }
  }

  Future<void> _newTask(String team) async {
    final title = TextEditingController(), what = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: C.card,
        title: const Text('Nueva tarea'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              autofocus: true,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Título'),
            ),
            TextField(
              controller: what,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(labelText: 'Qué hay que hacer'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Crear')),
        ],
      ),
    );
    if (ok == true && title.text.trim().isNotEmpty) {
      await _do({'op': 'task', 'act': 'new', 'team': team, 'title': title.text.trim(), 'what': what.text.trim()}, done: 'Tarea creada.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final teams = (d?['teams'] as List? ?? []).cast<Map<String, dynamic>>();
    final mine = teams.where((t) => t['mine'] == true).toList();
    final proposals = (d?['proposals'] as List? ?? []).cast<Map<String, dynamic>>();
    final away = ((d?['away'] as Map?)?['list'] as List? ?? []).cast<Map<String, dynamic>>();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mi equipo', style: TextStyle(fontWeight: FontWeight.w800)),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Tareas'),
              Tab(text: 'Propuestas'),
              Tab(text: 'Ausencias'),
            ],
          ),
        ),
        body: d == null
            ? Center(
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
              )
            : TabBarView(
                children: [
                  RefreshIndicator(
                    color: C.pink,
                    onRefresh: () => _do({'op': 'state'}),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                      children: [
                        if (mine.isEmpty) _empty('No estás en ningún equipo todavía. Las tareas salen aquí cuando entres en uno.', icon: LucideIcons.users),
                        for (final t in mine) ...[
                          SectionTitle(
                            '${t['name']}',
                            trailing: TextButton.icon(onPressed: () => _newTask('${t['key']}'), icon: const Icon(LucideIcons.plus, size: 16), label: const Text('Tarea')),
                          ),
                          if ((t['tasks'] as List? ?? []).isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4),
                              child: Text('Sin tareas.', style: TextStyle(color: C.muted)),
                            ),
                          for (final k in (t['tasks'] as List? ?? []).cast<Map<String, dynamic>>())
                            Box(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '#${k['n']} ${k['title']}',
                                          style: TextStyle(fontWeight: FontWeight.w800, decoration: k['state'] == 'done' ? TextDecoration.lineThrough : null),
                                        ),
                                      ),
                                      _pill(
                                        switch (k['state']) {
                                          'doing' => 'En marcha',
                                          'done' => 'Hecha',
                                          _ => 'Por hacer',
                                        },
                                        switch (k['state']) {
                                          'doing' => C.cyan,
                                          'done' => C.green,
                                          _ => C.amber,
                                        },
                                      ),
                                    ],
                                  ),
                                  if ((k['what'] ?? '') != '')
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text('${k['what']}', style: const TextStyle(fontSize: 13.5)),
                                    ),
                                  const SizedBox(height: 4),
                                  Text(
                                    [if (k['who'] != null) 'La lleva ${k['who']['name']}', if (k['due'] != null) 'para ${k['due']}', 'creada por ${k['by']}'].join(' · '),
                                    style: const TextStyle(color: C.muted, fontSize: 12),
                                  ),
                                  if (k['state'] != 'done')
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Wrap(
                                        spacing: 8,
                                        children: [
                                          if (k['state'] == 'todo')
                                            FilledButton.tonal(
                                              onPressed: () => _do({'op': 'task', 'act': 'take', 'n': k['n']}, done: 'Es tuya.'),
                                              child: const Text('Cogerla'),
                                            ),
                                          if (k['who']?['me'] == true || (k['can'] is Map && k['can']['done'] == true))
                                            FilledButton(
                                              onPressed: () => _do({'op': 'task', 'act': 'done', 'n': k['n']}, done: '¡Hecha!'),
                                              child: const Text('Hecha'),
                                            ),
                                          if (k['who']?['me'] == true)
                                            OutlinedButton(
                                              onPressed: () => _do({'op': 'task', 'act': 'drop', 'n': k['n']}, done: 'La has soltado.'),
                                              child: const Text('Soltar'),
                                            ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            'Miembros: ${(t['members'] as List? ?? []).map((m) => '${m['name']}${m['lead'] == true ? ' (encargado)' : ''}').join(', ')}',
                            style: const TextStyle(color: C.muted, fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  ),
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    children: [
                      if (proposals.isEmpty) _empty('No hay propuestas.', icon: LucideIcons.lightbulb),
                      for (final p in proposals)
                        Box(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text('#${p['n']} ${p['title']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                  ),
                                  _pill('${p['label']}', switch (p['status']) {
                                    'ok' => C.green,
                                    'no' => C.muted,
                                    'study' => C.cyan,
                                    _ => C.amber,
                                  }),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text('${p['what']}', style: const TextStyle(fontSize: 13.5)),
                              if ((p['why'] ?? '') != '')
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text('Por qué: ${p['why']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                                ),
                              const SizedBox(height: 6),
                              Text('${p['topic']} · de ${p['by']} · ${ago(p['at'] as String?)}', style: const TextStyle(color: C.muted, fontSize: 12)),
                              if ((p['note'] ?? '') != '')
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text('${p['decidedBy'] ?? 'Decisión'}: ${p['note']}', style: TextStyle(color: C.pink, fontSize: 12.5)),
                                ),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: (p['can'] as Map?)?['vote'] == true ? () => _do({'op': 'pp', 'act': 'vote', 'n': p['n'], 'v': 1}) : null,
                                    icon: Icon(LucideIcons.thumbsUp, size: 18, color: p['my'] == 1 ? C.pink : C.muted),
                                  ),
                                  Text('${p['up'] ?? 0}'),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    onPressed: (p['can'] as Map?)?['vote'] == true ? () => _do({'op': 'pp', 'act': 'vote', 'n': p['n'], 'v': -1}) : null,
                                    icon: Icon(LucideIcons.thumbsDown, size: 18, color: p['my'] == -1 ? C.pink : C.muted),
                                  ),
                                  Text('${p['down'] ?? 0}'),
                                  const Spacer(),
                                  if ((p['can'] as Map?)?['decide'] == true) ...[
                                    TextButton(
                                      onPressed: () => _do({'op': 'pp', 'act': 'ok', 'n': p['n']}, done: 'Aprobada.'),
                                      child: const Text('Aprobar'),
                                    ),
                                    TextButton(
                                      onPressed: () async {
                                        final note = await _ask(context, title: 'No aprobar', hint: 'Explica por qué: lo verá quien la propuso', ok: 'Rechazar');
                                        if (note != null) await _do({'op': 'pp', 'act': 'no', 'n': p['n'], 'note': note}, done: 'Rechazada.');
                                      },
                                      child: const Text('Rechazar'),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    children: [
                      if (away.isEmpty) _empty('Nadie del staff está ausente ahora.', icon: LucideIcons.calendarCheck),
                      for (final a in away)
                        Box(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              const Icon(LucideIcons.plane, color: C.muted),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${a['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                    Text('${a['reason'] ?? ''}', style: const TextStyle(color: C.muted, fontSize: 13)),
                                  ],
                                ),
                              ),
                              if (a['until'] is num)
                                Text('hasta ${_date(DateTime.fromMillisecondsSinceEpoch((a['until'] as num).toInt()).toIso8601String())}', style: const TextStyle(color: C.muted, fontSize: 12)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
