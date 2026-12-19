import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../nombres.dart';
import '../ui.dart';
import '../i18n.dart';

/// Dudas de la comunidad (1.1.1): las mismas preguntas que cinammon.net/dudas y #soporte de Discord.
/// Cualquiera pregunta y responde; quien pregunta marca la respuesta que le sirvió y el resto vota.

List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};

class DudasScreen extends StatefulWidget {
  const DudasScreen({super.key});
  @override
  State<DudasScreen> createState() => _DudasScreenState();
}

class _DudasScreenState extends State<DudasScreen> {
  String q = '', cat = '', ver = '';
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
      title: const Text('Dudas de la comunidad', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () async {
        final id = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => const NuevaDudaScreen()));
        setState(() => v++);
        if (id != null && context.mounted) await Navigator.push(context, MaterialPageRoute(builder: (_) => DudaScreen(id: id)));
      },
      icon: const Icon(LucideIcons.plus),
      label: const Text('Preguntar'),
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
            decoration: InputDecoration(hintText: tr('Busca antes de preguntar'), prefixIcon: Icon(LucideIcons.search, size: 18), isDense: true),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final (k, t) in const [('', 'Todas'), ('sin-responder', 'Sin responder'), ('resueltas', 'Resueltas'), ('mias', 'Mis preguntas')])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(label: Text(t), selected: ver == k, onSelected: (_) => setState(() => ver = k)),
                ),
            ],
          ),
        ),
        Expanded(
          child: Loader<Map<String, dynamic>>(
            key: ValueKey('$q|$cat|$ver|$v'),
            load: () => Api.i.get('/dudas?q=${Uri.encodeQueryComponent(q)}&categoria=$cat&ver=$ver'),
            builder: (context, d, reload) {
              final cats = _m(d['categories']);
              final list = _l(d['questions']);
              final st = _m(d['stats']);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                children: [
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(label: const Text('Todos los temas'), selected: cat.isEmpty, onSelected: (_) => setState(() => cat = '')),
                        ),
                        for (final e in cats.entries)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: FilterChip(label: Text('${e.value}'), selected: cat == e.key, onSelected: (_) => setState(() => cat = cat == e.key ? '' : e.key)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('${st['total'] ?? 0} preguntas · ${st['solved'] ?? 0} resueltas · ${st['answers'] ?? 0} respuestas', style: const TextStyle(color: C.muted, fontSize: 12)),
                  const SizedBox(height: 10),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Column(
                        children: [
                          const Icon(LucideIcons.messageCircleQuestion, size: 52, color: C.muted),
                          const SizedBox(height: 10),
                          Text(q.isNotEmpty ? 'Nadie ha preguntado eso todavía.' : 'Aún no hay preguntas aquí.', style: const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          const Text('Pregunta tú: la comunidad y el equipo te contestan.', style: TextStyle(color: C.muted)),
                        ],
                      ),
                    ),
                  for (final x in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Box(
                        onTap: () async {
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => DudaScreen(id: x['id'] as int)));
                          await reload();
                        },
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(x['solved'] == true ? LucideIcons.circleCheck : LucideIcons.circleHelp, color: x['solved'] == true ? C.green : C.muted),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (x['pinned'] == true) ...[Icon(LucideIcons.pin, size: 14, color: C.pink), const SizedBox(width: 4)],
                                      Expanded(
                                        child: Text('${x['title']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                      ),
                                    ],
                                  ),
                                  if (x['excerpt'] != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Text(
                                        '${x['excerpt']}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: C.muted, fontSize: 13),
                                      ),
                                    ),
                                  const SizedBox(height: 6),
                                  Text('${x['category_label']} · ${_m(x['author'])['name']} · ${ago('${x['at']}')} · ${x['answers']} respuestas', style: const TextStyle(color: C.muted, fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        ),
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

class DudaScreen extends StatefulWidget {
  const DudaScreen({super.key, required this.id});
  final int id;
  @override
  State<DudaScreen> createState() => _DudaScreenState();
}

class _DudaScreenState extends State<DudaScreen> {
  final c = TextEditingController();
  bool busy = false;
  int v = 0;

  Future<void> _do(Future<Map<String, dynamic>> Function() f) async {
    try {
      final r = await f();
      if (mounted && r['message'] != null) toast(context, '${r['message']}');
      setState(() => v++);
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Duda', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      key: ValueKey(v),
      load: () => Api.i.get('/dudas/${widget.id}'),
      builder: (context, d, reload) {
        final q = _m(d['question']);
        final answers = _l(d['answers']);
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                children: [
                  Text('${q['title']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Avatar(url: _m(q['author'])['avatar'] as String?, name: '${_m(q['author'])['name']}', size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Autor(_m(q['author']), '${q['category_label']} · ${ago('${q['at']}')} · ${q['views']} vistas'),
                      ),
                    ],
                  ),
                  if ((q['body'] ?? '').toString().isNotEmpty) ...[const SizedBox(height: 12), SelectableText('${q['body']}')],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (q['solved'] == true)
                        Chip(
                          avatar: const Icon(LucideIcons.circleCheck, size: 16, color: C.green),
                          label: const Text('Resuelta'),
                        ),
                      if (q['can_mark'] == true)
                        TextButton.icon(
                          onPressed: () => _do(() => Api.i.post('/dudas/${widget.id}/resuelta', {})),
                          icon: Icon(q['solved'] == true ? LucideIcons.rotateCcw : LucideIcons.check, size: 16),
                          label: Text(q['solved'] == true ? 'Quitar resuelta' : 'Marcar resuelta'),
                        ),
                      if (q['can_delete'] == true)
                        TextButton.icon(
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: const Text('¿Borrar la pregunta?'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
                                  FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Borrar')),
                                ],
                              ),
                            );
                            if (ok != true) return;
                            try {
                              await Api.i.delete('/dudas/${widget.id}');
                              if (context.mounted) Navigator.pop(context);
                            } on ApiError catch (e) {
                              if (context.mounted) toast(context, e.message);
                            }
                          },
                          icon: const Icon(LucideIcons.trash2, size: 16),
                          label: const Text('Borrar'),
                        ),
                    ],
                  ),
                  SectionTitle(answers.isEmpty ? 'Sin respuestas todavía' : '${answers.length} respuestas'),
                  for (final a in answers)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Box(
                        color: a['best'] == true ? const Color(0x2222C55E) : null,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Avatar(url: _m(a['author'])['avatar'] as String?, name: '${_m(a['author'])['name']}', size: 22),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _Autor(_m(a['author']), ago('${a['at']}')),
                                ),
                                if (a['best'] == true)
                                  const Text(
                                    'Le sirvió',
                                    style: TextStyle(color: C.green, fontWeight: FontWeight.w800, fontSize: 12),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SelectableText('${a['body']}'),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                TextButton.icon(
                                  onPressed: a['mine'] == true ? null : () => _do(() => Api.i.post('/dudas/respuestas/${a['id']}/voto', {})),
                                  icon: Icon(LucideIcons.thumbsUp, size: 16, color: a['voted'] == true ? C.pink : null),
                                  label: Text('Me sirvió · ${a['helpful']}'),
                                ),
                                const Spacer(),
                                if (q['can_mark'] == true)
                                  IconButton(
                                    tooltip: a['best'] == true ? 'Desmarcar' : 'Esta me sirvió',
                                    onPressed: () => _do(() => Api.i.post('/dudas/${widget.id}/mejor/${a['id']}', {})),
                                    icon: Icon(LucideIcons.badgeCheck, color: a['best'] == true ? C.green : C.muted, size: 20),
                                  ),
                                if (a['can_delete'] == true)
                                  IconButton(
                                    tooltip: tr('Borrar'),
                                    onPressed: () => _do(() => Api.i.delete('/dudas/respuestas/${a['id']}')),
                                    icon: const Icon(LucideIcons.trash2, color: C.muted, size: 18),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_l(d['related']).isNotEmpty) ...[
                    const SectionTitle('Parecidas ya resueltas'),
                    for (final r in _l(d['related']))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(LucideIcons.circleCheck, color: C.green),
                        title: Text('${r['title']}'),
                        onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => DudaScreen(id: r['id'] as int))),
                      ),
                  ],
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: c,
                        minLines: 1,
                        maxLines: 5,
                        decoration: InputDecoration(hintText: tr('Escribe tu respuesta'), isDense: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: busy
                          ? null
                          : () async {
                              if (c.text.trim().length < 2) return;
                              setState(() => busy = true);
                              await _do(() => Api.i.post('/dudas/${widget.id}/respuestas', {'body': c.text.trim()}));
                              c.clear();
                              if (mounted) setState(() => busy = false);
                            },
                      icon: const Icon(LucideIcons.send),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class NuevaDudaScreen extends StatefulWidget {
  const NuevaDudaScreen({super.key});
  @override
  State<NuevaDudaScreen> createState() => _NuevaDudaScreenState();
}

class _NuevaDudaScreenState extends State<NuevaDudaScreen> {
  final title = TextEditingController(), body = TextEditingController();
  String cat = 'general';
  bool busy = false;

  static const cats = {'general': 'General', 'minecraft': 'Minecraft', 'bots': 'Bots', 'web': 'Webs y dominios', 'panel': 'Panel y archivos', 'bases': 'Bases de datos', 'otros': 'Otros juegos'};

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Nueva duda', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: title,
          maxLength: 140,
          decoration: InputDecoration(labelText: tr('Tu pregunta'), hintText: tr('¿Cómo instalo plugins en mi servidor?')),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: cat,
          decoration: InputDecoration(labelText: tr('Tema')),
          items: [for (final e in cats.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (s) => setState(() => cat = s ?? 'general'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: body,
          minLines: 5,
          maxLines: 12,
          maxLength: 4000,
          decoration: InputDecoration(labelText: tr('Detalles (opcional)'), alignLabelWithHint: true),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: busy
              ? null
              : () async {
                  setState(() => busy = true);
                  try {
                    final r = await Api.i.post('/dudas', {'title': title.text.trim(), 'body': body.text.trim(), 'category': cat});
                    if (context.mounted) Navigator.pop(context, r['id'] as int?);
                  } on ApiError catch (e) {
                    if (context.mounted) toast(context, e.message);
                  }
                  if (mounted) setState(() => busy = false);
                },
          icon: const Icon(LucideIcons.send),
          label: const Text('Publicar'),
        ),
      ],
    ),
  );
}

/// Autor con su letra de Discord y, detrás, los datos en gris.
class _Autor extends StatelessWidget {
  const _Autor(this.a, this.datos);
  final Map<String, dynamic> a;
  final String datos;
  @override
  Widget build(BuildContext context) {
    const gris = TextStyle(color: C.muted, fontSize: 12);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Nombre('${a['name']}', foto: a['avatar'], style: gris),
        Text(' · $datos', style: gris),
      ],
    );
  }
}
