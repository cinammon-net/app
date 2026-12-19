import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart' hide Text;
import 'package:material_ui/material_ui.dart' as m show Text;
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'textos.dart';

/// La app en cualquier idioma (1.8.5, «que se permita elegir el país y los idiomas»). El original es el español y las
/// traducciones son las mismas que usan las webs (/api/i18n). Solo se mandan los textos fijos de la app (lib/textos.dart,
/// con ⟦0⟧ en los huecos) y las etiquetas fijas del panel: nunca mensajes, nombres ni datos de nadie.
class I18n {
  I18n._();
  static final I18n i = I18n._();

  String lang = 'es';
  final Set<String> _fijos = {...textos.where((t) => !t.contains('⟦'))};
  late final List<_Patron> _patrones = [for (final t in textos) if (t.contains('⟦')) _Patron(t)];
  Map<String, String> _t = {};
  final Map<String, (String, List<String>)?> _memo = {};
  final Set<String> _pend = {}, _pedidos = {};
  Timer? _timer;
  bool _busy = false;

  Future<void> loadCached() async {
    try {
      final p = await SharedPreferences.getInstance();
      _fijos.addAll(p.getStringList('i18n-fijos') ?? const []);
      await _pon(p.getString('idioma') ?? 'es');
    } catch (_) {}
  }

  Future<void> _pon(String l) async {
    final p = await SharedPreferences.getInstance();
    lang = l;
    _pend.clear();
    _pedidos.clear();
    _t = {};
    final raw = p.getString('i18n:$l');
    if (raw != null) _t = (jsonDecode(raw) as Map).cast<String, String>();
  }

  /// Etiquetas fijas del panel (nombres de las secciones, estados…) que no están escritas en la app.
  Future<void> fijos(List<String> l) async {
    if (l.isEmpty) return;
    _fijos.addAll(l);
    _memo.clear();
    await (await SharedPreferences.getInstance()).setStringList('i18n-fijos', l);
  }

  Future<void> cambia(String l) async {
    if (l == lang) return;
    await (await SharedPreferences.getInstance()).setString('idioma', l);
    await _pon(l);
    repinta();
  }

  String tr(String s) {
    if (lang == 'es' || s.length < 2) return s;
    final limpio = s.trim();
    if (!_memo.containsKey(limpio)) {
      if (_memo.length > 4000) _memo.clear();
      _memo[limpio] = _busca(limpio);
    }
    final hit = _memo[limpio];
    if (hit == null) return s;
    final t = _t[hit.$1];
    if (t == null) {
      if (_pedidos.add(hit.$1)) {
        _pend.add(hit.$1);
        _timer ??= Timer(const Duration(milliseconds: 120), _pide);
      }
      return s;
    }
    var r = t;
    for (var n = 0; n < hit.$2.length; n++) {
      r = r.replaceAll('⟦$n⟧', tr(hit.$2[n]));
    }
    return s.replaceFirst(limpio, r.replaceAll(r'$', '＄')).replaceAll('＄', r'$');
  }

  (String, List<String>)? _busca(String s) {
    if (_fijos.contains(s)) return (s, const []);
    if (s.length > 1500) return null;
    for (final p in _patrones) {
      final g = p.mira(s);
      if (g != null) return (p.src, g);
    }
    return null;
  }

  Future<void> _pide() async {
    _timer = null;
    if (_busy || _pend.isEmpty) return;
    _busy = true;
    final l = lang;
    final tanda = _pend.take(40).toList();
    _pend.removeAll(tanda);
    var nuevo = false;
    try {
      final r = await Api.client
          .post(Uri.parse('https://cinammon.net/api/i18n'), headers: {'Content-Type': 'application/json', 'Accept': 'application/json'}, body: jsonEncode({'lang': l, 'texts': tanda}))
          .timeout(const Duration(seconds: 40));
      final t = r.statusCode == 200 ? (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['t'] : null;
      if (l == lang && t is Map && t.isNotEmpty) {
        // Una traducción que haya perdido un hueco dejaría un dato fuera: esa se queda en español
        t.forEach((k, v) {
          if (RegExp('⟦\\d+⟧').allMatches('$k').every((h) => '$v'.contains(h[0]!))) _t['$k'] = '$v';
        });
        nuevo = true;
        await (await SharedPreferences.getInstance()).setString('i18n:$l', jsonEncode(_t));
      }
    } catch (_) {}
    _busy = false;
    if (nuevo && l == lang) repinta();
    if (_pend.isNotEmpty) _timer ??= Timer(const Duration(milliseconds: 60), _pide);
  }

  /// Vuelve a pintar toda la app sin cerrar pantallas ni perder lo escrito.
  static void repinta() {
    void v(Element e) {
      e.markNeedsBuild();
      e.visitChildren(v);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(v);
  }
}

class _Patron {
  _Patron(this.src) {
    final trozos = src.split(_hueco);
    largo = trozos.reduce((a, b) => b.length > a.length ? b : a);
    // Con poco texto fijo («⟦0⟧ de ⟦1⟧») podría parecerse a una frase de una persona: ahí los huecos solo valen con números
    final fuerte = RegExp(r'\p{L}{3,}', unicode: true).allMatches(trozos.join(' ')).length >= 2;
    var k = 0;
    final b = StringBuffer('^');
    for (final t in trozos) {
      if (k > 0) b.write(fuerte ? '(.*?)' : r'([\d.,:%€$+\-/ ]*?)');
      b.write(RegExp.escape(t));
      k++;
    }
    b.write(r'$');
    orden = [for (final h in _hueco.allMatches(src)) int.parse(h[1]!)];
    re = RegExp('$b', dotAll: true);
  }
  static final _hueco = RegExp(r'⟦(\d+)⟧');
  final String src;
  late final String largo;
  late final RegExp re;
  late final List<int> orden;

  List<String>? mira(String s) {
    if (!s.contains(largo)) return null;
    final h = re.firstMatch(s);
    if (h == null) return null;
    final g = List.filled(orden.length, '');
    for (var n = 0; n < orden.length; n++) {
      g[orden[n]] = h[n + 1] ?? '';
    }
    return g;
  }
}

String tr(String s) => I18n.i.tr(s);

/// El mismo Text de siempre, en el idioma elegido. Los archivos de la app importan este en vez del de Flutter.
class Text extends StatelessWidget {
  const Text(String this.data, {super.key, this.style, this.textAlign, this.maxLines, this.overflow, this.softWrap, this.textDirection, this.textScaler, this.strutStyle, this.semanticsLabel}) : textSpan = null;
  const Text.rich(InlineSpan this.textSpan, {super.key, this.style, this.textAlign, this.maxLines, this.overflow, this.softWrap, this.textDirection, this.textScaler, this.strutStyle, this.semanticsLabel}) : data = null;

  final String? data, semanticsLabel;
  final InlineSpan? textSpan;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final TextDirection? textDirection;
  final TextScaler? textScaler;
  final StrutStyle? strutStyle;

  static InlineSpan _span(InlineSpan s) => s is! TextSpan || I18n.i.lang == 'es'
      ? s
      : TextSpan(
          text: s.text == null ? null : tr(s.text!),
          children: s.children?.map(_span).toList(),
          style: s.style,
          recognizer: s.recognizer,
          mouseCursor: s.mouseCursor,
          onEnter: s.onEnter,
          onExit: s.onExit,
          semanticsLabel: s.semanticsLabel,
          locale: s.locale,
          spellOut: s.spellOut,
        );

  @override
  Widget build(BuildContext context) => data != null
      ? m.Text(tr(data!), style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow, softWrap: softWrap, textDirection: textDirection, textScaler: textScaler, strutStyle: strutStyle, semanticsLabel: semanticsLabel)
      : m.Text.rich(_span(textSpan!), style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow, softWrap: softWrap, textDirection: textDirection, textScaler: textScaler, strutStyle: strutStyle, semanticsLabel: semanticsLabel);
}
