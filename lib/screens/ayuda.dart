import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import 'comentarios.dart';
import 'dudas.dart';
import 'participa.dart';
import '../i18n.dart';

/// Ayuda dentro de la app (1.2.0, 2026-12-17): reportar un fallo, guías, novedades, estado y legal con pantalla
/// propia en vez de abrir la web. Los datos: /api/app/v1/ayuda (AppAyudaController en el panel).

List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};

const _meses = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];

/// «17 de diciembre de 2026, 14:05»
String _fechaLarga(String? iso, {bool hora = true}) {
  final t = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  if (t == null) return '';
  final h = '${t.hour}:${t.minute.toString().padLeft(2, '0')}';
  return '${t.day} de ${_meses[t.month - 1]} de ${t.year}${hora ? ', $h' : ''}';
}

(Color, String) _estado(String s) => switch (s) {
  'operational' => (C.green, 'Funciona'),
  'degraded' || 'partial_outage' => (C.amber, 'Lento'),
  'maintenance' => (const Color(0xFF60A5FA), 'Mantenimiento'),
  'outage' || 'major_outage' => (const Color(0xFFF87171), 'Caído'),
  _ => (C.muted, 'Sin datos'),
};

void _ir(BuildContext context, Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

/* ================================================================ portada */

class AyudaScreen extends StatelessWidget {
  const AyudaScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ayuda')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/ayuda'),
      builder: (context, d, reload) {
        final est = _m(d['estado']);
        final (color, _) = _estado('${est['status']}');
        final ver = _m(d['version']);
        final fallos = (d['fallos'] as num?)?.toInt() ?? 0;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Centro de ayuda',
              icon: LucideIcons.lifeBuoy,
              title: '¿En qué te ayudamos?',
              sub: 'Guías, novedades, el estado de los servicios y un sitio para avisarnos si algo falla. Todo sin salir de la app.',
            ),
            const SizedBox(height: 10),
            Box(
              onTap: () => _ir(context, const EstadoScreen()),
              child: Row(
                children: [
                  _Punto(color: color, size: 12),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${est['label'] ?? 'Estado de los servicios'}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                        const Text('Estado de los servicios', style: TextStyle(color: C.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  const Icon(LucideIcons.chevronRight, color: C.muted),
                ],
              ),
            ),
            const SectionTitle('Algo no va bien'),
            _Opcion(
              icon: LucideIcons.bug,
              color: const Color(0xFFF87171),
              title: 'Reportar un fallo',
              sub: fallos > 0 ? 'Tienes $fallos ${fallos == 1 ? 'aviso abierto' : 'avisos abiertos'}' : 'Cuéntanos qué falla y lo revisamos',
              onTap: () => _ir(context, const FallosScreen()),
            ),
            _Opcion(icon: LucideIcons.messageCircleQuestion, title: 'Dudas de la comunidad', sub: 'Pregunta y responde a otras personas', onTap: () => _ir(context, const DudasScreen())),
            _Opcion(icon: LucideIcons.lightbulb, color: C.amber, title: 'Sugerencias', sub: 'Propón ideas y vota las de los demás', onTap: () => _ir(context, const SugerenciasScreen())),
            const SectionTitle('Aprende'),
            _Opcion(
              icon: LucideIcons.bookOpen,
              color: C.cyan,
              title: 'Guías',
              sub: '${d['guias'] ?? ''} guías: errores comunes, SFTP, bases de datos…',
              onTap: () => _ir(context, const GuiasScreen()),
            ),
            _Opcion(
              icon: LucideIcons.sparkles,
              color: C.purple,
              title: 'Novedades',
              sub: ver.isEmpty ? 'Lo último de Cinammon' : '${ver['version']} · ${ver['title']}',
              onTap: () => _ir(context, const NovedadesScreen()),
            ),
            const SectionTitle('Cinammon'),
            _Opcion(icon: LucideIcons.activity, color: C.green, title: 'Estado de los servicios', sub: 'Webs, bots y servidores, con su historial', onTap: () => _ir(context, const EstadoScreen())),
            _Opcion(icon: LucideIcons.scale, color: C.muted, title: 'Legal', sub: 'Términos, privacidad, reembolsos y cookies', onTap: () => _ir(context, const LegalScreen())),
          ],
        );
      },
    ),
  );
}

class _Punto extends StatelessWidget {
  const _Punto({required this.color, this.size = 9});
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: color.withValues(alpha: .55), blurRadius: size)],
    ),
  );
}

class _Opcion extends StatelessWidget {
  const _Opcion({required this.icon, required this.title, required this.sub, required this.onTap, this.color});
  final IconData icon;
  final String title, sub;
  final VoidCallback onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Box(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          IconTile(icon, color: color),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 2),
                Text(
                  sub,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: C.muted, fontSize: 12.5, height: 1.35),
                ),
              ],
            ),
          ),
          const Icon(LucideIcons.chevronRight, color: C.muted, size: 20),
        ],
      ),
    ),
  );
}

/* ======================================================= reportar un fallo */

class FallosScreen extends StatefulWidget {
  const FallosScreen({super.key});
  @override
  State<FallosScreen> createState() => _FallosScreenState();
}

class _FallosScreenState extends State<FallosScreen> {
  final title = TextEditingController(), what = TextEditingController(), steps = TextEditingController(), expected = TextEditingController();
  String? area;
  final shots = <File>[];
  bool sending = false;
  Key key = UniqueKey();

  @override
  void dispose() {
    for (final c in [title, what, steps, expected]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    if (area == null) return toast(context, 'Elige dónde está el fallo.');
    if (title.text.trim().length < 8) return toast(context, 'Resume el fallo en una frase un poco más larga.');
    if (what.text.trim().length < 15) return toast(context, 'Cuéntanos un poco más qué pasa (al menos 15 caracteres).');
    setState(() => sending = true);
    try {
      final r = await Api.i.multipart('/ayuda/fallos', {
        'area': area!,
        'title': title.text.trim(),
        'what': what.text.trim(),
        if (steps.text.trim().isNotEmpty) 'steps': steps.text.trim(),
        if (expected.text.trim().isNotEmpty) 'expected': expected.text.trim(),
      }, files: shots);
      if (!mounted) return;
      toast(context, '${r['message'] ?? 'Gracias, ya lo tenemos.'}');
      for (final c in [title, what, steps, expected]) {
        c.clear();
      }
      setState(() {
        shots.clear();
        area = null;
        key = UniqueKey();
      });
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } catch (_) {
      if (mounted) toast(context, 'Sin conexión. Revisa internet y prueba otra vez.');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _pick() async {
    final fs = await ImagePicker().pickMultiImage(imageQuality: 85, maxWidth: 2000, limit: 3 - shots.length);
    if (fs.isEmpty) return;
    setState(() => shots.addAll(fs.take(3 - shots.length).map((x) => File(x.path))));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reportar un fallo')),
    body: Loader<Map<String, dynamic>>(
      key: key,
      load: () => Api.i.get('/ayuda/fallos'),
      builder: (context, d, reload) {
        final areas = _l(d['areas']);
        final mine = _l(d['mine']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
          children: [
            PageHead(
              kicker: 'Fallos',
              icon: LucideIcons.bug,
              title: '¿Algo no funciona?',
              sub: 'Cuéntanos qué pasa y lo revisamos. ${d['linked'] == true ? 'Te avisamos por aquí y por mensaje privado en Discord cuando cambie.' : 'Verás aquí abajo cómo va.'}',
            ),
            const SectionTitle('¿Dónde está el fallo?'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in areas)
                  ChoiceChip(label: Text('${a['label']}'), selected: area == a['key'], selectedColor: C.pink.withValues(alpha: .2), onSelected: (_) => setState(() => area = '${a['key']}')),
              ],
            ),
            const SectionTitle('Qué pasa'),
            TextField(
              controller: title,
              maxLength: 110,
              decoration: InputDecoration(labelText: tr('Resúmelo en una frase'), hintText: tr('Por ejemplo: no se guarda el archivo server.properties')),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: what,
              maxLength: 3000,
              minLines: 4,
              maxLines: 8,
              decoration: InputDecoration(labelText: tr('Cuéntalo con detalle'), alignLabelWithHint: true),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: steps,
              maxLength: 2000,
              minLines: 2,
              maxLines: 5,
              decoration: InputDecoration(labelText: tr('Pasos para que pase (opcional)'), alignLabelWithHint: true),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: expected,
              maxLength: 1000,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(labelText: tr('Qué esperabas que pasara (opcional)'), alignLabelWithHint: true),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final f in shots)
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(f, width: 74, height: 74, fit: BoxFit.cover),
                      ),
                      Positioned(
                        right: 2,
                        top: 2,
                        child: InkWell(
                          onTap: () => setState(() => shots.remove(f)),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                            child: const Icon(LucideIcons.x, size: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                if (shots.length < 3)
                  OutlinedButton.icon(onPressed: _pick, icon: const Icon(LucideIcons.imagePlus, size: 18), label: Text(shots.isEmpty ? 'Añadir capturas (hasta 3)' : 'Añadir otra')),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: sending ? null : () => _send(),
              icon: sending ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(LucideIcons.send, size: 18),
              label: Text(sending ? 'Enviando…' : 'Enviar el fallo'),
            ),
            SectionTitle(
              'Tus avisos',
              trailing: mine.isEmpty ? null : Text('${mine.length}', style: const TextStyle(color: C.muted)),
            ),
            if (mine.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Todavía no has enviado ningún fallo.', style: TextStyle(color: C.muted)),
              ),
            for (final b in mine) _Fallo(b: b),
          ],
        );
      },
    ),
  );
}

class _Fallo extends StatelessWidget {
  const _Fallo({required this.b});
  final Map<String, dynamic> b;
  @override
  Widget build(BuildContext context) {
    final c = switch ('${b['status']}') {
      'fixed' => C.green,
      'review' => C.amber,
      'not_bug' => C.muted,
      _ => const Color(0xFF60A5FA),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Box(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('#${b['id']} · ${b['title']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 8),
                Kicker('${b['status_label']}', color: c),
              ],
            ),
            const SizedBox(height: 4),
            Text('${b['area']} · ${_fechaLarga(b['at'] as String?)}', style: const TextStyle(color: C.muted, fontSize: 12)),
            if ('${b['note'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: c.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.withValues(alpha: .25)),
                ),
                child: Text('Respuesta del equipo: ${b['note']}', style: const TextStyle(fontSize: 13, height: 1.4)),
              ),
            ],
            if (b['chat'] == true)
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ComentariosScreen(ruta: '/ayuda/fallos/${b['id']}', kicker: 'Fallo #${b['id']}', titulo: '${b['title']}', texto: '${b['what'] ?? ''}', nota: b['note'] as String?),
                  ),
                ),
                icon: const Icon(LucideIcons.messageCircle, size: 16),
                label: const Text('Comentarios'),
              ),
          ],
        ),
      ),
    );
  }
}

/* ================================================================= guías */

class GuiasScreen extends StatefulWidget {
  const GuiasScreen({super.key});
  @override
  State<GuiasScreen> createState() => _GuiasScreenState();
}

class _GuiasScreenState extends State<GuiasScreen> {
  String q = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Guías')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/ayuda/guias'),
      builder: (context, d, reload) {
        final all = _l(d['guides']);
        final s = q.trim().toLowerCase();
        final list = s.isEmpty ? all : all.where((g) => '${g['title']} ${g['summary'] ?? ''} ${g['category']}'.toLowerCase().contains(s)).toList();
        final groups = <String, List<Map<String, dynamic>>>{};
        for (final g in list) {
          groups.putIfAbsent('${g['category']}', () => []).add(g);
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            const PageHead(
              kicker: 'Guías',
              icon: LucideIcons.bookOpen,
              title: 'Aprende a usar Cinammon',
              sub: 'Paso a paso y sin prisas: desde arreglar los errores más comunes hasta montar tu propio panel.',
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(prefixIcon: Icon(LucideIcons.search, size: 18), hintText: tr('Buscar una guía')),
            ),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No hay guías con esas palabras.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: C.muted),
                ),
              ),
            for (final e in groups.entries) ...[
              SectionTitle(
                e.key,
                trailing: Text('${e.value.length}', style: const TextStyle(color: C.muted)),
              ),
              for (final g in e.value)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Box(
                    padding: const EdgeInsets.all(14),
                    onTap: () => _ir(context, GuiaScreen(slug: '${g['slug']}', title: '${g['title']}')),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconTile(
                          g['icon'] == 'life-buoy' ? LucideIcons.lifeBuoy : (g['icon'] == 'file-text' ? LucideIcons.fileText : LucideIcons.bookOpen),
                          color: g['icon'] == 'life-buoy' ? const Color(0xFFF87171) : C.cyan,
                          size: 38,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${g['title']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                              if (g['summary'] != null) ...[
                                const SizedBox(height: 3),
                                Text(
                                  '${g['summary']}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: C.muted, fontSize: 12.5, height: 1.35),
                                ),
                              ],
                              if (g['read_time'] != null) ...[
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(LucideIcons.clock, size: 12, color: C.muted),
                                    const SizedBox(width: 4),
                                    Text('${g['read_time']} de lectura', style: const TextStyle(color: C.muted, fontSize: 11.5)),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    ),
  );
}

class GuiaScreen extends StatelessWidget {
  const GuiaScreen({super.key, required this.slug, this.title});
  final String slug;
  final String? title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title ?? 'Guía', maxLines: 1, overflow: TextOverflow.ellipsis)),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/ayuda/guias/$slug'),
      builder: (context, d, reload) {
        final g = _m(d['guide']);
        final blocks = _l(d['blocks']);
        // Las de docs ya traen su título como primer bloque
        final ownTitle = blocks.isNotEmpty && blocks.first['t'] == 'h' && blocks.first['l'] == 1;
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Kicker('${g['category'] ?? 'Guía'}', icon: LucideIcons.bookOpen),
            ),
            const SizedBox(height: 12),
            if (!ownTitle) Text('${g['title']}'.toUpperCase(), style: orbitron(size: 20, weight: 800, spacing: .6)),
            if (g['read_time'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('${g['read_time']} de lectura', style: const TextStyle(color: C.muted, fontSize: 12.5)),
              ),
            const SizedBox(height: 6),
            Bloques(blocks),
          ],
        );
      },
    ),
  );
}

/* ============================================================= novedades */

class NovedadesScreen extends StatelessWidget {
  const NovedadesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Novedades')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/ayuda/novedades'),
      builder: (context, d, reload) {
        final list = _l(d['releases']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            const PageHead(kicker: 'Novedades', icon: LucideIcons.sparkles, title: 'Qué hay de nuevo', sub: 'Todo lo que cambia en las webs, el bot y la app, versión a versión.'),
            const SizedBox(height: 10),
            for (var i = 0; i < list.length; i++) _Version(r: list[i], open: i == 0),
          ],
        );
      },
    ),
  );
}

class _Version extends StatelessWidget {
  const _Version({required this.r, this.open = false});
  final Map<String, dynamic> r;
  final bool open;
  @override
  Widget build(BuildContext context) {
    final changes = (r['changes'] as List? ?? []).map((e) => '$e').toList();
    final app = r['app'] == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: open,
            tilePadding: const EdgeInsets.fromLTRB(14, 6, 10, 6),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Kicker('${r['version']}', icon: app ? LucideIcons.smartphone : LucideIcons.globe, color: app ? C.cyan : C.pink),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text('${r['date'] ?? ''}', style: const TextStyle(color: C.muted, fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('${r['title']}'.replaceFirst('App: ', ''), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, height: 1.3)),
              ],
            ),
            children: [
              if ('${r['description'] ?? ''}'.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text('${r['description']}', style: const TextStyle(color: C.muted, height: 1.45)),
                ),
              for (final c in changes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Icon(LucideIcons.check, size: 14, color: app ? C.cyan : C.pink),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(c, style: const TextStyle(fontSize: 13.5, height: 1.45))),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/* ================================================================ estado */

class EstadoScreen extends StatelessWidget {
  const EstadoScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Estado de los servicios')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/ayuda/estado'),
      builder: (context, d, reload) {
        final (color, _) = _estado('${d['status']}');
        final groups = _l(d['groups']);
        final upcoming = _l(d['upcoming']);
        final days = _l(d['days']).where((x) => _l(x['items']).isNotEmpty).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withValues(alpha: .45)),
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color.withValues(alpha: .16), C.card]),
              ),
              child: Row(
                children: [
                  _Punto(color: color, size: 16),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${d['label']}'.toUpperCase(), style: orbitron(size: 17, weight: 800, spacing: .6)),
                        if (d['uptime'] != null) ...[
                          const SizedBox(height: 5),
                          Text('${'${d['uptime']}'.replaceAll('%', '').replaceAll('.', ',')} % en línea en los últimos 90 días', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (upcoming.isNotEmpty) ...[const SectionTitle('Mantenimientos programados'), for (final m in upcoming) _Evento(m: m)],
            for (final g in groups) ...[
              SectionTitle('${g['name']}'),
              Card(
                child: Column(
                  children: [
                    for (final (i, it) in _l(g['items']).indexed) ...[if (i > 0) const Divider(height: 1), _Servicio(it: it)],
                  ],
                ),
              ),
            ],
            const SectionTitle('Lo que ha pasado'),
            if (days.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Nada que contar en los últimos días.', style: TextStyle(color: C.muted)),
              ),
            for (final day in days) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
                child: Text(
                  '${day['label']}',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: C.muted, fontSize: 12.5),
                ),
              ),
              for (final m in _l(day['items'])) _Evento(m: m),
            ],
          ],
        );
      },
    ),
  );
}

class _Servicio extends StatelessWidget {
  const _Servicio({required this.it});
  final Map<String, dynamic> it;
  @override
  Widget build(BuildContext context) {
    final (color, label) = _estado('${it['status']}');
    final hist = (it['history'] as List? ?? []);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Punto(color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${it['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    if ('${it['detail'] ?? ''}'.isNotEmpty)
                      Text(
                        '${it['detail']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: C.muted, fontSize: 11.5),
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    label,
                    style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12.5),
                  ),
                  if (it['uptime'] != null) Text('${'${it['uptime']}'.replaceAll('.', ',')} %', style: const TextStyle(color: C.muted, fontSize: 11)),
                ],
              ),
            ],
          ),
          if (hist.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 18,
              child: Row(
                children: [
                  for (final h in hist)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          color: h == null
                              ? C.line
                              : (h as num) >= 99.5
                              ? C.green.withValues(alpha: .8)
                              : (h >= 95 ? C.amber : const Color(0xFFF87171)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Evento extends StatelessWidget {
  const _Evento({required this.m});
  final Map<String, dynamic> m;
  @override
  Widget build(BuildContext context) {
    final mant = m['kind'] == 'maintenance';
    final fin = m['state'] == 'finished' || m['state'] == 'resolved';
    final color = fin ? C.green : (mant ? const Color(0xFF60A5FA) : const Color(0xFFF87171));
    final ups = _l(m['updates']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Box(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconTile(mant ? LucideIcons.wrench : LucideIcons.triangleAlert, color: color, size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('${m['title']}', style: const TextStyle(fontWeight: FontWeight.w700, height: 1.3)),
                ),
              ],
            ),
            if ('${m['description'] ?? ''}'.isNotEmpty) ...[const SizedBox(height: 8), Text('${m['description']}', style: const TextStyle(color: C.muted, fontSize: 13, height: 1.4))],
            if (ups.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final u in ups.take(2))
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${u['status'] ?? ''}  ',
                          style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                        TextSpan(text: '${u['text']}', style: const TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/* ================================================================= legal */

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  static IconData _icon(String n) => switch (n) {
    'shield' => LucideIcons.shield,
    'ban' => LucideIcons.ban,
    'rotate-ccw' => LucideIcons.rotateCcw,
    'cookie' => LucideIcons.cookie,
    'heart' => LucideIcons.heart,
    _ => LucideIcons.fileText,
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Legal')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/ayuda/legal'),
      builder: (context, d, reload) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: [
          const PageHead(kicker: 'Legal', icon: LucideIcons.scale, title: 'Las normas, claras', sub: 'Lo que aceptas al usar Cinammon y lo que hacemos con tus datos, explicado sin rodeos.'),
          const SizedBox(height: 10),
          for (final x in _l(d['docs']))
            _Opcion(
              icon: _icon('${x['icon']}'),
              title: '${x['title']}',
              sub: '${x['summary']}',
              onTap: () => _ir(context, LegalDocScreen(slug: '${x['slug']}', title: '${x['title']}')),
            ),
        ],
      ),
    ),
  );
}

class LegalDocScreen extends StatelessWidget {
  const LegalDocScreen({super.key, required this.slug, this.title});
  final String slug;
  final String? title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title ?? 'Legal', maxLines: 1, overflow: TextOverflow.ellipsis)),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/ayuda/legal/$slug'),
      builder: (context, d, reload) {
        final doc = _m(d['doc']);
        final res = _l(d['resumen']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Kicker('Legal', icon: LucideIcons.scale),
            ),
            const SizedBox(height: 12),
            Text('${doc['title']}'.toUpperCase(), style: orbitron(size: 20, weight: 800, spacing: .6)),
            const SizedBox(height: 6),
            Text('Actualizado el ${doc['updated']}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
            if (res.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                decoration: BoxDecoration(
                  color: C.pink.withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: C.pink.withValues(alpha: .3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EN POCAS PALABRAS',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: C.pink),
                    ),
                    Bloques(res),
                  ],
                ),
              ),
            ],
            Bloques(_l(d['blocks'])),
          ],
        );
      },
    ),
  );
}

/* ====================================== bloques de texto (guías y legal) */

/// Pinta los bloques que manda el panel ({t:h|p|li|code|tip|table}) con el diseño de la app.
class Bloques extends StatefulWidget {
  const Bloques(this.blocks, {super.key});
  final List<Map<String, dynamic>> blocks;
  @override
  State<Bloques> createState() => _BloquesState();
}

class _BloquesState extends State<Bloques> {
  final _taps = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final t in _taps) {
      t.dispose();
    }
    super.dispose();
  }

  TextSpan _runs(dynamic runs, TextStyle base) {
    final out = <InlineSpan>[];
    for (final r in _l(runs)) {
      var st = base;
      if (r['b'] != null) st = st.copyWith(fontWeight: FontWeight.w700, color: C.text);
      if (r['i'] != null) st = st.copyWith(fontStyle: FontStyle.italic);
      if (r['c'] != null)
        st = st.copyWith(
          fontFamily: 'monospace',
          fontFamilyFallback: const ['Menlo', 'Consolas'],
          fontSize: (base.fontSize ?? 14) - 1,
          color: const Color(0xFFFCD34D),
          backgroundColor: const Color(0x22FFFFFF),
        );
      TapGestureRecognizer? tap;
      if (r['u'] != null) {
        st = st.copyWith(color: C.pink, decoration: TextDecoration.underline, decorationColor: C.pink.withValues(alpha: .5));
        final url = '${r['u']}';
        tap = TapGestureRecognizer()..onTap = () => openUrl(context, url);
        _taps.add(tap);
      }
      out.add(TextSpan(text: '${r['x']}', style: st, recognizer: tap));
    }
    return TextSpan(children: out, style: base);
  }

  @override
  Widget build(BuildContext context) {
    for (final t in _taps) {
      t.dispose();
    }
    _taps.clear();
    const body = TextStyle(fontSize: 14.5, height: 1.55, color: Color(0xFFD6D3D1));
    final out = <Widget>[];
    for (final b in widget.blocks) {
      switch (b['t']) {
        case 'h':
          final l = (b['l'] as num?)?.toInt() ?? 2;
          out.add(
            Padding(
              padding: EdgeInsets.only(top: l <= 2 ? 22 : 14, bottom: 8),
              // h1 como los títulos de la web (Orbitron en mayúsculas); los demás en Inter, que se leen mejor
              child: l == 1
                  ? Text.rich(_runs(_l(b['r']).map((r) => {...r, 'x': '${r['x']}'.toUpperCase()}).toList(), orbitron(size: 19, weight: 800, spacing: .5, color: C.text)))
                  : Text.rich(_runs(b['r'], TextStyle(fontSize: l == 2 ? 17.5 : 15.5, fontWeight: FontWeight.w800, color: C.text, height: 1.35, letterSpacing: -.2))),
            ),
          );
        case 'p':
          out.add(Padding(padding: const EdgeInsets.only(bottom: 10), child: Text.rich(_runs(b['r'], body))));
        case 'li':
          final n = b['n'];
          final d = (b['d'] as num?)?.toInt() ?? 0;
          out.add(
            Padding(
              padding: EdgeInsets.only(left: 4.0 + d * 18, bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  n != null
                      ? Container(
                          width: 22,
                          height: 22,
                          margin: const EdgeInsets.only(top: 1, right: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: C.pink.withValues(alpha: .18), shape: BoxShape.circle),
                          child: Text('$n', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                        )
                      : Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(top: 9, left: 4, right: 12),
                          decoration: BoxDecoration(color: C.pink, shape: BoxShape.circle),
                        ),
                  Expanded(child: Text.rich(_runs(b['r'], body))),
                ],
              ),
            ),
          );
        case 'code':
          final x = '${b['x']}';
          out.add(
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF0C0A09),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: C.line),
              ),
              child: Stack(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(14, 12, 44, 12),
                    child: SelectableText(
                      x,
                      style: const TextStyle(fontFamily: 'monospace', fontFamilyFallback: ['Menlo', 'Consolas'], fontSize: 12.5, height: 1.5, color: Color(0xFFE7E5E4)),
                    ),
                  ),
                  Positioned(
                    right: 4,
                    top: 4,
                    child: IconButton(
                      tooltip: tr('Copiar'),
                      iconSize: 16,
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: x));
                        toast(context, 'Copiado');
                      },
                      icon: const Icon(LucideIcons.copy, color: C.muted),
                    ),
                  ),
                ],
              ),
            ),
          );
        case 'tip':
          final (c, icon, label) = switch ('${b['k']}') {
            'danger' => (const Color(0xFFF87171), LucideIcons.octagonAlert, 'Cuidado'),
            'warning' => (C.amber, LucideIcons.triangleAlert, 'Atención'),
            'tip' => (C.green, LucideIcons.lightbulb, 'Consejo'),
            _ => (const Color(0xFF60A5FA), LucideIcons.info, 'Información'),
          };
          final t = '${b['title'] ?? ''}';
          out.add(
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: c.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.withValues(alpha: .28)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: c, width: 3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(icon, size: 15, color: c),
                        const SizedBox(width: 6),
                        Text(
                          t.isEmpty || t.toUpperCase() == t && t.length < 12 ? label : t,
                          style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text.rich(_runs(b['r'], body.copyWith(fontSize: 13.5))),
                  ],
                ),
              ),
            ),
          );
        // Correos (1.5.0): el botón del correo y sus imágenes grandes
        case 'btn':
          final url = '${b['u']}';
          out.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Center(child: FilledButton(onPressed: () => openUrl(context, url), child: Text('${b['x']}'))),
            ),
          );
        case 'img':
          out.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network('${b['u']}', width: double.infinity, fit: BoxFit.fitWidth, errorBuilder: (_, _, _) => const SizedBox.shrink())),
            ),
          );
        case 'table':
          final rows = (b['rows'] as List? ?? []).map((r) => (r as List).map((e) => '$e').toList()).toList();
          if (rows.isEmpty) break;
          out.add(
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: C.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowHeight: 40,
                  dataRowMinHeight: 38,
                  dataRowMaxHeight: double.infinity,
                  headingRowColor: WidgetStatePropertyAll(C.pink.withValues(alpha: .08)),
                  columns: [
                    for (final h in rows.first)
                      DataColumn(
                        label: Text(h, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                      ),
                  ],
                  rows: [
                    for (final r in rows.skip(1))
                      DataRow(
                        cells: [
                          for (var i = 0; i < rows.first.length; i++)
                            DataCell(
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 240),
                                child: Text(i < r.length ? r[i] : '', style: const TextStyle(fontSize: 12.5)),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          );
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: out);
  }
}
