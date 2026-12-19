import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../codigo.dart';
import '../ui.dart';
import '../i18n.dart';

/// Guía de la API (api.cinammon.net) dentro de la app (2026-12-17): índice con buscador, una pantalla por sección o
/// endpoint (método con color, datos que envías, lo que devuelve, ejemplos en cURL / JavaScript / Python con botón
/// de copiar y la respuesta) y las claves de la API para verlas, crearlas y borrarlas sin abrir la web.
/// Datos: /api/app/v1/apidocs y /apidocs/claves (AppApiDocsController en el panel).

List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};

const _mono = TextStyle(fontFamily: 'monospace', fontFamilyFallback: ['Menlo', 'Consolas', 'Courier New'], fontSize: 12.5, height: 1.5);

Color _methodColor(String m) => switch (m.toUpperCase()) {
  'GET' => C.green,
  'POST' => C.cyan,
  'PUT' || 'PATCH' => C.amber,
  'DELETE' => const Color(0xFFF87171),
  _ => C.muted,
};

IconData _icon(String? n) => switch (n) {
  'book' => LucideIcons.bookOpen,
  'rocket' => LucideIcons.rocket,
  'keyRound' => LucideIcons.keyRound,
  'gauge' => LucideIcons.gauge,
  'triangleAlert' => LucideIcons.triangleAlert,
  'circleHelp' => LucideIcons.circleHelp,
  'folder' => LucideIcons.folder,
  'terminal' => LucideIcons.terminal,
  'archive' => LucideIcons.archive,
  _ => LucideIcons.fileText,
};

String? _lang(String l) => switch (l) {
  'curl' => 'sh',
  'js' => 'js',
  'py' => 'py',
  'html' => 'xml',
  'md' => 'md',
  'json' => 'json',
  _ => null,
};

void _copy(BuildContext context, String text, [String msg = 'Copiado']) {
  Clipboard.setData(ClipboardData(text: text));
  toast(context, msg);
}

/* ================================================================ índice */

/// Guía de la API. [section] abre directamente una sección (el ancla de la web: api.cinammon.net/#encender).
class ApiDocsScreen extends StatefulWidget {
  const ApiDocsScreen({super.key, this.section});
  final String? section;
  @override
  State<ApiDocsScreen> createState() => _ApiDocsScreenState();
}

class _ApiDocsScreenState extends State<ApiDocsScreen> {
  final _q = TextEditingController();
  String? _sel; // sección abierta en pantalla ancha
  bool _jumped = false;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  void _open(BuildContext context, Map<String, dynamic> s, Map<String, dynamic> d, bool wide) {
    if (wide) {
      setState(() => _sel = '${s['id']}');
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => ApiDocSectionScreen(section: s, base: '${d['base'] ?? ''}')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('API de Cinammon'),
      actions: [
        TextButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ApiClavesScreen())),
          icon: const Icon(LucideIcons.keyRound, size: 18),
          label: const Text('Mis claves'),
        ),
        const SizedBox(width: 6),
      ],
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/apidocs'),
      builder: (context, d, reload) {
        final all = _l(d['sections']);
        return LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 900;
          // Enlace con ancla: abre la sección pedida una vez
          if (!_jumped && widget.section != null) {
            _jumped = true;
            final s = all.where((e) => e['id'] == widget.section).firstOrNull;
            if (s != null) {
              if (wide) {
                _sel = '${s['id']}';
              } else {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _open(context, s, d, false);
                });
              }
            }
          }
          final index = _Index(
            data: d,
            query: _q,
            selected: wide ? (_sel ?? '${all.firstOrNull?['id']}') : null,
            onQuery: () => setState(() {}),
            onOpen: (s) => _open(context, s, d, wide),
          );
          if (!wide) return index;
          final cur = all.where((e) => e['id'] == (_sel ?? all.firstOrNull?['id'])).firstOrNull;
          return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(width: 340, child: index),
            const VerticalDivider(width: 1),
            Expanded(
              child: cur == null
                  ? const SizedBox()
                  : ListView(
                      key: ValueKey(cur['id']),
                      padding: const EdgeInsets.fromLTRB(28, 18, 28, 40),
                      children: [Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 860), child: ApiDocSection(section: cur, base: '${d['base'] ?? ''}')))],
                    ),
            ),
          ]);
        });
      },
    ),
  );
}

class _Index extends StatelessWidget {
  const _Index({required this.data, required this.query, required this.selected, required this.onQuery, required this.onOpen});
  final Map<String, dynamic> data;
  final TextEditingController query;
  final String? selected;
  final VoidCallback onQuery;
  final void Function(Map<String, dynamic>) onOpen;

  @override
  Widget build(BuildContext context) {
    final q = query.text.trim().toLowerCase();
    final words = q.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final list = _l(data['sections']).where((s) {
      if (words.isEmpty) return true;
      final hay = '${s['title']} ${s['short']} ${s['path'] ?? ''} ${s['k'] ?? ''} ${s['desc'] ?? ''}'.toLowerCase();
      return words.every(hay.contains);
    }).toList();
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final s in list) {
      groups.putIfAbsent('${s['group']}', () => []).add(s);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        if (selected == null) ...[
          const PageHead(
            kicker: 'Documentación',
            icon: LucideIcons.braces,
            title: 'API de Cinammon',
            sub: 'Controla tus servidores desde tu propio código: ver su estado, encenderlos, apagarlos o mandar comandos desde un bot, una web o un script.',
          ),
          const SizedBox(height: 10),
          Box(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ApiClavesScreen())),
            child: Row(children: [
              const IconTile(LucideIcons.keyRound),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Mis claves de la API', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  Text('Crea, mira y borra tus claves.', style: TextStyle(color: C.muted, fontSize: 12.5)),
                ]),
              ),
              const Icon(LucideIcons.chevronRight, color: C.muted),
            ]),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: query,
          onChanged: (_) => onQuery(),
          decoration: InputDecoration(
            hintText: tr('Buscar en la guía'),
            prefixIcon: const Icon(LucideIcons.search, size: 18),
            isDense: true,
            suffixIcon: query.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(LucideIcons.x, size: 18),
                    onPressed: () {
                      query.clear();
                      onQuery();
                    },
                  ),
          ),
        ),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Text('No hay nada que coincida con tu búsqueda.', textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
          ),
        for (final g in groups.entries) ...[
          SectionTitle(g.key),
          Card(
            child: Column(children: [
              for (final (i, s) in g.value.indexed) ...[
                if (i > 0) const Divider(height: 1),
                _IndexRow(s: s, selected: selected == s['id'], onTap: () => onOpen(s)),
              ],
            ]),
          ),
        ],
      ],
    );
  }
}

class _IndexRow extends StatelessWidget {
  const _IndexRow({required this.s, required this.selected, required this.onTap});
  final Map<String, dynamic> s;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final m = s['m'] as String?;
    return Material(
      color: selected ? C.tint : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            if (m != null)
              SizedBox(width: 62, child: Align(alignment: Alignment.centerLeft, child: MethodBadge(m, small: true)))
            else
              SizedBox(width: 62, child: Align(alignment: Alignment.centerLeft, child: Icon(_icon(s['icon'] as String?), size: 18, color: C.pink))),
            Expanded(child: Text('${s['short'] ?? s['title']}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
            const Icon(LucideIcons.chevronRight, size: 18, color: C.muted),
          ]),
        ),
      ),
    );
  }
}

/* ================================================================ sección */

class ApiDocSectionScreen extends StatelessWidget {
  const ApiDocSectionScreen({super.key, required this.section, required this.base});
  final Map<String, dynamic> section;
  final String base;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${section['short'] ?? section['title']}')),
    body: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 32), children: [ApiDocSection(section: section, base: base)]),
  );
}

/// Contenido de una sección o endpoint de la guía (sirve en pantalla propia y en el panel derecho del ordenador).
class ApiDocSection extends StatelessWidget {
  const ApiDocSection({super.key, required this.section, required this.base});
  final Map<String, dynamic> section;
  final String base;

  @override
  Widget build(BuildContext context) {
    final s = section;
    final m = s['m'] as String?;
    final need = _m(s['need']);
    final params = _l(s['params']);
    final fields = _l(s['fields']);
    final snips = _l(s['snippets']);
    final resp = s['resp'] is Map ? _m(s['resp']) : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Kicker('${s['group']}', icon: m == null ? _icon(s['icon'] as String?) : LucideIcons.braces),
      const SizedBox(height: 10),
      Text('${s['title']}', style: orbitron(size: 20, weight: 800)),
      if (m != null) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(10), border: Border.all(color: C.line)),
          child: Row(children: [
            MethodBadge(m),
            const SizedBox(width: 10),
            Expanded(child: SelectableText('${s['path']}', style: _mono.copyWith(fontSize: 13))),
            IconButton(
              tooltip: tr('Copiar'),
              visualDensity: VisualDensity.compact,
              icon: const Icon(LucideIcons.copy, size: 16, color: C.muted),
              onPressed: () => _copy(context, s['kind'] == 'open' ? 'https://${s['path']}' : '${Uri.tryParse(base)?.origin ?? ''}${s['path']}'),
            ),
          ]),
        ),
      ],
      if ((s['desc'] ?? '') != '') ...[
        const SizedBox(height: 12),
        Text('${s['desc']}', style: const TextStyle(color: C.text, fontSize: 14.5, height: 1.5)),
      ],
      if (need.isNotEmpty) ...[
        const SizedBox(height: 12),
        Row(children: [
          const Text('Necesita: ', style: TextStyle(color: C.muted, fontSize: 13)),
          _Pill('${need['label']}', switch (need['k']) { 'power' => C.amber, 'open' => C.green, _ => C.cyan }),
        ]),
      ],
      for (final b in _l(s['blocks'])) Padding(padding: const EdgeInsets.only(top: 14), child: _Block(b)),
      if (params.isNotEmpty) ...[
        const SectionTitle('Datos que envías'),
        _FieldTable(rows: [
          for (final p in params) (name: '${p['name']}', tag: '${p['where']}', required: p['required'] == true, desc: '${p['desc']}'),
        ]),
      ],
      if (fields.isNotEmpty) ...[
        const SectionTitle('Lo que te devuelve'),
        _FieldTable(rows: [
          for (final f in fields) (name: '${f['name']}', tag: '${f['type']}', required: false, desc: '${f['desc']}'),
        ]),
      ],
      if (snips.isNotEmpty) ...[
        SectionTitle(m == null ? '${s['snippets_title'] ?? 'Ejemplo'}' : 'Ejemplo'),
        CodeTabs(snippets: snips),
      ],
      if (resp != null) ...[
        SectionTitle('${resp['title'] ?? 'Respuesta'}', trailing: _Status((resp['status'] as num?)?.toInt() ?? 200)),
        ((resp['body'] ?? '') as String).isEmpty
            ? const Box(child: Text('Sin contenido', style: TextStyle(color: C.muted)))
            : CodeBlock(code: '${resp['body']}', lang: 'json'),
      ],
    ]);
  }
}

/// Método HTTP con su color (GET verde, POST azul, DELETE rojo).
class MethodBadge extends StatelessWidget {
  const MethodBadge(this.method, {super.key, this.small = false});
  final String method;
  final bool small;
  @override
  Widget build(BuildContext context) {
    final c = _methodColor(method);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: small ? 6 : 8, vertical: small ? 2 : 4),
      decoration: BoxDecoration(color: c.withValues(alpha: .13), borderRadius: BorderRadius.circular(6), border: Border.all(color: c.withValues(alpha: .4))),
      child: Text(method.toUpperCase(), style: _mono.copyWith(fontSize: small ? 10.5 : 12, fontWeight: FontWeight.w800, color: c, height: 1.2)),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.color);
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(999), border: Border.all(color: color.withValues(alpha: .38))),
    child: Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
  );
}

class _Status extends StatelessWidget {
  const _Status(this.code);
  final int code;
  @override
  Widget build(BuildContext context) {
    final c = code >= 500 ? const Color(0xFFF87171) : (code >= 400 ? C.amber : C.green);
    return _Pill('$code', c);
  }
}

/// Tabla de campos: nombre, dónde va o tipo, si es obligatorio y explicación.
class _FieldTable extends StatelessWidget {
  const _FieldTable({required this.rows});
  final List<({String name, String tag, bool required, String desc})> rows;
  @override
  Widget build(BuildContext context) => Card(
    child: Column(children: [
      for (final (i, r) in rows.indexed) ...[
        if (i > 0) const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
          child: LayoutBuilder(builder: (context, c) {
            final head = Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(r.name, style: _mono.copyWith(fontWeight: FontWeight.w700, color: CodeColors.key, fontSize: 13)),
              Text(r.tag, style: const TextStyle(color: C.muted, fontSize: 12)),
              if (r.required) _Pill('obligatorio', C.pink),
            ]);
            final desc = Text(r.desc, style: const TextStyle(fontSize: 13.5, height: 1.45));
            // En pantalla ancha: dos columnas como una tabla; en el móvil, una debajo de otra
            if (c.maxWidth >= 560) {
              return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 230, child: head),
                const SizedBox(width: 14),
                Expanded(child: desc),
              ]);
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [head, const SizedBox(height: 6), desc]);
          }),
        ),
      ],
    ]),
  );
}

/// Bloques de las secciones de texto (pasos, tablas, avisos, listas y código).
class _Block extends StatelessWidget {
  const _Block(this.b);
  final Map<String, dynamic> b;
  @override
  Widget build(BuildContext context) {
    switch (b['t']) {
      case 'p':
        return Text('${b['x']}', style: const TextStyle(color: C.muted, fontSize: 13.5, height: 1.5));
      case 'code':
        return CodeBlock(code: '${b['x']}', title: b['title'] as String?, lang: 'properties');
      case 'tip':
        final warn = b['k'] == 'warn';
        final c = warn ? C.amber : C.cyan;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: c.withValues(alpha: .08), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withValues(alpha: .35))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(warn ? LucideIcons.shieldAlert : LucideIcons.info, size: 18, color: c),
            const SizedBox(width: 10),
            Expanded(child: Text('${b['x']}', style: const TextStyle(fontSize: 13.5, height: 1.45))),
          ]),
        );
      case 'steps':
        return Column(children: [
          for (final (i, it) in _l(b['items']).indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: C.pink.withValues(alpha: .14), shape: BoxShape.circle, border: Border.all(color: C.pink.withValues(alpha: .4))),
                  child: Text('${i + 1}', style: TextStyle(color: C.pink, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: '${it['b']} ', style: const TextStyle(fontWeight: FontWeight.w800)),
                    TextSpan(text: '${it['x']}', style: const TextStyle(color: C.muted)),
                  ]), style: const TextStyle(fontSize: 14, height: 1.45)),
                ),
              ]),
            ),
        ]);
      case 'list':
        return Card(
          child: Column(children: [
            for (final (i, it) in _l(b['items']).indexed) ...[
              if (i > 0) const Divider(height: 1),
              ListTile(
                leading: IconTile(_icon(it['icon'] as String?), size: 36),
                title: Text('${it['b']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${it['x']}', style: const TextStyle(color: C.muted, fontSize: 13)),
              ),
            ],
          ]),
        );
      case 'table':
        final head = (b['head'] as List? ?? []).map((e) => '$e').toList();
        final rows = (b['rows'] as List? ?? []).map((r) => (r as List).map((e) => '$e').toList()).toList();
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (b['title'] != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('${b['title']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Table(
              columnWidths: head.length >= 3 ? const {0: FlexColumnWidth(.6), 1: FlexColumnWidth(1.2), 2: FlexColumnWidth(1.4)} : const {0: FlexColumnWidth(1), 1: FlexColumnWidth(1.4)},
              border: const TableBorder(horizontalInside: BorderSide(color: C.line)),
              defaultVerticalAlignment: TableCellVerticalAlignment.top,
              children: [
                TableRow(
                  decoration: const BoxDecoration(color: Color(0xFF1A1613)),
                  children: [for (final h in head) Padding(padding: const EdgeInsets.all(10), child: Text(h.toUpperCase(), style: const TextStyle(color: C.muted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: .8)))],
                ),
                for (final r in rows)
                  TableRow(children: [
                    for (final (i, cell) in r.indexed)
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: i == 0 && RegExp(r'^\d{3}$').hasMatch(cell)
                            ? Align(alignment: Alignment.centerLeft, child: _Status(int.parse(cell)))
                            : Text(cell, style: TextStyle(fontSize: 13, height: 1.4, fontWeight: i == 0 ? FontWeight.w700 : null)),
                      ),
                  ]),
              ],
            ),
          ),
        ]);
    }
    return const SizedBox();
  }
}

/* ================================================================ código */

/// Ejemplos en varios lenguajes con pestañas y botón de copiar.
class CodeTabs extends StatefulWidget {
  const CodeTabs({super.key, required this.snippets});
  final List<Map<String, dynamic>> snippets;
  @override
  State<CodeTabs> createState() => _CodeTabsState();
}

class _CodeTabsState extends State<CodeTabs> {
  int _i = 0;
  @override
  Widget build(BuildContext context) {
    final s = widget.snippets;
    final cur = s[_i.clamp(0, s.length - 1)];
    return CodeBlock(
      code: '${cur['code']}',
      lang: _lang('${cur['lang']}'),
      tabs: Wrap(spacing: 6, children: [
        for (final (i, t) in s.indexed)
          ChoiceChip(
            label: Text('${t['label']}'),
            selected: i == _i,
            showCheckmark: false,
            visualDensity: VisualDensity.compact,
            selectedColor: C.tintStrong,
            onSelected: (_) => setState(() => _i = i),
          ),
      ]),
    );
  }
}

/// Bloque de código con colores y botón de copiar. Las líneas largas se desplazan en horizontal.
class CodeBlock extends StatelessWidget {
  const CodeBlock({super.key, required this.code, this.lang, this.title, this.tabs});
  final String code;
  final String? lang;
  final String? title;
  final Widget? tabs;
  @override
  Widget build(BuildContext context) {
    final base = _mono.copyWith(color: CodeColors.plain);
    return Container(
      decoration: BoxDecoration(color: const Color(0xFF0F0D0C), borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
          child: Row(children: [
            Expanded(
              child: tabs ?? Padding(padding: const EdgeInsets.only(left: 4), child: Text(title ?? languageName(lang), style: const TextStyle(color: C.muted, fontSize: 12, fontWeight: FontWeight.w700))),
            ),
            TextButton.icon(
              onPressed: () => _copy(context, code),
              icon: const Icon(LucideIcons.copy, size: 15),
              label: const Text('Copiar'),
              style: TextButton.styleFrom(foregroundColor: C.muted, visualDensity: VisualDensity.compact),
            ),
          ]),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(14),
          child: SelectableText.rich(TextSpan(style: base, children: highlight(code, lang, base))),
        ),
      ]),
    );
  }
}

/* ================================================================ claves */

const _meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
String _fecha(String? iso) {
  final t = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  return t == null ? '' : '${t.day} ${_meses[t.month - 1]} ${t.year}';
}

/// Claves de la API (Ajustes → Claves de acceso de la web): lista, crear y borrar.
class ApiClavesScreen extends StatefulWidget {
  const ApiClavesScreen({super.key});
  @override
  State<ApiClavesScreen> createState() => _ApiClavesScreenState();
}

class _ApiClavesScreenState extends State<ApiClavesScreen> {
  int _v = 0;

  void _reload() => setState(() => _v++);

  Future<void> _crear() async {
    final token = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _NuevaClave(),
    );
    if (token == null || !mounted) return;
    _reload();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Tu clave nueva'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Cópiala ahora: no se vuelve a enseñar. Si la pierdes, bórrala y crea otra.', style: TextStyle(color: C.muted, height: 1.4)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFF0F0D0C), borderRadius: BorderRadius.circular(10), border: Border.all(color: C.line)),
            child: SelectableText(token, style: _mono),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar')),
          FilledButton.icon(
            onPressed: () => _copy(ctx, token, 'Clave copiada'),
            icon: const Icon(LucideIcons.copy, size: 16),
            label: const Text('Copiar'),
          ),
        ],
      ),
    );
  }

  Future<void> _borrar(Map<String, dynamic> t) async {
    final app = t['kind'] == 'app';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Borrar esta clave?'),
        content: Text(app ? 'La App Cinammon de ese equipo cerrará sesión.' : 'Lo que la use dejará de funcionar.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Borrar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final r = await Api.i.delete('/apidocs/claves/${t['id']}');
      if (mounted) toast(context, '${r['message'] ?? 'Clave borrada.'}');
      _reload();
    } catch (e) {
      if (mounted) toast(context, e is ApiError ? e.message : 'No se pudo borrar. Prueba otra vez.');
    }
  }

  Future<void> _nuevaSsh() async {
    final ok = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => const _NuevaSsh());
    if (ok == true) _reload();
  }

  Future<void> _borrarSsh(Map<String, dynamic> k) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Borrar «${k['name']}»?'),
        content: const Text('Ese equipo ya no podrá entrar por SFTP sin contraseña.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Borrar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final r = await Api.i.delete('/apidocs/ssh/${k['id']}');
      if (mounted) toast(context, '${r['message'] ?? 'Clave borrada.'}');
      _reload();
    } catch (e) {
      if (mounted) toast(context, e is ApiError ? e.message : 'No se pudo borrar. Prueba otra vez.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Claves de la API')),
    floatingActionButton: FloatingActionButton.extended(onPressed: _crear, icon: const Icon(LucideIcons.plus), label: const Text('Crear clave')),
    body: Loader<Map<String, dynamic>>(
      key: ValueKey(_v),
      load: () => Api.i.get('/apidocs/claves'),
      builder: (context, d, reload) {
        final tokens = _l(d['tokens']);
        final mine = tokens.where((t) => t['kind'] != 'app').toList();
        final apps = tokens.where((t) => t['kind'] == 'app').toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
          children: [
            const PageHead(
              kicker: 'Claves de acceso',
              icon: LucideIcons.keyRound,
              title: 'Claves de la API',
              sub: 'Para tu bot o tus programas. Se mandan en cada petición con la cabecera Authorization: Bearer TU_CLAVE.',
            ),
            const SizedBox(height: 10),
            CodeBlock(code: '${d['base'] ?? ''}', title: 'Dirección base'),
            const SizedBox(height: 6),
            Text('Puedes tener hasta ${d['max'] ?? 10} claves, contando las sesiones de la app.', style: const TextStyle(color: C.muted, fontSize: 12.5)),
            const SectionTitle('Tus claves'),
            if (mine.isEmpty)
              const Box(child: Text('Aún no tienes ninguna clave. Crea una con el botón de abajo.', style: TextStyle(color: C.muted)))
            else
              Card(child: Column(children: [for (final (i, t) in mine.indexed) ...[if (i > 0) const Divider(height: 1), _ClaveRow(t: t, onDelete: () => _borrar(t))]])),
            if (apps.isNotEmpty) ...[
              const SectionTitle('Sesiones de la app'),
              Card(child: Column(children: [for (final (i, t) in apps.indexed) ...[if (i > 0) const Divider(height: 1), _ClaveRow(t: t, onDelete: t['current'] == true ? null : () => _borrar(t))]])),
            ],
            // Claves SSH del SFTP (1.6.0): en la web están en la misma página, settings/keys
            SectionTitle('Claves SSH para el SFTP', trailing: TextButton.icon(onPressed: _nuevaSsh, icon: const Icon(LucideIcons.plus, size: 16), label: const Text('Añadir'))),
            Text(
              'Con una clave SSH entras por SFTP en todos tus servidores sin escribir la contraseña. Pega la clave pública (el archivo .pub), nunca la privada. Hasta ${d['ssh_max'] ?? 10}.',
              style: const TextStyle(color: C.muted, fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 10),
            if (_l(d['ssh']).isEmpty)
              const Box(child: Text('No tienes claves SSH. Si no sabes qué es, no te hace falta: el SFTP funciona con tu contraseña.', style: TextStyle(color: C.muted)))
            else
              Card(child: Column(children: [for (final (i, k) in _l(d['ssh']).indexed) ...[if (i > 0) const Divider(height: 1), _SshRow(k: k, onDelete: () => _borrarSsh(k))]])),
          ],
        );
      },
    ),
  );
}

class _ClaveRow extends StatelessWidget {
  const _ClaveRow({required this.t, this.onDelete});
  final Map<String, dynamic> t;
  final VoidCallback? onDelete;
  @override
  Widget build(BuildContext context) {
    final kind = '${t['kind']}';
    final color = switch (kind) { 'power' => C.amber, 'app' => C.purple, _ => C.cyan };
    final used = t['last_used_at'] as String?;
    final exp = t['expires_at'] as String?;
    final bits = [
      'Creada el ${_fecha(t['created_at'] as String?)}',
      used == null ? 'Sin usar' : 'Usada ${ago(used)}',
      exp == null ? 'No caduca' : 'Caduca el ${_fecha(exp)}',
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IconTile(kind == 'app' ? LucideIcons.smartphone : LucideIcons.key, color: color, size: 38),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${t['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
            const SizedBox(height: 5),
            Wrap(spacing: 6, runSpacing: 6, children: [
              _Pill('${t['label']}', color),
              if (t['current'] == true) _Pill('Este dispositivo', C.green),
            ]),
            const SizedBox(height: 6),
            Text(bits.join(' · '), style: const TextStyle(color: C.muted, fontSize: 12.5)),
          ]),
        ),
        if (onDelete != null) IconButton(tooltip: tr('Borrar'), onPressed: onDelete, icon: const Icon(LucideIcons.trash2, size: 18, color: Color(0xFFF87171))),
      ]),
    );
  }
}

class _SshRow extends StatelessWidget {
  const _SshRow({required this.k, required this.onDelete});
  final Map<String, dynamic> k;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final used = k['last_used_at'] as String?;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const IconTile(LucideIcons.terminal, color: C.green, size: 38),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${k['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
            const SizedBox(height: 4),
            SelectableText('${k['type']} · ${k['fingerprint']}', style: const TextStyle(color: C.muted, fontSize: 12, fontFamily: 'monospace')),
            const SizedBox(height: 4),
            Text('Añadida el ${_fecha(k['created_at'] as String?)} · ${used == null ? 'Sin usar' : 'Usada ${ago(used)}'}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
          ]),
        ),
        IconButton(tooltip: tr('Borrar'), onPressed: onDelete, icon: const Icon(LucideIcons.trash2, size: 18, color: Color(0xFFF87171))),
      ]),
    );
  }
}

class _NuevaSsh extends StatefulWidget {
  const _NuevaSsh();
  @override
  State<_NuevaSsh> createState() => _NuevaSshState();
}

class _NuevaSshState extends State<_NuevaSsh> {
  final _name = TextEditingController();
  final _key = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await Api.i.post('/apidocs/ssh', {'name': _name.text.trim(), 'public_key': _key.text.trim()});
      if (!mounted) return;
      toast(context, '${r['message'] ?? 'Clave añadida.'}');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiError ? e.message : 'No se pudo guardar. Prueba otra vez.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Añadir clave SSH', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        const SizedBox(height: 4),
        const Text('Si no tienes una, créala en tu ordenador con: ssh-keygen -t ed25519. Luego copia el contenido de ~/.ssh/id_ed25519.pub.', style: TextStyle(color: C.muted, fontSize: 13, height: 1.4)),
        const SizedBox(height: 14),
        TextField(controller: _name, maxLength: 60, decoration: InputDecoration(labelText: tr('Nombre'), hintText: tr('Ej.: Mi portátil'))),
        const SizedBox(height: 6),
        TextField(
          controller: _key,
          minLines: 3,
          maxLines: 6,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
          decoration: InputDecoration(labelText: tr('Clave pública'), hintText: tr('ssh-ed25519 AAAA… tu@equipo'), alignLabelWithHint: true),
        ),
        if (_error != null) ...[const SizedBox(height: 8), Text(_error!, style: const TextStyle(color: Color(0xFFF87171)))],
        const SizedBox(height: 14),
        FilledButton(onPressed: _busy ? null : _guardar, child: Text(_busy ? 'Guardando…' : 'Añadir clave')),
      ]),
    ),
  );
}

class _NuevaClave extends StatefulWidget {
  const _NuevaClave();
  @override
  State<_NuevaClave> createState() => _NuevaClaveState();
}

class _NuevaClaveState extends State<_NuevaClave> {
  final _name = TextEditingController();
  final _pass = TextEditingController();
  bool _power = false;
  String _expires = '90';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await Api.i.post('/apidocs/claves', {'name': _name.text.trim(), 'power': _power, 'expires': _expires, 'password': _pass.text});
      if (mounted) Navigator.pop(context, '${r['token']}');
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiError ? e.message : 'Sin conexión. Prueba otra vez.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Crear una clave', style: orbitron(size: 17, weight: 800)),
        const SizedBox(height: 14),
        TextField(controller: _name, maxLength: 60, decoration: InputDecoration(labelText: tr('Nombre'), hintText: tr('Ej. Mi bot de Discord'))),
        const SizedBox(height: 6),
        const Text('Qué puede hacer', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Solo leer'), icon: Icon(LucideIcons.eye, size: 16)),
            ButtonSegment(value: true, label: Text('Encender y apagar'), icon: Icon(LucideIcons.power, size: 16)),
          ],
          selected: {_power},
          onSelectionChanged: (v) => setState(() => _power = v.first),
        ),
        const SizedBox(height: 14),
        const Text('Cuánto dura', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (v, l) in const [('30', '30 días'), ('90', '90 días'), ('365', '1 año'), ('never', 'Sin caducidad')])
            ChoiceChip(label: Text(l), selected: _expires == v, showCheckmark: false, selectedColor: C.tintStrong, onSelected: (_) => setState(() => _expires = v)),
        ]),
        const SizedBox(height: 14),
        TextField(controller: _pass, obscureText: true, decoration: InputDecoration(labelText: tr('Contraseña de tu cuenta'), prefixIcon: Icon(LucideIcons.lock, size: 18))),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: const TextStyle(color: Color(0xFFF87171))),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _busy ? null : _send,
          icon: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(LucideIcons.keyRound, size: 18),
          label: const Text('Crear clave'),
        ),
      ]),
    ),
  );
}
