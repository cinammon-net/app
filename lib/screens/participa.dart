import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../nombres.dart';
import '../ui.dart';
import 'comentarios.dart';
import '../i18n.dart';

/// Participar con pantalla propia (1.1.4): sugerencias, reseñas, postulaciones al staff y el Rincón de Amigos.
/// Las mismas reglas que sugerencias., testimonios., postulaciones. y amigos.cinammon.net.

List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

Color _hex(String? h, Color def) {
  if (h == null || h.length != 7) return def;
  final v = int.tryParse(h.substring(1), radix: 16);
  return v == null ? def : Color(0xFF000000 | v);
}

/// Hace una acción y enseña su mensaje; true si fue bien.
Future<bool> _accion(BuildContext context, Future<Map<String, dynamic>> Function() f) async {
  try {
    final r = await f();
    if (context.mounted && r['message'] != null) toast(context, '${r['message']}');
    return true;
  } on ApiError catch (e) {
    if (context.mounted) toast(context, e.message);
  } catch (_) {
    if (context.mounted) toast(context, 'Sin conexión. Revisa internet y prueba otra vez.');
  }
  return false;
}

Future<bool> _seguro(BuildContext context, String pregunta, {String si = 'Sí'}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(pregunta),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(si)),
        ],
      ),
    ) ??
    false;

/* ===================================================================== sugerencias */

class SugerenciasScreen extends StatefulWidget {
  const SugerenciasScreen({super.key});
  @override
  State<SugerenciasScreen> createState() => _SugerenciasScreenState();
}

class _SugerenciasScreenState extends State<SugerenciasScreen> {
  String ver = 'abiertas', cat = '', q = '';
  int v = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Sugerencias', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () async {
        final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const NuevaSugerenciaScreen()));
        if (ok == true) setState(() => v++);
      },
      icon: const Icon(LucideIcons.lightbulb),
      label: const Text('Proponer idea'),
    ),
    body: Loader<Map<String, dynamic>>(
      key: ValueKey(v),
      load: () => Api.i.get('/sugerencias'),
      builder: (context, d, reload) {
        final cats = _m(d['categories']);
        final sts = _m(d['statuses']);
        final votes = _m(d['votes']);
        final mine = (d['mine'] as List? ?? []).map(_i).toSet();
        final st = _m(d['stats']);
        final all = _l(d['list']);
        final list = all.where((x) {
          if (cat.isNotEmpty && x['cat'] != cat) return false;
          if (ver == 'abiertas' && _m(sts[x['status']])['open'] != true) return false;
          if (ver == 'hechas' && x['status'] != 'done') return false;
          if (ver == 'mias' && !mine.contains(_i(x['id']))) return false;
          if (q.isNotEmpty && !'${x['title']} ${x['what']}'.toLowerCase().contains(q.toLowerCase())) return false;
          return true;
        }).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
          children: [
            Text('${st['total'] ?? 0} ideas · ${st['open'] ?? 0} abiertas · ${st['done'] ?? 0} hechas · ${st['votes'] ?? 0} votos', style: const TextStyle(color: C.muted, fontSize: 12)),
            const SizedBox(height: 8),
            TextField(
              onChanged: (s) => setState(() => q = s.trim()),
              decoration: InputDecoration(hintText: tr('Buscar una idea'), prefixIcon: Icon(LucideIcons.search, size: 18), isDense: true),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final (k, t) in const [('abiertas', 'Abiertas'), ('todas', 'Todas'), ('hechas', 'Hechas'), ('mias', 'Mis ideas')])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(label: Text(t), selected: ver == k, onSelected: (_) => setState(() => ver = k)),
                    ),
                ],
              ),
            ),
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
            const SizedBox(height: 8),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Column(
                  children: [
                    Icon(LucideIcons.lightbulb, size: 50, color: C.muted),
                    SizedBox(height: 10),
                    Text('No hay ideas con esos filtros.', style: TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            for (final x in list)
              _Sugerencia(
                x: x,
                cat: '${cats[x['cat']] ?? x['cat']}',
                st: _m(sts[x['status']]),
                mio: mine.contains(_i(x['id'])),
                voto: _i(votes['${x['id']}']),
                staff: d['staff'] == true,
                statuses: sts,
                onChanged: reload,
              ),
          ],
        );
      },
    ),
  );
}

class _Sugerencia extends StatefulWidget {
  const _Sugerencia({required this.x, required this.cat, required this.st, required this.mio, required this.voto, required this.staff, required this.statuses, required this.onChanged});
  final Map<String, dynamic> x, st, statuses;
  final String cat;
  final bool mio, staff;
  final int voto;
  final Future<void> Function() onChanged;
  @override
  State<_Sugerencia> createState() => _SugerenciaState();
}

class _SugerenciaState extends State<_Sugerencia> {
  late int up = _i(widget.x['up']), down = _i(widget.x['down']), voto = widget.voto;
  bool busy = false, abierta = false;

  Future<void> votar(int dir) async {
    if (widget.mio) {
      toast(context, 'No puedes votar tu propia idea: tu apoyo ya se da por hecho.');
      return;
    }
    if (widget.st['open'] != true) {
      toast(context, 'Esta idea ya está cerrada y no admite votos.');
      return;
    }
    setState(() => busy = true);
    try {
      final r = await Api.i.post('/sugerencias/${widget.x['id']}/voto', {'direction': dir});
      setState(() {
        up = _i(r['up']);
        down = _i(r['down']);
        voto = _i(r['mine']);
      });
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> cambiarEstado() async {
    String status = '${widget.x['status']}';
    final note = TextEditingController(text: '${widget.x['note'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('Cambiar el estado'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: status,
                items: [for (final e in widget.statuses.entries) DropdownMenuItem(value: e.key, child: Text('${_m(e.value)['label']}'))],
                onChanged: (s) => set(() => status = s ?? status),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: note,
                maxLines: 4,
                maxLength: 900,
                decoration: InputDecoration(labelText: tr('Nota del equipo (opcional)')),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Guardar')),
          ],
        ),
      ),
    );
    if (ok == true && mounted) {
      if (await _accion(context, () => Api.i.post('/sugerencias/${widget.x['id']}/estado', {'status': status, 'staff_note': note.text.trim()}))) await widget.onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final x = widget.x;
    final color = _hex(widget.st['color'] as String?, C.muted);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Box(
        onTap: () => setState(() => abierta = !abierta),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: busy ? null : () => votar(1),
                  icon: Icon(LucideIcons.thumbsUp, size: 20, color: voto == 1 ? C.green : C.muted),
                ),
                Text('${up - down}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: busy ? null : () => votar(-1),
                  icon: Icon(LucideIcons.thumbsDown, size: 20, color: voto == -1 ? C.amber : C.muted),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: color.withValues(alpha: .18), borderRadius: BorderRadius.circular(99)),
                        child: Text(
                          '${widget.st['label'] ?? x['status']}',
                          style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                      ),
                      Text(widget.cat, style: const TextStyle(color: C.muted, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('${x['title']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(
                    '${x['what']}',
                    maxLines: abierta ? null : 3,
                    overflow: abierta ? null : TextOverflow.ellipsis,
                    style: const TextStyle(color: C.muted),
                  ),
                  if (abierta && x['why'] != null) ...[
                    const SizedBox(height: 8),
                    const Text('Por qué', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    Text('${x['why']}', style: const TextStyle(color: C.muted)),
                  ],
                  if (x['note'] != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.only(left: 10),
                      decoration: BoxDecoration(
                        border: Border(left: BorderSide(color: color, width: 2)),
                      ),
                      // Como en sugerencias.cinammon.net: «Respuesta del equipo» encima del texto
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Respuesta del equipo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color)),
                          Text('${x['note']}', maxLines: abierta ? null : 2, overflow: abierta ? null : TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Avatar(url: x['avatar'] as String?, name: '${x['author']}', size: 20),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${x['author']}${widget.mio ? ' (tú)' : ''} · ${ago('${x['at']}')} · $up a favor, $down en contra',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: C.muted, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  // Siempre a la vista (1.8.5): se escribe aquí mismo
                  if ((x['thread'] ?? '') != '')
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ComentariosScreen(
                              ruta: '/sugerencias/${x['id']}',
                              kicker: 'Sugerencia',
                              titulo: '${x['title']}',
                              texto: [x['what'], x['why']].where((t) => t != null && t != '').join('\n\n'),
                              nota: x['note'] as String?,
                              thread: '${x['thread']}',
                            ),
                          ),
                        ),
                        icon: const Icon(LucideIcons.messageCircle, size: 16),
                        label: const Text('Comentarios'),
                      ),
                    ),
                  if (abierta && widget.staff)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(onPressed: cambiarEstado, icon: const Icon(LucideIcons.squarePen, size: 16), label: const Text('Cambiar el estado')),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NuevaSugerenciaScreen extends StatefulWidget {
  const NuevaSugerenciaScreen({super.key});
  @override
  State<NuevaSugerenciaScreen> createState() => _NuevaSugerenciaScreenState();
}

class _NuevaSugerenciaScreenState extends State<NuevaSugerenciaScreen> {
  final title = TextEditingController(), what = TextEditingController(), why = TextEditingController();
  String cat = 'general';
  bool busy = false;
  Timer? deb;
  List<Map<String, dynamic>> parecidas = [];

  static const cats = {'panel': 'Panel y Web', 'games': 'Servidores y Juegos', 'bot': 'Bot y Discord', 'billing': 'Tienda y Cinetas', 'infra': 'Infraestructura', 'app': 'App Cinammon', 'general': 'Otra idea'};

  @override
  void dispose() {
    deb?.cancel();
    super.dispose();
  }

  void buscar(String s) {
    deb?.cancel();
    deb = Timer(const Duration(milliseconds: 500), () async {
      if (s.trim().length < 4) {
        if (mounted) setState(() => parecidas = []);
        return;
      }
      try {
        final r = await Api.i.get('/sugerencias/parecidas?q=${Uri.encodeQueryComponent(s.trim())}');
        if (mounted) setState(() => parecidas = _l(r['list']));
      } catch (_) {}
    });
  }

  Future<void> enviar() async {
    final t = title.text.trim(), w = what.text.trim();
    if (t.length < 8) return toast(context, 'El título necesita al menos 8 letras.');
    if (w.length < 15) return toast(context, 'Explica la idea con al menos 15 letras.');
    setState(() => busy = true);
    final ok = await _accion(context, () => Api.i.post('/sugerencias', {'title': t, 'what': w, 'why': why.text.trim(), 'category': cat}));
    if (mounted) setState(() => busy = false);
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Proponer una idea', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Tu idea sale aquí, en la web y en el canal de sugerencias de Discord. La comunidad vota y el equipo responde.', style: TextStyle(color: C.muted)),
        const SizedBox(height: 14),
        TextField(
          controller: title,
          maxLength: 90,
          onChanged: buscar,
          decoration: InputDecoration(labelText: tr('Título'), hintText: tr('Modo oscuro en el panel')),
        ),
        if (parecidas.isNotEmpty)
          Box(
            color: C.tint,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('¿Es alguna de estas? Mejor vótala', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                for (final p in parecidas) Text('· ${p['title']} (${p['status_label']}, ${p['score']} votos)', style: const TextStyle(fontSize: 13)),
              ],
            ),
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
          controller: what,
          minLines: 4,
          maxLines: 10,
          maxLength: 1500,
          decoration: InputDecoration(labelText: tr('Qué propones'), alignLabelWithHint: true),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: why,
          minLines: 2,
          maxLines: 6,
          maxLength: 800,
          decoration: InputDecoration(labelText: tr('Por qué (opcional)'), alignLabelWithHint: true),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: busy ? null : enviar, icon: const Icon(LucideIcons.send), label: const Text('Publicar idea')),
        const SizedBox(height: 8),
        const Text(
          'Puedes proponer hasta 5 ideas al día.',
          textAlign: TextAlign.center,
          style: TextStyle(color: C.muted, fontSize: 12),
        ),
      ],
    ),
  );
}

/* ===================================================================== reseñas */

class Estrellas extends StatelessWidget {
  const Estrellas(this.n, {super.key, this.size = 16, this.onTap});
  final int n;
  final double size;
  final void Function(int)? onTap;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= 5; i++)
        GestureDetector(
          onTap: onTap == null ? null : () => onTap!(i),
          child: Padding(
            padding: EdgeInsets.only(right: size * .12),
            child: Icon(Icons.star_rounded, size: size * 1.15, color: i <= n ? C.amber : C.line),
          ),
        ),
    ],
  );
}

class ResenasScreen extends StatefulWidget {
  const ResenasScreen({super.key});
  @override
  State<ResenasScreen> createState() => _ResenasScreenState();
}

class _ResenasScreenState extends State<ResenasScreen> {
  int estrellas = 0, v = 0, page = 1;
  final extra = <Map<String, dynamic>>[];
  bool masBusy = false;

  void recargar() => setState(() {
    v++;
    page = 1;
    extra.clear();
  });

  Future<void> escribir([Map<String, dynamic>? r]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => EscribirResenaScreen(resena: r)));
    if (ok == true) recargar();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Reseñas', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    floatingActionButton: FloatingActionButton.extended(onPressed: () => escribir(), icon: const Icon(LucideIcons.star), label: const Text('Dejar reseña')),
    body: Loader<Map<String, dynamic>>(
      key: ValueKey('$estrellas|$v'),
      load: () => Api.i.get('/resenas${estrellas > 0 ? '?estrellas=$estrellas' : ''}'),
      builder: (context, d, reload) {
        final counts = _m(d['counts']);
        final total = _i(d['total']);
        final list = [..._l(d['list']), ...extra];
        final mine = _l(d['mine']);
        final last = _i(d['last_page']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
          children: [
            Box(
              color: C.tint,
              child: Row(
                children: [
                  Column(
                    children: [
                      Text('${d['avg']}'.replaceAll('.', ','), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900)),
                      Estrellas((d['avg'] as num? ?? 0).round(), size: 16),
                      const SizedBox(height: 4),
                      Text('$total ${total == 1 ? 'reseña' : 'reseñas'}', style: const TextStyle(color: C.muted, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      children: [
                        for (var s = 5; s >= 1; s--)
                          InkWell(
                            onTap: () => setState(() {
                              estrellas = estrellas == s ? 0 : s;
                              page = 1;
                              extra.clear();
                            }),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 14,
                                    child: Text(
                                      '$s',
                                      style: TextStyle(fontWeight: FontWeight.w700, color: estrellas == s ? C.pink : C.text),
                                    ),
                                  ),
                                  const Icon(Icons.star_rounded, size: 14, color: C.amber),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(99),
                                      child: LinearProgressIndicator(value: total > 0 ? _i(counts['$s']) / total : 0, minHeight: 7, backgroundColor: C.line, color: estrellas == s ? C.pink : C.amber),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 30,
                                    child: Text(
                                      '${_i(counts['$s'])}',
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(color: C.muted, fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (estrellas > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Text('Solo las de $estrellas ${estrellas == 1 ? 'estrella' : 'estrellas'}', style: const TextStyle(color: C.muted)),
                    TextButton(onPressed: () => setState(() => estrellas = 0), child: const Text('Ver todas')),
                  ],
                ),
              ),
            if (mine.isNotEmpty) ...[SectionTitle(mine.length == 1 ? 'Tu reseña' : 'Tus reseñas'), for (final r in mine) _Resena(r: r, onEdit: () => escribir(r), onChanged: recargar)],
            const SectionTitle('Lo que dice la gente'),
            if (list.isEmpty) const Text('Todavía no hay reseñas aquí.', style: TextStyle(color: C.muted)),
            for (final r in list) _Resena(r: r, onEdit: () => escribir(r), onChanged: recargar),
            if (page < last)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: OutlinedButton(
                  onPressed: masBusy
                      ? null
                      : () async {
                          setState(() => masBusy = true);
                          try {
                            final r = await Api.i.get('/resenas?page=${page + 1}${estrellas > 0 ? '&estrellas=$estrellas' : ''}');
                            setState(() {
                              page = _i(r['page']);
                              extra.addAll(_l(r['list']));
                            });
                          } catch (_) {}
                          if (mounted) setState(() => masBusy = false);
                        },
                  child: const Text('Ver más'),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _Resena extends StatelessWidget {
  const _Resena({required this.r, required this.onEdit, required this.onChanged});
  final Map<String, dynamic> r;
  final VoidCallback onEdit, onChanged;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(url: r['avatar'] as String?, name: '${r['name']}', size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Nombre('${r['name']}', foto: r['avatar'], sufijo: r['mine'] == true ? ' (tú)' : '', style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(ago('${r['at']}'), style: const TextStyle(color: C.muted, fontSize: 12)),
                  ],
                ),
              ),
              Estrellas(_i(r['rating'])),
              if (r['can_edit'] == true)
                PopupMenuButton<String>(
                  icon: const Icon(LucideIcons.ellipsisVertical, size: 18),
                  onSelected: (k) async {
                    if (k == 'edit') return onEdit();
                    if (await _seguro(context, '¿Borrar esta reseña?', si: 'Borrar') && context.mounted) {
                      if (await _accion(context, () => Api.i.delete('/resenas/${r['id']}'))) onChanged();
                    }
                  },
                  itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Cambiar')), PopupMenuItem(value: 'del', child: Text('Borrar'))],
                ),
            ],
          ),
          if ('${r['comment'] ?? ''}'.isNotEmpty) ...[const SizedBox(height: 8), Text('${r['comment']}')],
        ],
      ),
    ),
  );
}

class EscribirResenaScreen extends StatefulWidget {
  const EscribirResenaScreen({super.key, this.resena});
  final Map<String, dynamic>? resena;
  @override
  State<EscribirResenaScreen> createState() => _EscribirResenaScreenState();
}

class _EscribirResenaScreenState extends State<EscribirResenaScreen> {
  late int rating = _i(widget.resena?['rating']);
  late final comment = TextEditingController(text: '${widget.resena?['comment'] ?? ''}');
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final edit = widget.resena != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(edit ? 'Cambiar la reseña' : 'Dejar una reseña', style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('¿Qué tal con Cinammon? Tu opinión sale en testimonios.cinammon.net y nos ayuda muchísimo.', style: TextStyle(color: C.muted)),
          const SizedBox(height: 20),
          Center(child: Estrellas(rating, size: 40, onTap: (n) => setState(() => rating = n))),
          const SizedBox(height: 6),
          Center(
            child: Text(rating == 0 ? 'Toca las estrellas' : ['', 'Muy mal', 'Mal', 'Normal', 'Bien', 'Genial'][rating], style: const TextStyle(color: C.muted)),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: comment,
            minLines: 4,
            maxLines: 10,
            maxLength: 1000,
            decoration: InputDecoration(labelText: tr('Cuéntanos (opcional)'), alignLabelWithHint: true),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: busy
                ? null
                : () async {
                    if (rating == 0) return toast(context, 'Elige de 1 a 5 estrellas.');
                    setState(() => busy = true);
                    final body = {'rating': rating, 'comment': comment.text.trim()};
                    final ok = await _accion(context, () => edit ? Api.i.post('/resenas/${widget.resena!['id']}', body) : Api.i.post('/resenas', body));
                    if (mounted) setState(() => busy = false);
                    if (ok && context.mounted) Navigator.pop(context, true);
                  },
            icon: const Icon(LucideIcons.send),
            label: Text(edit ? 'Guardar' : 'Publicar reseña'),
          ),
        ],
      ),
    );
  }
}

/* ===================================================================== postulaciones al staff */

class UneteEquipoScreen extends StatelessWidget {
  const UneteEquipoScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Únete al equipo', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/postulaciones'),
      builder: (context, d, reload) {
        final positions = _l(d['positions']);
        final mine = _l(d['mine']);
        final owner = d['owner'] == true;
        final interest = d['interest'] == null ? null : _m(d['interest']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Box(
              color: C.tint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (n, t) in [
                    (1, 'Postúlate aquí, en la web o en Discord con /postular.'),
                    (2, 'Una IA lee tus respuestas y comprueba los requisitos. Si lo tiene claro, decide ella; si no, lo mira una persona del equipo.'),
                    (3, 'Si entras, empiezas ${d['trial_days']} días a prueba con tu rol y tus canales. Pasado ese tiempo, quedas confirmado.'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: C.pink,
                            child: Text(
                              '$n',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(t)),
                        ],
                      ),
                    ),
                  Text(
                    'Te avisamos por mensaje privado en Discord o por correo. Si no te aceptan, puedes volver a intentarlo pasados ${d['cooldown_days']} días. Administrador lo decide siempre el Owner.',
                    style: const TextStyle(color: C.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (owner)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Box(
                  child: Text('Eres Owner: aquí ves los puestos como están publicados. Las solicitudes y los puestos se llevan desde Gestión.', style: TextStyle(color: C.muted)),
                ),
              ),
            if (d['linked'] != true && !owner)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Box(
                  child: Text(
                    'Puedes unirte a los equipos sin Discord: se trabaja desde Mi equipo, en la web. Para Soporte, moderación y el Equipo Minecraft sí hace falta vincularlo en Cuenta.',
                    style: TextStyle(color: C.muted),
                  ),
                ),
              ),
            if (mine.isNotEmpty && !owner) ...[const SectionTitle('Mis postulaciones'), for (final a in mine) _MiPostulacion(a: a, onChanged: reload)],
            const SectionTitle('Puestos'),
            for (final p in positions)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  onTap: owner || p['blocker'] != null
                      ? null
                      : () async {
                          final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => PostularScreen(p: p)));
                          if (ok == true) await reload();
                        },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (p['badge'] != null)
                            Image.network('${p['badge']}', width: 30, height: 30, errorBuilder: (_, _, _) => Icon(LucideIcons.idCard, color: C.pink))
                          else
                            Icon(LucideIcons.idCard, color: C.pink),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text('${p['label']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          ),
                          Text(
                            p['open'] == true ? 'Abierto' : 'Cerrado',
                            style: TextStyle(color: p['open'] == true ? C.green : C.muted, fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('${p['about']}', style: const TextStyle(color: C.muted)),
                      const SizedBox(height: 8),
                      for (final r in (p['requires'] as List? ?? []))
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(LucideIcons.check, size: 14, color: C.muted),
                            ),
                            const SizedBox(width: 6),
                            Expanded(child: Text('$r', style: const TextStyle(fontSize: 13))),
                          ],
                        ),
                      if (!owner) ...[
                        const SizedBox(height: 10),
                        if (p['blocker'] != null)
                          Text('${p['blocker']}', style: const TextStyle(color: C.amber, fontSize: 13))
                        else
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.icon(
                              onPressed: () async {
                                final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => PostularScreen(p: p)));
                                if (ok == true) await reload();
                              },
                              icon: const Icon(LucideIcons.send, size: 16),
                              label: const Text('Postularme'),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            if (!owner) ...[
              const SectionTitle('Más adelante'),
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      interest == null
                          ? '¿No es buen momento? Apúntate a la lista: cuando busquemos gente, la miramos primero. No es una postulación.'
                          : 'Estás en la lista para: ${(interest['labels'] as List? ?? []).join(', ')}.',
                      style: const TextStyle(color: C.muted),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        FilledButton.tonal(
                          onPressed: () async {
                            final ok = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => InteresScreen(choices: _l(d['interest_choices']), actual: interest),
                              ),
                            );
                            if (ok == true) await reload();
                          },
                          child: Text(interest == null ? 'Apuntarme' : 'Cambiar'),
                        ),
                        if (interest != null) ...[
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () async {
                              if (await _accion(context, () => Api.i.delete('/postulaciones/interes'))) await reload();
                            },
                            child: const Text('Salir de la lista'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class _MiPostulacion extends StatelessWidget {
  const _MiPostulacion({required this.a, required this.onChanged});
  final Map<String, dynamic> a;
  final Future<void> Function() onChanged;
  @override
  Widget build(BuildContext context) {
    final color = switch ('${a['status']}') {
      'accepted' || 'confirmed' => C.green,
      'rejected' => C.amber,
      'pending' || 'review' => C.cyan,
      _ => C.muted,
    };
    final open = a['open'] == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${a['position']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                Text(
                  '${a['status_label']}',
                  style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ],
            ),
            Text(
              'Enviada ${ago('${a['at']}')} desde ${a['source'] == 'web' ? 'la web' : 'Discord'}${a['trial_until'] != null ? ' · la prueba termina ${_fechaCorta('${a['trial_until']}')}' : ''}',
              style: const TextStyle(color: C.muted, fontSize: 12),
            ),
            if (a['note'] != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.only(left: 10),
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: color, width: 2)),
                ),
                child: Text('${a['note']}', style: const TextStyle(fontSize: 13)),
              ),
            ],
            if (a['can_withdraw'] == true)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () async {
                    final ok = await _seguro(context, open ? '¿Retirar esta postulación?' : '¿Seguro que quieres dejar el puesto? Se te quitará el rol.', si: open ? 'Retirar' : 'Dejar el puesto');
                    if (ok && context.mounted && await _accion(context, () => Api.i.post('/postulaciones/${a['id']}/retirar', {}))) await onChanged();
                  },
                  child: Text(open ? 'Retirar' : 'Dejar el puesto'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _fechaCorta(String iso) {
  final t = DateTime.tryParse(iso)?.toLocal();
  return t == null ? '' : '${t.day}/${t.month}/${t.year}';
}

class PostularScreen extends StatefulWidget {
  const PostularScreen({super.key, required this.p});
  final Map<String, dynamic> p;
  @override
  State<PostularScreen> createState() => _PostularScreenState();
}

class _PostularScreenState extends State<PostularScreen> {
  late final qs = _l(widget.p['questions']);
  late final ctl = {for (final q in qs) '${q['id']}': TextEditingController()};
  bool busy = false;

  Future<void> enviar() async {
    for (final q in qs) {
      final v = ctl['${q['id']}']!.text.trim();
      if (v.length < _i(q['min'])) return toast(context, '«${q['label']}»: escribe al menos ${q['min']} caracteres.');
      if (q['url'] == true && v.isNotEmpty && !RegExp(r'^https?://\S+\.\S+', caseSensitive: false).hasMatch(v)) return toast(context, '«${q['label']}»: pon un enlace que empiece por https://');
    }
    if (!await _seguro(context, '¿Enviar la postulación a ${widget.p['label']}?', si: 'Enviar')) return;
    setState(() => busy = true);
    if (!mounted) return;
    final ok = await _accion(
      context,
      () => Api.i.post('/postulaciones', {
        'position': widget.p['key'],
        'a': {for (final e in ctl.entries) e.key: e.value.text.trim()},
      }),
    );
    if (mounted) setState(() => busy = false);
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('${widget.p['short']}', style: const TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('${widget.p['about']}', style: const TextStyle(color: C.muted)),
        const SizedBox(height: 16),
        for (final q in qs) ...[
          Text('${q['label']}', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ListenableBuilder(
            listenable: ctl['${q['id']}']!,
            builder: (context, _) {
              final n = ctl['${q['id']}']!.text.trim().length, min = _i(q['min']);
              return TextField(
                controller: ctl['${q['id']}'],
                minLines: q['long'] == true ? 3 : 1,
                maxLines: q['long'] == true ? 10 : 1,
                maxLength: _i(q['max']),
                decoration: InputDecoration(hintText: '${q['placeholder'] ?? ''}'.isEmpty ? null : '${q['placeholder']}', helperText: min > 0 && n < min ? 'Mínimo $min caracteres (llevas $n)' : null),
              );
            },
          ),
          const SizedBox(height: 10),
        ],
        FilledButton.icon(onPressed: busy ? null : enviar, icon: const Icon(LucideIcons.send), label: const Text('Enviar postulación')),
      ],
    ),
  );
}

class InteresScreen extends StatefulWidget {
  const InteresScreen({super.key, required this.choices, this.actual});
  final List<Map<String, dynamic>> choices;
  final Map<String, dynamic>? actual;
  @override
  State<InteresScreen> createState() => _InteresScreenState();
}

class _InteresScreenState extends State<InteresScreen> {
  late final sel = {...(widget.actual?['positions'] as List? ?? []).map((e) => '$e')};
  late final note = TextEditingController(text: '${widget.actual?['note'] ?? ''}');
  bool busy = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Me interesa más adelante', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Marca los puestos que te gustarían. Cuando busquemos gente, miraremos esta lista primero.', style: TextStyle(color: C.muted)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in widget.choices)
              FilterChip(
                label: Text('${c['label']}'),
                selected: sel.contains('${c['key']}'),
                onSelected: (v) => setState(() {
                  final k = '${c['key']}';
                  if (k == 'any') {
                    sel
                      ..clear()
                      ..addAll(v ? ['any'] : []);
                  } else {
                    sel.remove('any');
                    v ? sel.add(k) : sel.remove(k);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: note,
          maxLines: 4,
          maxLength: 500,
          decoration: InputDecoration(labelText: tr('Algo que debamos saber (opcional)'), alignLabelWithHint: true),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy
              ? null
              : () async {
                  if (sel.isEmpty) return toast(context, 'Elige al menos un puesto.');
                  setState(() => busy = true);
                  final ok = await _accion(context, () => Api.i.post('/postulaciones/interes', {'positions': sel.toList(), 'note': note.text.trim()}));
                  if (mounted) setState(() => busy = false);
                  if (ok && context.mounted) Navigator.pop(context, true);
                },
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
}

/* ===================================================================== Rincón de Amigos */

const _notaColores = {'sky': Color(0xFF38BDF8), 'pink': Color(0xFFF472B6), 'amber': Color(0xFFFBBF24), 'lime': Color(0xFFA3E635), 'violet': Color(0xFFA78BFA)};

class RinconScreen extends StatelessWidget {
  const RinconScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Rincón de Amigos', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/rincon'),
      builder: (context, d, reload) {
        final owner = d['is_owner'] == true;
        final friends = _l(d['friends']);
        final notes = _l(d['notes']);
        final wishes = _l(d['wishes']);
        final lim = _m(d['limits']);
        final srv = _m(d['server']);
        final me = friends.where((f) => f['me'] == true).firstOrNull;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            if (me != null)
              Card(
                clipBehavior: Clip.antiAlias,
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(gradient: LinearGradient(colors: [C.pink.withValues(alpha: .35), C.purple.withValues(alpha: .3)])),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('CARNÉ DE AMIGO', style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.w800, fontSize: 12)),
                          const Spacer(),
                          Text('Nº ${me['number']}', style: const TextStyle(fontWeight: FontWeight.w900)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Avatar(url: me['avatar'] as String?, name: '${me['name']}', size: 52),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Nombre('${me['name']}', foto: me['avatar'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                                Text('Amigo desde el ${_fechaCorta('${me['since']}')}', style: const TextStyle(color: C.muted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (me['dedication'] != null) ...[const SizedBox(height: 12), Text('«${me['dedication']}»', style: const TextStyle(fontStyle: FontStyle.italic))],
                    ],
                  ),
                ),
              ),
            SectionTitle('Amigos (${friends.length} de ${d['max']})'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in friends)
                  owner
                      ? ActionChip(
                          avatar: Avatar(url: f['avatar'] as String?, name: '${f['name']}', size: 24),
                          label: Text('${f['number']}. ${f['name']}'),
                          onPressed: () => _dedicatoria(context, f, reload),
                        )
                      : Chip(
                          avatar: Avatar(url: f['avatar'] as String?, name: '${f['name']}', size: 24),
                          label: Text('${f['number']}. ${f['name']}${f['me'] == true ? ' (tú)' : ''}'),
                        ),
              ],
            ),
            if (owner)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Toca a un amigo para escribir su dedicatoria.', style: TextStyle(color: C.muted, fontSize: 12)),
              ),
            SectionTitle(
              'Muro de notas',
              trailing: TextButton.icon(onPressed: () => _nota(context, lim, reload), icon: const Icon(LucideIcons.plus, size: 16), label: const Text('Nota')),
            ),
            if (notes.isEmpty) const Text('Nadie ha dejado notas todavía.', style: TextStyle(color: C.muted)),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 220, mainAxisExtent: 150, mainAxisSpacing: 8, crossAxisSpacing: 8),
              children: [
                for (final n in notes)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (_notaColores[n['color']] ?? C.pink).withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: (_notaColores[n['color']] ?? C.pink).withValues(alpha: .5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Text('${n['body']}', overflow: TextOverflow.fade)),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${_m(n['author'])['name']} · ${ago('${n['at']}')}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: C.muted, fontSize: 11),
                              ),
                            ),
                            if (n['can_delete'] == true)
                              InkWell(
                                onTap: () async {
                                  if (await _seguro(context, '¿Quitar esta nota del muro?', si: 'Quitar') && context.mounted && await _accion(context, () => Api.i.delete('/rincon/posts/${n['id']}')))
                                    await reload();
                                },
                                child: const Icon(LucideIcons.x, size: 16, color: C.muted),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            SectionTitle(
              owner ? 'Pozo de los deseos (de todos)' : 'Pozo de los deseos',
              trailing: owner ? null : TextButton.icon(onPressed: () => _deseo(context, lim, reload), icon: const Icon(LucideIcons.sparkles, size: 16), label: const Text('Deseo')),
            ),
            if (!owner) Text('Pide lo que quieras: solo lo ves tú y el Owner. Hasta ${lim['open_wishes'] ?? 3} deseos esperando a la vez.', style: const TextStyle(color: C.muted, fontSize: 12)),
            const SizedBox(height: 6),
            if (wishes.isEmpty) const Text('No hay deseos en el pozo.', style: TextStyle(color: C.muted)),
            for (final w in wishes)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(w['granted_at'] != null ? LucideIcons.circleCheck : LucideIcons.sparkles, color: w['granted_at'] != null ? C.green : C.pink, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text('${w['body']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('${owner ? '${_m(w['author'])['name']} · ' : ''}${ago('${w['at']}')}${w['granted_at'] != null ? ' · concedido' : ''}', style: const TextStyle(color: C.muted, fontSize: 12)),
                      if (w['reply'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('Respuesta: ${w['reply']}', style: const TextStyle(fontSize: 13)),
                        ),
                      Row(
                        children: [
                          if (owner) TextButton(onPressed: () => _conceder(context, w, reload), child: Text(w['granted_at'] != null ? 'Dejar pendiente' : 'Conceder')),
                          if (owner || w['granted_at'] == null)
                            TextButton(
                              onPressed: () async {
                                if (await _seguro(context, '¿Retirar este deseo?', si: 'Retirar') && context.mounted && await _accion(context, () => Api.i.delete('/rincon/posts/${w['id']}')))
                                  await reload();
                              },
                              child: const Text('Retirar'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (srv['enabled'] == true) ...[
              const SectionTitle('Tu servidor de amigo'),
              for (final s in _l(srv['servers']))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Box(
                    child: Row(
                      children: [
                        Icon(LucideIcons.server, color: C.pink),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${s['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text(
                                '${s['egg'] ?? ''} · ${(_i(s['memory']) / 1024).toStringAsFixed(1).replaceAll('.', ',')} GB · ${s['cpu']} % CPU',
                                style: const TextStyle(color: C.muted, fontSize: 12),
                              ),
                              if (s['address'] != null) Text('${s['address']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (srv['can_create'] == true)
                FilledButton.icon(
                  onPressed: () async {
                    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ServidorAmigoScreen(srv: srv)));
                    if (ok == true) await reload();
                  },
                  icon: const Icon(LucideIcons.plus),
                  label: const Text('Crear mi servidor de amigo'),
                )
              else if (_l(srv['servers']).isEmpty)
                const Text('Ya no puedes crear más servidores de amigo.', style: TextStyle(color: C.muted)),
            ],
          ],
        );
      },
    ),
  );

  static Future<void> _nota(BuildContext context, Map<String, dynamic> lim, Future<void> Function() reload) async {
    final body = TextEditingController();
    String color = 'sky';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('Nueva nota'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: body,
                maxLines: 4,
                maxLength: 280,
                autofocus: true,
                decoration: InputDecoration(hintText: tr('Escribe algo bonito')),
              ),
              Row(
                children: [
                  for (final e in _notaColores.entries)
                    GestureDetector(
                      onTap: () => set(() => color = e.key),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: e.value,
                          shape: BoxShape.circle,
                          border: Border.all(color: color == e.key ? Colors.white : Colors.transparent, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Hasta ${lim['notes_per_day'] ?? 3} notas al día.', style: const TextStyle(color: C.muted, fontSize: 12)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Pegar en el muro')),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    if (body.text.trim().length < 2) return toast(context, 'Escribe un poco más.');
    if (await _accion(context, () => Api.i.post('/rincon/notas', {'body': body.text.trim(), 'color': color}))) await reload();
  }

  static Future<void> _deseo(BuildContext context, Map<String, dynamic> lim, Future<void> Function() reload) async {
    final body = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Lanzar un deseo'),
        content: TextField(
          controller: body,
          maxLines: 4,
          maxLength: 280,
          autofocus: true,
          decoration: InputDecoration(hintText: tr('¿Qué te gustaría?')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Lanzar al pozo')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    if (body.text.trim().length < 3) return toast(context, 'Escribe un poco más.');
    if (await _accion(context, () => Api.i.post('/rincon/deseos', {'body': body.text.trim()}))) await reload();
  }

  static Future<void> _conceder(BuildContext context, Map<String, dynamic> w, Future<void> Function() reload) async {
    final granted = w['granted_at'] == null;
    final reply = TextEditingController(text: '${w['reply'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(granted ? 'Conceder el deseo' : 'Dejarlo pendiente'),
        content: TextField(
          controller: reply,
          maxLines: 3,
          maxLength: 280,
          decoration: InputDecoration(labelText: tr('Respuesta (opcional)')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Guardar')),
        ],
      ),
    );
    if (ok == true && context.mounted && await _accion(context, () => Api.i.post('/rincon/deseos/${w['id']}', {'granted': granted, 'reply': reply.text.trim()}))) await reload();
  }

  static Future<void> _dedicatoria(BuildContext context, Map<String, dynamic> f, Future<void> Function() reload) async {
    final t = TextEditingController(text: '${f['dedication'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Dedicatoria para ${f['name']}'),
        content: TextField(
          controller: t,
          maxLines: 4,
          maxLength: 280,
          decoration: InputDecoration(hintText: tr('Sale en el reverso de su carné')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Guardar')),
        ],
      ),
    );
    if (ok == true && context.mounted && await _accion(context, () => Api.i.post('/rincon/dedicatoria/${f['id']}', {'dedication': t.text.trim()}))) await reload();
  }
}

class ServidorAmigoScreen extends StatefulWidget {
  const ServidorAmigoScreen({super.key, required this.srv});
  final Map<String, dynamic> srv;
  @override
  State<ServidorAmigoScreen> createState() => _ServidorAmigoScreenState();
}

class _ServidorAmigoScreenState extends State<ServidorAmigoScreen> {
  final name = TextEditingController();
  late final lim = _m(widget.srv['limits']);
  late double memory = (_m(lim['memory'])['default'] as num? ?? 2048).toDouble();
  late double cpu = (_m(lim['cpu'])['default'] as num? ?? 100).toDouble();
  late double disk = (_m(lim['disk'])['default'] as num? ?? 10240).toDouble();
  int? egg;
  bool busy = false;

  Widget slider(String label, String k, double v, String Function(double) f, void Function(double) set) {
    final m = _m(lim[k]);
    final min = (m['min'] as num).toDouble(), max = (m['max'] as num).toDouble(), step = (m['step'] as num).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text(
              f(v),
              style: TextStyle(color: C.pink, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        Slider(value: v, min: min, max: max, divisions: ((max - min) / step).round(), onChanged: (x) => setState(() => set(x))),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final eggs = _l(widget.srv['eggs']);
    String gb(double mb) => '${(mb / 1024).toStringAsFixed(mb % 1024 == 0 ? 0 : 1).replaceAll('.', ',')} GB';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Servidor de amigo', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Un servidor de regalo por ser Amigo de Cinammon. Elige el juego y cuánta potencia quieres.', style: TextStyle(color: C.muted)),
          const SizedBox(height: 14),
          TextField(
            controller: name,
            maxLength: 60,
            decoration: InputDecoration(labelText: tr('Nombre del servidor')),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            initialValue: egg,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr('Juego o programa')),
            items: [
              for (final e in eggs)
                DropdownMenuItem(
                  value: _i(e['id']),
                  child: Text('${e['name']}${e['category'] != null ? ' · ${e['category']}' : ''}', overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => egg = v),
          ),
          const SizedBox(height: 16),
          slider('Memoria', 'memory', memory, gb, (x) => memory = x),
          slider('Procesador', 'cpu', cpu, (x) => '${x.round()} %', (x) => cpu = x),
          slider('Disco', 'disk', disk, gb, (x) => disk = x),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: busy
                ? null
                : () async {
                    if (name.text.trim().length < 2) return toast(context, 'Ponle un nombre.');
                    if (egg == null) return toast(context, 'Elige un juego.');
                    setState(() => busy = true);
                    final ok = await _accion(
                      context,
                      () => Api.i.post('/rincon/servidor', {'name': name.text.trim(), 'egg_id': egg, 'memory': memory.round(), 'cpu': cpu.round(), 'disk': disk.round()}),
                    );
                    if (mounted) setState(() => busy = false);
                    if (ok && context.mounted) Navigator.pop(context, true);
                  },
            icon: const Icon(LucideIcons.server),
            label: const Text('Crear servidor'),
          ),
        ],
      ),
    );
  }
}
