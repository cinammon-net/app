import 'package:material_ui/material_ui.dart';

/// Editor de archivos con colores según el lenguaje (2026-12-17, «los archivos de la app deberían tener el formato
/// del idioma»). Sin paquetes: un resaltador pequeño por expresiones regulares para los archivos que se tocan en un
/// servidor de juegos o de bots (yml, json, properties, js/ts, py, java, sh, xml/html, css, php, lua, sql, md, toml, ini, log).

/// Colores como los del editor de la web (tema oscuro).
class CodeColors {
  static const plain = Color(0xFFE7E5E4);
  static const comment = Color(0xFF78716C);
  static const string = Color(0xFFA3E635);
  static const number = Color(0xFFFBBF24);
  static const keyword = Color(0xFFF472B6);
  static const key = Color(0xFF7DD3FC);
  static const tag = Color(0xFFF87171);
  static const punct = Color(0xFFA8A29E);
  static const constant = Color(0xFFC084FC);
}

/// Lenguaje por la extensión (o por el nombre, para Dockerfile, .env…). Null = texto sin colores.
String? languageOf(String file) {
  final name = file.split('/').last.toLowerCase();
  if (name == 'dockerfile') return 'sh';
  if (name.startsWith('.env') || name == 'server.properties') return 'properties';
  final ext = name.contains('.') ? name.split('.').last : '';
  return switch (ext) {
    'yml' || 'yaml' => 'yaml',
    'json' || 'mcmeta' || 'json5' => 'json',
    'properties' || 'env' || 'cfg' || 'conf' || 'ini' || 'lang' => 'properties',
    'toml' => 'toml',
    'js' || 'mjs' || 'cjs' || 'ts' || 'tsx' || 'jsx' => 'js',
    'py' => 'py',
    'java' || 'kt' || 'kts' || 'gradle' || 'cs' || 'c' || 'cpp' || 'h' || 'go' || 'rs' || 'dart' || 'skript' || 'sk' => 'java',
    'sh' || 'bash' || 'bat' || 'cmd' || 'ps1' => 'sh',
    'xml' || 'html' || 'htm' || 'svg' || 'vue' => 'xml',
    'css' || 'scss' || 'less' => 'css',
    'php' => 'php',
    'lua' => 'lua',
    'sql' => 'sql',
    'md' || 'markdown' => 'md',
    'log' || 'txt' => 'log',
    _ => null,
  };
}

/// Nombre bonito del lenguaje para la barra del editor.
String languageName(String? lang) => switch (lang) {
      'yaml' => 'YAML',
      'json' => 'JSON',
      'properties' => 'Propiedades',
      'toml' => 'TOML',
      'js' => 'JavaScript',
      'py' => 'Python',
      'java' => 'Java / C',
      'sh' => 'Terminal',
      'xml' => 'HTML / XML',
      'css' => 'CSS',
      'php' => 'PHP',
      'lua' => 'Lua',
      'sql' => 'SQL',
      'md' => 'Markdown',
      'log' => 'Registro',
      _ => 'Texto',
    };

class _Rule {
  const _Rule(this.re, this.color, {this.group = 0, this.bold = false});
  final RegExp re;
  final Color color;
  final int group; // grupo de la expresión que se colorea (0 = todo)
  final bool bold;
}

RegExp _r(String s, {bool multi = false}) => RegExp(s, multiLine: true, dotAll: multi);

const _kwJs = 'const|let|var|function|return|if|else|for|while|do|switch|case|break|continue|new|class|extends|import|from|export|default|async|await|try|catch|finally|throw|typeof|instanceof|in|of|this|super|yield|delete|void|interface|type|enum|implements|public|private|protected|static|readonly';
const _kwPy = 'def|class|return|if|elif|else|for|while|in|not|and|or|is|import|from|as|with|try|except|finally|raise|pass|break|continue|lambda|yield|global|nonlocal|async|await|del|assert';
const _kwJava = 'public|private|protected|static|final|abstract|class|interface|enum|extends|implements|return|if|else|for|while|do|switch|case|break|continue|new|try|catch|finally|throw|throws|import|package|void|int|long|double|float|boolean|char|byte|short|this|super|var|val|fun|fn|let|mut|struct|impl|func|go|defer|string|bool|override|async|await|using|namespace';
const _kwSh = 'if|then|else|elif|fi|for|while|do|done|case|esac|in|function|return|export|local|echo|cd|exit|set|unset|source|sudo|java|node|npm|python3?|pip|cp|mv|rm|mkdir|chmod|curl|wget';
const _kwPhp = 'function|return|if|else|elseif|foreach|for|while|do|switch|case|break|continue|new|class|extends|implements|use|namespace|public|private|protected|static|const|echo|try|catch|finally|throw|fn|match|null|array|isset|empty';
const _kwLua = 'local|function|return|if|then|else|elseif|end|for|while|do|repeat|until|in|and|or|not|break|nil';
const _kwSql = 'select|from|where|insert|into|values|update|set|delete|create|table|drop|alter|add|primary|key|foreign|references|join|left|right|inner|outer|on|group|by|order|limit|having|and|or|not|null|default|index|unique|as|distinct|count|varchar|int|text|bigint|datetime|timestamp|if|exists';

final _strDq = _r(r'"(?:[^"\\\n]|\\.)*"');
final _strSq = _r(r"'(?:[^'\\\n]|\\.)*'");
final _strBt = _r(r'`(?:[^`\\]|\\.)*`', multi: true);
final _num = _r(r'\b-?(?:0x[0-9a-fA-F]+|\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)\b');
final _const = _r(r'\b(?:true|false|null|undefined|None|True|False|nil|yes|no|on|off)\b');

final Map<String, List<_Rule>> _rules = {
  'json': [
    _Rule(_r(r'"(?:[^"\\\n]|\\.)*"(?=\s*:)'), CodeColors.key),
    _Rule(_strDq, CodeColors.string),
    _Rule(_num, CodeColors.number),
    _Rule(_r(r'\b(?:true|false|null)\b'), CodeColors.constant),
    _Rule(_r(r'[{}\[\],:]'), CodeColors.punct),
  ],
  'yaml': [
    _Rule(_r(r'#.*$'), CodeColors.comment),
    _Rule(_r(r'^(\s*-?\s*)([\w.\-"\x27 ]+?)(?=\s*:(\s|$))'), CodeColors.key, group: 2),
    _Rule(_strDq, CodeColors.string),
    _Rule(_strSq, CodeColors.string),
    _Rule(_num, CodeColors.number),
    _Rule(_const, CodeColors.constant),
    _Rule(_r(r'&[\w-]+|\*[\w-]+|^\s*-(?=\s)'), CodeColors.keyword),
  ],
  'properties': [
    _Rule(_r(r'^\s*[#;!].*$'), CodeColors.comment),
    _Rule(_r(r'^\s*\[[^\]]*\]'), CodeColors.tag, bold: true),
    _Rule(_r(r'^(\s*)([^=:\s#;][^=:]*?)(?=\s*[=:])'), CodeColors.key, group: 2),
    _Rule(_strDq, CodeColors.string),
    _Rule(_num, CodeColors.number),
    _Rule(_const, CodeColors.constant),
  ],
  'toml': [
    _Rule(_r(r'#.*$'), CodeColors.comment),
    _Rule(_r(r'^\s*\[\[?[^\]]*\]\]?'), CodeColors.tag, bold: true),
    _Rule(_r(r'^(\s*)([\w.\-"]+)(?=\s*=)'), CodeColors.key, group: 2),
    _Rule(_strDq, CodeColors.string),
    _Rule(_strSq, CodeColors.string),
    _Rule(_num, CodeColors.number),
    _Rule(_const, CodeColors.constant),
  ],
  'js': [
    _Rule(_r(r'/\*.*?\*/', multi: true), CodeColors.comment),
    _Rule(_r(r'//.*$'), CodeColors.comment),
    _Rule(_strBt, CodeColors.string),
    _Rule(_strDq, CodeColors.string),
    _Rule(_strSq, CodeColors.string),
    _Rule(_r('\\b(?:$_kwJs)\\b'), CodeColors.keyword),
    _Rule(_const, CodeColors.constant),
    _Rule(_num, CodeColors.number),
    _Rule(_r(r'\b([A-Za-z_$][\w$]*)(?=\s*\()'), CodeColors.key),
  ],
  'py': [
    _Rule(_r(r'"""[\s\S]*?"""|' "'''[\\s\\S]*?'''", multi: true), CodeColors.string),
    _Rule(_r(r'#.*$'), CodeColors.comment),
    _Rule(_strDq, CodeColors.string),
    _Rule(_strSq, CodeColors.string),
    _Rule(_r('\\b(?:$_kwPy)\\b'), CodeColors.keyword),
    _Rule(_const, CodeColors.constant),
    _Rule(_num, CodeColors.number),
    _Rule(_r(r'@\w+'), CodeColors.tag),
    _Rule(_r(r'\b([A-Za-z_]\w*)(?=\s*\()'), CodeColors.key),
  ],
  'java': [
    _Rule(_r(r'/\*.*?\*/', multi: true), CodeColors.comment),
    _Rule(_r(r'//.*$'), CodeColors.comment),
    _Rule(_strDq, CodeColors.string),
    _Rule(_strSq, CodeColors.string),
    _Rule(_r('\\b(?:$_kwJava)\\b'), CodeColors.keyword),
    _Rule(_const, CodeColors.constant),
    _Rule(_num, CodeColors.number),
    _Rule(_r(r'@\w+'), CodeColors.tag),
    _Rule(_r(r'\b([A-Za-z_]\w*)(?=\s*\()'), CodeColors.key),
  ],
  'sh': [
    _Rule(_r(r'(^|\s)(#|REM |::).*$'), CodeColors.comment),
    _Rule(_strDq, CodeColors.string),
    _Rule(_strSq, CodeColors.string),
    _Rule(_r(r'\$\{?[\w@#?*!-]+\}?|%\w+%'), CodeColors.constant),
    _Rule(_r('\\b(?:$_kwSh)\\b'), CodeColors.keyword),
    _Rule(_r(r'(?<=\s)--?[\w-]+'), CodeColors.key),
    _Rule(_num, CodeColors.number),
  ],
  'xml': [
    _Rule(_r(r'<!--.*?-->', multi: true), CodeColors.comment),
    _Rule(_r(r'</?[\w:.-]+|/?>'), CodeColors.tag),
    _Rule(_r(r'\b([\w:-]+)(?==)'), CodeColors.key),
    _Rule(_strDq, CodeColors.string),
    _Rule(_strSq, CodeColors.string),
  ],
  'css': [
    _Rule(_r(r'/\*.*?\*/', multi: true), CodeColors.comment),
    _Rule(_r(r'([\w-]+)(?=\s*:[^;{]*[;}])'), CodeColors.key),
    _Rule(_r(r'^[^{}\n]+(?=\{)'), CodeColors.tag),
    _Rule(_strDq, CodeColors.string),
    _Rule(_strSq, CodeColors.string),
    _Rule(_r(r'#[0-9a-fA-F]{3,8}\b|\b\d+(?:\.\d+)?(?:px|em|rem|%|vh|vw|s|ms)?\b'), CodeColors.number),
  ],
  'php': [
    _Rule(_r(r'/\*.*?\*/', multi: true), CodeColors.comment),
    _Rule(_r(r'(//|#).*$'), CodeColors.comment),
    _Rule(_strDq, CodeColors.string),
    _Rule(_strSq, CodeColors.string),
    _Rule(_r(r'\$\w+'), CodeColors.key),
    _Rule(_r('\\b(?:$_kwPhp)\\b'), CodeColors.keyword),
    _Rule(_const, CodeColors.constant),
    _Rule(_num, CodeColors.number),
    _Rule(_r(r'<\?php|\?>'), CodeColors.tag),
  ],
  'lua': [
    _Rule(_r(r'--\[\[.*?\]\]', multi: true), CodeColors.comment),
    _Rule(_r(r'--.*$'), CodeColors.comment),
    _Rule(_strDq, CodeColors.string),
    _Rule(_strSq, CodeColors.string),
    _Rule(_r('\\b(?:$_kwLua)\\b'), CodeColors.keyword),
    _Rule(_const, CodeColors.constant),
    _Rule(_num, CodeColors.number),
  ],
  'sql': [
    _Rule(_r(r'--.*$|/\*.*?\*/', multi: true), CodeColors.comment),
    _Rule(_strSq, CodeColors.string),
    _Rule(_strDq, CodeColors.string),
    _Rule(RegExp('\\b(?:$_kwSql)\\b', caseSensitive: false), CodeColors.keyword),
    _Rule(_num, CodeColors.number),
    _Rule(_r(r'`[^`]*`'), CodeColors.key),
  ],
  'md': [
    _Rule(_r(r'```.*?```', multi: true), CodeColors.string),
    _Rule(_r(r'^#{1,6} .*$'), CodeColors.keyword, bold: true),
    _Rule(_r(r'`[^`\n]+`'), CodeColors.string),
    _Rule(_r(r'\*\*[^*\n]+\*\*|__[^_\n]+__'), CodeColors.plain, bold: true),
    _Rule(_r(r'\[[^\]\n]+\]\([^)\n]+\)'), CodeColors.key),
    _Rule(_r(r'^\s*(?:[-*+]|\d+\.)\s'), CodeColors.number),
  ],
  'log': [
    _Rule(_r(r'^.*\b(?:ERROR|SEVERE|FATAL|Exception|Error)\b.*$'), Color(0xFFF87171)),
    _Rule(_r(r'^.*\b(?:WARN|WARNING)\b.*$'), CodeColors.number),
    _Rule(_r(r'^\[?\d{1,2}:\d{2}(?::\d{2})?\]?|\d{4}-\d{2}-\d{2}[ T][\d:.]+'), CodeColors.comment),
    _Rule(_r(r'\bINFO\b'), CodeColors.key),
  ],
};

/// Trozos del texto con su color. La primera regla que empieza antes gana; lo demás va sin color.
List<TextSpan> highlight(String text, String? lang, TextStyle base) {
  final rules = lang == null ? null : _rules[lang];
  if (rules == null || text.length > 400000) return [TextSpan(text: text, style: base)];
  // Todas las coincidencias, ordenadas por inicio y en orden de reglas; se descartan las que se solapan
  final marks = <(int, int, _Rule)>[];
  for (final r in rules) {
    for (final m in r.re.allMatches(text)) {
      final g = r.group == 0 ? m.group(0) : m.group(r.group);
      if (g == null || g.isEmpty) continue;
      final start = r.group == 0 ? m.start : m.start + m.group(0)!.indexOf(g);
      marks.add((start, start + g.length, r));
    }
  }
  final order = {for (var i = 0; i < rules.length; i++) rules[i]: i};
  marks.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : order[a.$3]!.compareTo(order[b.$3]!));
  final out = <TextSpan>[];
  var at = 0;
  for (final (s, e, r) in marks) {
    if (s < at) continue;
    if (s > at) out.add(TextSpan(text: text.substring(at, s)));
    out.add(TextSpan(text: text.substring(s, e), style: TextStyle(color: r.color, fontWeight: r.bold ? FontWeight.w700 : null)));
    at = e;
  }
  if (at < text.length) out.add(TextSpan(text: text.substring(at)));
  return [TextSpan(style: base, children: out)];
}

/// Controlador de texto que pinta el código con colores mientras se escribe.
class CodeController extends TextEditingController {
  CodeController({super.text, this.lang});
  String? lang;

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final base = (style ?? const TextStyle()).copyWith(color: CodeColors.plain);
    // Mientras se compone una palabra (teclado del móvil) se deja como lo hace Flutter, para no romper el subrayado
    if (withComposing && value.isComposingRangeValid) return super.buildTextSpan(context: context, style: base, withComposing: withComposing);
    return TextSpan(style: base, children: highlight(text, lang, base));
  }
}
