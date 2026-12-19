import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import 'bots.dart';
import '../i18n.dart';

/// Sorteos y eventos del bot en la app (1.6.0, 2026-12-17). Antes abrían bot.cinammon.net/?sorteo=ID y ?eventos.
/// Datos: /api/app/v1/bot/sorteo/{id} y /bot/eventos (AppBotController, que pregunta al bot como la web).

List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
String _dias(int d) => d == 1 ? '1 día' : '$d días';

String _cuando(int ms) {
  if (ms <= 0) return '';
  final t = DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
  const m = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
  return '${t.day} ${m[t.month - 1]} ${t.year}, ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

String _falta(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms).difference(DateTime.now());
  if (d.isNegative) return 'ya';
  if (d.inDays > 0) return 'en ${d.inDays} d ${d.inHours % 24} h';
  if (d.inHours > 0) return 'en ${d.inHours} h ${d.inMinutes % 60} min';
  return 'en ${d.inMinutes % 60} min ${d.inSeconds % 60} s';
}

/* ================================================================== sorteo */

class SorteoScreen extends StatefulWidget {
  const SorteoScreen({super.key, required this.id});
  final String id;
  @override
  State<SorteoScreen> createState() => _SorteoScreenState();
}

class _SorteoScreenState extends State<SorteoScreen> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => mounted ? setState(() {}) : null); // cuenta atrás
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sorteo')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/bot/sorteo/${widget.id}'),
      builder: (context, d, reload) {
        final g = (d['sorteo'] as Map).cast<String, dynamic>();
        final guild = (g['guild'] as Map? ?? {}).cast<String, dynamic>();
        final state = '${g['state']}';
        final (tag, color, icon) = switch (state) {
          'activo' => ('En marcha', C.green, LucideIcons.sparkles),
          'pronto' => ('Empieza pronto', C.cyan, LucideIcons.clock),
          'done' => ('Terminado', C.amber, LucideIcons.trophy),
          _ => ('Cancelado', C.muted, LucideIcons.circleX),
        };
        final start = _i(g['start']), end = _i(g['end']);
        final won = (g['won'] as List? ?? []).map((e) => '$e').toList();
        final extra = (g['extra'] as List? ?? []).map((e) => '$e').toList();
        final cin = _i(g['cin']), winners = _i(g['winners']);
        final reglas = <(IconData, String)>[
          (LucideIcons.circleCheck, 'Pulsa «Participar» en el mensaje del sorteo en Discord.'),
          if (g['req'] != null) (LucideIcons.shield, 'Necesitas el rol ${g['req']}.'),
          if (_i(g['acct']) > 0) (LucideIcons.userPlus, 'Tu cuenta de Discord tiene que tener más de ${_dias(_i(g['acct']))}.'),
          if (_i(g['memb']) > 0) (LucideIcons.calendar, 'Tienes que llevar más de ${_dias(_i(g['memb']))} en el servidor.'),
          if (extra.isNotEmpty) (LucideIcons.sparkles, 'Con ${extra.join(', ')} tienes ${_i(g['extraN'])} ${_i(g['extraN']) == 1 ? 'entrada extra' : 'entradas extra'} por rol.'),
          if (cin > 0) (LucideIcons.coins, 'Los cinabrios ya están apartados y se entregan solos a quien gane${winners > 1 ? ', a partes iguales' : ''}.'),
        ];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            Row(children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: C.line,
                foregroundImage: '${guild['icon'] ?? ''}'.isNotEmpty ? NetworkImage('${guild['icon']}') : null,
                child: const Icon(LucideIcons.users, size: 16, color: C.muted),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text('${guild['name'] ?? 'Servidor de Discord'}', style: const TextStyle(fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: color.withValues(alpha: .13), borderRadius: BorderRadius.circular(99), border: Border.all(color: color.withValues(alpha: .4))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 14, color: color), const SizedBox(width: 6), Text(tag, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12.5))]),
              ),
            ),
            const SizedBox(height: 10),
            Text('${g['prize']}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1.2)),
            const SizedBox(height: 6),
            Text(
              switch (state) {
                'pronto' => 'Empieza ${_falta(start)} (${_cuando(start)}) · termina el ${_cuando(end)}',
                'activo' => 'Termina ${_falta(end)} · ${_cuando(end)}',
                'done' => 'Terminó el ${_cuando(end)}',
                _ => 'Iba a terminar el ${_cuando(end)}',
              },
              style: const TextStyle(color: C.muted),
            ),
            if (g['host'] != null) Text('Organiza ${g['host']}', style: const TextStyle(color: C.muted, fontSize: 13)),
            const SizedBox(height: 14),
            Box(
              child: Row(children: [
                _Num('Participan', fmt(_i(g['entries']))),
                _Num('Ganadores', '$winners'),
                if (cin > 0) _Num('Cinabrios', fmt(cin), color: C.amber),
              ]),
            ),
            if (state == 'done') ...[
              const SectionTitle('Ganadores'),
              if (won.isEmpty)
                const Box(child: Text('Nadie participó, así que no hubo ganador.', style: TextStyle(color: C.muted)))
              else
                Box(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final w in won)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(children: [const Icon(LucideIcons.trophy, size: 17, color: C.amber), const SizedBox(width: 10), Text(w, style: const TextStyle(fontWeight: FontWeight.w700))]),
                      ),
                    if (g['cinPaid'] == 'pagado') const Text('Los cinabrios ya están en su cartera.', style: TextStyle(color: C.muted, fontSize: 12.5)),
                  ]),
                ),
            ],
            const SectionTitle('Para participar'),
            Box(
              child: Column(children: [
                for (final (ic, t) in reglas)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(ic, size: 17, color: C.pink), const SizedBox(width: 10), Expanded(child: Text(t, style: const TextStyle(height: 1.4)))]),
                  ),
              ]),
            ),
            if (g['link'] != null && (state == 'activo' || state == 'pronto')) ...[
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => openUrl(context, '${g['link']}', external: true),
                icon: const Icon(LucideIcons.messageCircle, size: 18),
                label: const Text('Ir al sorteo en Discord'),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class _Num extends StatelessWidget {
  const _Num(this.label, this.value, {this.color});
  final String label, value;
  final Color? color;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: C.muted, fontSize: 12)),
      Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 19, color: color)),
    ]),
  );
}

/* ================================================================== eventos */

/// Quitar el formato de Discord que no se puede pintar aquí (marcas de hora, menciones) para la vista previa.
String _limpio(String s, [Map<String, dynamic> nombres = const {}]) => s
    .replaceAllMapped(RegExp(r'<@!?(\d+)>'), (m) => '@${nombres[m[1]] ?? 'usuario'}')
    .replaceAllMapped(RegExp(r'<t:(\d+)(?::[a-zA-Z])?>'), (m) => _cuando(int.parse(m[1]!) * 1000))
    .replaceAll(RegExp(r'<@&\d+>'), '@rol')
    .replaceAll(RegExp(r'<#\d+>'), '#canal')
    .replaceAll(RegExp(r'<a?:(\w+):\d+>'), ':\$1:')
    .replaceAll(RegExp(r'\*\*|__|~~'), '');

class EventosScreen extends StatefulWidget {
  const EventosScreen({super.key});
  @override
  State<EventosScreen> createState() => _EventosScreenState();
}

class _EventosScreenState extends State<EventosScreen> {
  int _v = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Eventos de la comunidad')),
    body: Loader<Map<String, dynamic>>(
      key: ValueKey(_v),
      load: () async => botOk(await Api.i.get('/bot/eventos')),
      builder: (context, d, reload) {
        final evs = _l(d['events']);
        final nom = d['menciones'] is Map ? (d['menciones'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Bot de Cinammon',
              icon: LucideIcons.calendarDays,
              title: 'Tus eventos',
              sub: 'Los eventos que has organizado tú (o todos, si eres de moderación). Puedes cambiar el título, el texto y el resumen; el mensaje de Discord se actualiza solo.',
            ),
            const SizedBox(height: 12),
            if (d['error'] != null)
              Box(child: Text('${d['error']}', style: const TextStyle(color: C.muted)))
            else if (evs.isEmpty)
              const Box(child: Text('No tienes eventos que puedas editar. Se crean en Discord, en el canal de eventos de la comunidad.', style: TextStyle(color: C.muted)))
            else
              for (final e in evs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Box(
                    onTap: () async {
                      final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => EventoEditarScreen(ev: e)));
                      if (ok == true) setState(() => _v++);
                    },
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(_limpio('${e['title']}', nom), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                        const Icon(LucideIcons.pencil, size: 17, color: C.muted),
                      ]),
                      const SizedBox(height: 4),
                      Text(_limpio('${'${e['sum'] ?? ''}'.trim().isNotEmpty ? e['sum'] : e['body'] ?? ''}', nom), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, height: 1.4)),
                      const SizedBox(height: 8),
                      Row(children: [
                        const Icon(LucideIcons.users, size: 15, color: C.cyan),
                        const SizedBox(width: 6),
                        Text('${_i(e['count'])} ${_i(e['count']) == 1 ? 'apuntado' : 'apuntados'}', style: const TextStyle(fontSize: 12.5)),
                        const Spacer(),
                        if (e['by'] != null) Text('de ${e['by']}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                      ]),
                    ]),
                  ),
                ),
          ],
        );
      },
    ),
  );
}

class EventoEditarScreen extends StatefulWidget {
  const EventoEditarScreen({super.key, required this.ev});
  final Map<String, dynamic> ev;
  @override
  State<EventoEditarScreen> createState() => _EventoEditarScreenState();
}

class _EventoEditarScreenState extends State<EventoEditarScreen> {
  late final _title = TextEditingController(text: '${widget.ev['title'] ?? ''}');
  late final _body = TextEditingController(text: '${widget.ev['body'] ?? ''}');
  late final _sum = TextEditingController(text: '${widget.ev['sum'] ?? ''}');
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _sum.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty) {
      toast(context, 'El evento necesita título y texto.');
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await Api.i.post('/bot/eventos', {
        'n': widget.ev['n'],
        'edited': widget.ev['edited'] ?? 0,
        'title': _title.text.trim(),
        'body': _body.text.trim(),
        'sum': _sum.text.trim(),
      });
      if (!mounted) return;
      if (r['error'] != null || r['link'] == true) {
        toast(context, '${r['error'] ?? 'Vincula tu Discord en Cuenta.'}');
      } else {
        toast(context, 'Guardado. El mensaje de Discord ya está cambiado.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) toast(context, e is ApiError ? e.message : 'No se pudo guardar. Prueba otra vez.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final joined = _l(widget.ev['joined']);
    return Scaffold(
      appBar: AppBar(title: const Text('Editar evento')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          TextField(controller: _title, maxLength: 90, decoration: InputDecoration(labelText: tr('Título'))),
          const SizedBox(height: 8),
          TextField(controller: _body, maxLength: 3600, minLines: 6, maxLines: 16, decoration: InputDecoration(labelText: tr('Texto del evento'), alignLabelWithHint: true)),
          const SizedBox(height: 8),
          TextField(controller: _sum, maxLength: 900, minLines: 2, maxLines: 6, decoration: InputDecoration(labelText: tr('Resumen (opcional)'), alignLabelWithHint: true)),
          const Text('Puedes usar el formato de Discord (**negrita**, <t:…> para horas). Se ve tal cual en el mensaje.', style: TextStyle(color: C.muted, fontSize: 12.5)),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _busy ? null : _guardar,
            icon: const Icon(LucideIcons.save, size: 18),
            label: Text(_busy ? 'Guardando…' : 'Guardar'),
          ),
          if (widget.ev['url'] != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: () => openUrl(context, '${widget.ev['url']}', external: true), icon: const Icon(LucideIcons.messageCircle, size: 18), label: const Text('Ver en Discord')),
          ],
          if (joined.isNotEmpty) ...[
            SectionTitle('Apuntados (${_i(widget.ev['count'])})'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final j in joined)
                Chip(
                  avatar: CircleAvatar(backgroundColor: C.line, foregroundImage: j['avatar'] != null ? NetworkImage('${j['avatar']}') : null),
                  label: Text('${j['name']}'),
                ),
            ]),
          ],
        ],
      ),
    );
  }
}
