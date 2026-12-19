import 'package:flutter/gestures.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../lucide_nombres.dart';
import '../ui.dart';
import '../i18n.dart';

/// Dibuja en la app los componentes de Discord (v2) que manda el bot para /configurar (1.3.0, 2026-12-17), igual que
/// hace la web del dashboard: así cualquier opción nueva de /configurar sale sola aquí. Texto con formato de Discord,
/// separadores, secciones, botones, menús (opciones, canales, roles) y formularios.

List<Map<String, dynamic>> dl(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> dm(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};

Color discordColor(dynamic n, [Color fallback = C.muted]) {
  final v = n is num ? n.toInt() : int.tryParse('${n ?? ''}'.replaceAll('#', ''), radix: 16);
  if (v == null || v == 0) return fallback;
  return Color(0xFF000000 | v);
}

/// Texto con el formato de Discord: # títulos, -# texto pequeño, listas, **negrita**, *cursiva*, __subrayado__,
/// `código`, [enlaces](https://…), {e:icono}, `<#canal>`, `<@&rol>`, `<t:fecha>` y `</comando:id>`.
class DiscordText extends StatelessWidget {
  const DiscordText(this.text, {super.key, this.channels = const [], this.roles = const [], this.size = 14.5, this.skipTitle = true, this.users = const {}, this.roleMap = const {}});
  final String text;
  final List<Map<String, dynamic>> channels, roles;

  /// Tickets (2026-12-17): personas mencionadas {id: {name, c1}} y roles {id: {n, c1}}, como en la web de tickets.
  final Map<String, Map<String, dynamic>> users, roleMap;
  final double size;
  final bool skipTitle;

  @override
  Widget build(BuildContext context) {
    final out = <Widget>[];
    List<String>? code; // dentro de un bloque ```
    for (final raw in text.split('\n')) {
      var ln = raw;
      if (ln.trimLeft().startsWith('```')) {
        if (code == null) {
          code = [];
          final rest = ln.trimLeft().substring(3).trim();
          if (rest.endsWith('```') && rest.length > 3) {
            out.add(_codeBox(rest.substring(0, rest.length - 3)));
            code = null;
          }
        } else {
          out.add(_codeBox(code.join('\n')));
          code = null;
        }
        continue;
      }
      if (code != null) {
        code.add(ln);
        continue;
      }
      if (skipTitle && RegExp(r'^#\s+Configurar el bot\s*$').hasMatch(ln)) continue;
      if (ln.trim().isEmpty) {
        out.add(const SizedBox(height: 6));
        continue;
      }
      var style = TextStyle(fontSize: size, height: 1.45, color: C.text);
      var bullet = false;
      if (ln.startsWith('### ') || ln.startsWith('## ')) {
        ln = ln.substring(ln.indexOf(' ') + 1);
        style = TextStyle(fontSize: size + 1.5, fontWeight: FontWeight.w800, height: 1.4, color: C.text);
      } else if (ln.startsWith('# ')) {
        ln = ln.substring(2);
        style = TextStyle(fontSize: size + 4, fontWeight: FontWeight.w800, height: 1.3, color: C.text);
      } else if (ln.startsWith('-# ')) {
        ln = ln.substring(3);
        style = TextStyle(fontSize: size - 2.5, height: 1.4, color: C.muted);
      } else if (RegExp(r'^\s*[-•] ').hasMatch(ln)) {
        ln = ln.replaceFirst(RegExp(r'^\s*[-•] '), '');
        bullet = true;
      } else if (ln.startsWith('> ')) {
        ln = ln.substring(2);
        style = style.copyWith(color: C.muted);
      }
      final rich = Text.rich(TextSpan(children: spans(context, ln, style)));
      out.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: bullet
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: size * .55, right: 8, left: 2),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(color: C.pink, shape: BoxShape.circle),
                      ),
                    ),
                    Expanded(child: rich),
                  ],
                )
              : rich,
        ),
      );
    }
    if (code != null && code.isNotEmpty) out.add(_codeBox(code.join('\n')));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: out);
  }

  Widget _codeBox(String t) => Container(
    width: double.infinity,
    margin: const EdgeInsets.symmetric(vertical: 4),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .35), borderRadius: BorderRadius.circular(8), border: Border.all(color: C.line)),
    child: SelectableText(t, style: TextStyle(fontFamily: 'monospace', fontSize: size - 1.5, height: 1.45, color: C.text)),
  );

  /// Color #rrggbb de los datos del panel.
  static Color? hex(dynamic v) {
    final s = '${v ?? ''}'.replaceAll('#', '');
    final n = int.tryParse(s, radix: 16);
    return s.length == 6 && n != null ? Color(0xFF000000 | n) : null;
  }

  String _name(List<Map<String, dynamic>> list, String id, String none) => '${list.firstWhere((x) => '${x['id']}' == id, orElse: () => {'name': none})['name']}';

  static final _re = RegExp(
    r'\*\*(.+?)\*\*|__(.+?)__|\*(.+?)\*|`([^`]+)`|\[([^\]]+)\]\((https?:[^)\s]+)\)|\{e:([a-z0-9-]+)\}|<#(\d+)>|<@&(\d+)>|<@!?(\d+)>|<t:(\d+)(?::[a-zA-Z])?>|</([\w áéíóúñ-]+):\d+>|<(a?):\w+:(\d+)>',
  );

  List<InlineSpan> spans(BuildContext context, String s, TextStyle base) {
    final out = <InlineSpan>[];
    var i = 0;
    for (final m in _re.allMatches(s)) {
      if (m.start > i) out.add(TextSpan(text: s.substring(i, m.start), style: base));
      i = m.end;
      if (m[1] != null) {
        out.addAll(spans(context, m[1]!, base.copyWith(fontWeight: FontWeight.w800)));
      } else if (m[2] != null) {
        out.addAll(spans(context, m[2]!, base.copyWith(decoration: TextDecoration.underline)));
      } else if (m[3] != null) {
        out.addAll(spans(context, m[3]!, base.copyWith(fontStyle: FontStyle.italic)));
      } else if (m[4] != null) {
        out.add(_chip(m[4]!, base, mono: true));
      } else if (m[5] != null) {
        final url = m[6]!;
        out.add(
          TextSpan(
            text: m[5],
            style: base.copyWith(color: C.pink, fontWeight: FontWeight.w700),
            recognizer: TapGestureRecognizer()..onTap = () => openUrl(context, url),
          ),
        );
      } else if (m[7] != null) {
        final ic = lucideNombres[m[7]];
        if (ic != null) {
          out.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.only(right: 3),
                child: Icon(ic, size: base.fontSize! + 1.5, color: C.pink),
              ),
            ),
          );
        }
      } else if (m[8] != null) {
        out.add(_chip('#${_name(channels, m[8]!, 'canal')}', base));
      } else if (m[9] != null) {
        final rm = roleMap[m[9]];
        if (rm != null) {
          out.add(_chip('@${rm['n'] ?? 'rol'}', base, color: hex(rm['c1'])));
        } else {
          final r = roles.firstWhere((x) => '${x['id']}' == m[9], orElse: () => {});
          out.add(_chip('@${r['name'] ?? 'rol'}', base, color: r.isEmpty ? null : discordColor(r['color'], C.pink)));
        }
      } else if (m[10] != null) {
        final u = users[m[10]];
        out.add(_chip('@${u?['name'] ?? 'usuario'}', base, color: hex(u?['c1'])));
      } else if (m[11] != null) {
        final t = DateTime.fromMillisecondsSinceEpoch(int.parse(m[11]!) * 1000).toLocal();
        const meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sept', 'oct', 'nov', 'dic'];
        out.add(
          TextSpan(
            text: '${t.day} ${meses[t.month - 1]}, ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
            style: base.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      } else if (m[12] != null) {
        out.add(_chip('/${m[12]}', base, mono: true));
      } else if (m[14] != null) {
        // Emoji propio del servidor: la imagen de Discord, del tamaño del texto
        out.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Image.network(
                'https://cdn.discordapp.com/emojis/${m[14]}.${m[13] == 'a' ? 'gif' : 'png'}?size=48',
                width: base.fontSize! * 1.35,
                height: base.fontSize! * 1.35,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        );
      }
    }
    if (i < s.length) out.add(TextSpan(text: s.substring(i), style: base));
    return out;
  }

  InlineSpan _chip(String t, TextStyle base, {bool mono = false, Color? color}) => WidgetSpan(
    alignment: PlaceholderAlignment.middle,
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 1),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: (color ?? C.pink).withValues(alpha: mono ? .10 : .16),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        t,
        style: base.copyWith(fontSize: base.fontSize! - 1, fontFamily: mono ? 'monospace' : null, color: mono ? C.text : (color ?? C.pink), fontWeight: FontWeight.w700),
      ),
    ),
  );
}

/// Lo que pasa al tocar algo: un componente de Discord y, si es un menú, lo elegido.
typedef DiscordAction = Future<void> Function(Map<String, dynamic> comp, List<String>? values);

/// Una vista entera de componentes (la respuesta «view» del bot).
class DiscordView extends StatelessWidget {
  const DiscordView({super.key, required this.view, required this.onAction, this.channels = const [], this.roles = const [], this.busy = false});
  final Map<String, dynamic> view;
  final List<Map<String, dynamic>> channels, roles;
  final DiscordAction onAction;
  final bool busy;

  @override
  Widget build(BuildContext context) => AbsorbPointer(
    absorbing: busy,
    child: AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: busy ? .55 : 1,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final c in dl(view['components'])) _comp(context, c, top: true)]),
    ),
  );

  Widget _comp(BuildContext context, Map<String, dynamic> c, {bool top = false}) {
    switch (c['type']) {
      case 17: // contenedor = tarjeta
        final accent = c['accent_color'] != null ? discordColor(c['accent_color'], C.pink) : null;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            decoration: BoxDecoration(
              color: C.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: C.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (accent != null) Container(width: 3, color: accent),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final x in dl(c['components'])) _comp(context, x)]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      case 10:
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: DiscordText('${c['content'] ?? ''}', channels: channels, roles: roles),
        );
      case 14:
        return c['divider'] == false
            ? const SizedBox(height: 6)
            : const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1, color: C.line),
              );
      case 9: // sección con algo al lado
        final acc = dm(c['accessory']);
        final media = '${dm(acc['media'])['url'] ?? ''}';
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final x in dl(c['components'])) _comp(context, x)]),
              ),
              if (acc['type'] == 2) ...[const SizedBox(width: 10), _button(context, acc)],
              if (acc['type'] == 11 && media.startsWith('https:')) ...[
                const SizedBox(width: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(media, width: 64, height: 64, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox()),
                ),
              ],
            ],
          ),
        );
      case 12:
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final it in dl(c['items']))
                if ('${dm(it['media'])['url'] ?? ''}'.startsWith('https:'))
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network('${dm(it['media'])['url']}', fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox()),
                  ),
            ],
          ),
        );
      case 1:
        final inner = dl(c['components']);
        if (inner.any((x) => x['custom_id'] == 'ext:cfg:page')) return const SizedBox(); // menú de páginas: lo lleva la app
        if (inner.every((x) => x['type'] == 2)) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(spacing: 8, runSpacing: 8, children: [for (final b in inner) _button(context, b)]),
          );
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final s in inner) _select(context, s)]);
    }
    return const SizedBox();
  }

  Widget _button(BuildContext context, Map<String, dynamic> b) {
    final label = '${b['label'] ?? (b['style'] == 5 ? 'Abrir' : 'Pulsar')}';
    final disabled = b['disabled'] == true;
    if (b['style'] == 5) {
      final url = '${b['url'] ?? ''}';
      return OutlinedButton.icon(onPressed: url.isEmpty ? null : () => openUrl(context, url), icon: const Icon(LucideIcons.externalLink, size: 15), label: Text(label));
    }
    if (b['custom_id'] == null) return const SizedBox();
    final (bg, fg) = switch (b['style']) {
      1 => (C.pink, Colors.white),
      3 => (const Color(0xFF16A34A), Colors.white),
      4 => (const Color(0xFFDC2626), Colors.white),
      _ => (const Color(0xFF26211E), C.text),
    };
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        minimumSize: const Size(0, 38),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: disabled ? null : () => onAction(b, null),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
    );
  }

  /// Opciones de un menú: las suyas (tipo 3), o canales y roles del servidor.
  List<DOpt> _options(Map<String, dynamic> s) {
    final t = s['type'];
    if (t == 3) return [for (final o in dl(s['options'])) DOpt('${o['value']}', '${o['label']}', desc: o['description'] as String?, on: o['default'] == true)];
    final defs = dl(s['default_values']).map((x) => '${x['id']}').toSet();
    final out = <DOpt>[];
    if (t == 8 || t == 7) {
      final types = (s['channel_types'] as List?)?.map((e) => (e as num).toInt()).toList() ?? [0, 5];
      for (final ch in channels) {
        final ct = (ch['type'] as num?)?.toInt() ?? 0;
        if (!types.contains(ct)) continue;
        final voice = ct == 2 || ct == 13;
        out.add(
          DOpt(
            '${ch['id']}',
            '${voice ? '' : '#'}${ch['name']}',
            desc: (ch['category'] as String?)?.isNotEmpty == true ? ch['category'] as String : null,
            on: defs.contains('${ch['id']}'),
            icon: voice ? LucideIcons.volume2 : LucideIcons.hash,
          ),
        );
      }
    }
    if (t == 6 || t == 7) {
      for (final r in roles) {
        out.add(DOpt('${r['id']}', '@${r['name']}', on: defs.contains('${r['id']}'), color: discordColor(r['color'])));
      }
    }
    return out;
  }

  Widget _select(BuildContext context, Map<String, dynamic> s) {
    if (s['custom_id'] == null) return const SizedBox();
    final label = '${s['placeholder'] ?? 'Elige'}';
    if (s['type'] == 5) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text('$label: se elige desde Discord, con /configurar (hay que buscar a la persona).', style: const TextStyle(color: C.muted, fontSize: 13)),
      );
    }
    final opts = _options(s);
    final chosen = opts.where((o) => o.on).toList();
    final multi = ((s['max_values'] as num?) ?? 1) > 1;
    final disabled = s['disabled'] == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: disabled
            ? null
            : () async {
                final r = await pickOptions(context, title: label, options: opts, multi: multi, max: (s['max_values'] as num?)?.toInt() ?? 1, canNone: s['type'] != 3 || s['min_values'] == 0);
                if (r != null) await onAction(s, r);
              },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1613),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: C.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(color: C.muted, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      chosen.isEmpty ? (s['type'] == 3 ? 'Elige…' : 'Ninguno') : chosen.map((o) => o.label).join(', '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700, color: chosen.isEmpty ? C.muted : C.text),
                    ),
                  ],
                ),
              ),
              Icon(multi ? LucideIcons.listChecks : LucideIcons.chevronsUpDown, size: 18, color: C.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Una opción de pickOptions.
class DOpt {
  DOpt(this.value, this.label, {this.desc, this.on = false, this.color, this.icon});
  final String value, label;
  final String? desc;
  final bool on;
  final Color? color;
  final IconData? icon;
}

/// Hoja para elegir una o varias opciones, con buscador si son muchas. null = cancelado.
Future<List<String>?> pickOptions(BuildContext context, {required String title, required List<DOpt> options, bool multi = false, int max = 1, bool canNone = true}) {
  final sel = {for (final o in options.where((o) => o.on)) o.value};
  var q = '';
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) {
        final list = q.isEmpty ? options : options.where((o) => '${o.label} ${o.desc ?? ''}'.toLowerCase().contains(q.toLowerCase())).toList();
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * .75,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 8, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      ),
                      if (multi) Text('${sel.length}/$max', style: const TextStyle(color: C.muted)),
                      IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(LucideIcons.x)),
                    ],
                  ),
                ),
                if (options.length > 8)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                    child: TextField(
                      decoration: InputDecoration(hintText: tr('Buscar'), prefixIcon: Icon(LucideIcons.search, size: 18), isDense: true),
                      onChanged: (v) => set(() => q = v),
                    ),
                  ),
                Expanded(
                  child: ListView(
                    children: [
                      if (!multi && canNone && q.isEmpty) ListTile(leading: const Icon(LucideIcons.circleSlash, size: 18), title: const Text('Ninguno'), onTap: () => Navigator.pop(ctx, <String>[])),
                      for (final o in list)
                        ListTile(
                          dense: true,
                          leading: o.color != null
                              ? Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(color: o.color, shape: BoxShape.circle),
                                )
                              : Icon(o.icon ?? LucideIcons.circleDot, size: 17, color: sel.contains(o.value) ? C.pink : C.muted),
                          title: Text(o.label, style: TextStyle(fontWeight: sel.contains(o.value) ? FontWeight.w800 : FontWeight.w500)),
                          subtitle: o.desc == null
                              ? null
                              : Text(
                                  o.desc!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: C.muted, fontSize: 12),
                                ),
                          trailing: multi
                              ? Checkbox(value: sel.contains(o.value), onChanged: (_) => set(() => _toggle(ctx, sel, o.value, max)))
                              : (sel.contains(o.value) ? Icon(LucideIcons.check, color: C.pink) : null),
                          onTap: () => multi ? set(() => _toggle(ctx, sel, o.value, max)) : Navigator.pop(ctx, [o.value]),
                        ),
                    ],
                  ),
                ),
                if (multi)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(onPressed: () => Navigator.pop(ctx, sel.toList()), icon: const Icon(LucideIcons.check, size: 18), label: const Text('Aplicar')),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

void _toggle(BuildContext ctx, Set<String> sel, String v, int max) {
  if (sel.contains(v)) {
    sel.remove(v);
  } else if (sel.length >= max) {
    toast(ctx, 'Como mucho $max.');
  } else {
    sel.add(v);
  }
}

/// Formulario de Discord (modal): devuelve {custom_id del campo: texto} o null si se cancela.
Future<Map<String, String>?> discordModal(BuildContext context, Map<String, dynamic> m) {
  final inputs = <(Map<String, dynamic>, String, TextEditingController)>[];
  for (final row in dl(m['components'])) {
    final list = row['components'] != null ? dl(row['components']) : (row['component'] != null ? [dm(row['component'])] : <Map<String, dynamic>>[]);
    for (final x in list) {
      if (x['type'] == 4) inputs.add((x, '${row['label'] ?? x['label'] ?? ''}', TextEditingController(text: '${x['value'] ?? ''}')));
    }
  }
  final form = GlobalKey<FormState>();
  return showDialog<Map<String, String>>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.card,
      title: Text('${m['title'] ?? 'Escribe'}'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (x, label, ctl) in inputs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      controller: ctl,
                      maxLength: (x['max_length'] as num?)?.toInt() ?? 4000,
                      minLines: x['style'] == 2 ? 3 : 1,
                      maxLines: x['style'] == 2 ? 8 : 1,
                      decoration: InputDecoration(labelText: label, hintText: x['placeholder'] as String?, alignLabelWithHint: true),
                      validator: (v) => x['required'] == true && (v ?? '').trim().isEmpty ? 'Hay que rellenarlo' : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () {
            if (!form.currentState!.validate()) return;
            Navigator.pop(ctx, {for (final (x, _, ctl) in inputs) '${x['custom_id']}': ctl.text});
          },
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
}

/// Quita el formato de Discord de un aviso corto (para la barrita de abajo).
String plainNote(String n) => n.replaceAll(RegExp(r'\{e:[a-z0-9-]+\}'), '').replaceAll(RegExp(r'[*_`#>]'), '').replaceAll(RegExp(r'<[@#&!]*\d+>'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
