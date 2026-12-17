import 'package:cinammon/codigo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final samples = {
    'a.js': 'const x = "hola"; // comentario\nfunction f(a) { return a + 1; }',
    'a.py': 'def f(x):\n    """doc"""\n    return x * 2  # nota\nprint(True)',
    'config.yml': '# ajustes\nserver:\n  port: 25565\n  motd: "Hola"\n  online: true',
    'a.json': '{"a": 1, "b": [true, null, "x"]}',
    'server.properties': '#Minecraft\nmax-players=20\nmotd=Cinammon',
    'Main.java': 'public class Main { // x\n  public static void main(String[] a) { System.out.println("hi"); } }',
    'run.sh': '#!/bin/bash\nexport A=1\necho "\$A" --flag',
    'i.html': '<div class="a"><!-- c --></div>',
    'a.css': '.a { color: #fff; margin: 4px; }',
    'a.php': '<?php \$a = "b"; echo \$a; ?>',
    'a.lua': 'local x = 1 -- c\nprint("a")',
    'a.sql': 'SELECT * FROM users WHERE id = 1; -- c',
    'a.md': '# Título\n**negrita** `code` [a](b)',
    'latest.log': '[12:00:01] [Server thread/INFO]: Done\n[12:00:02] [Server/ERROR]: boom',
    'a.toml': '[a]\nb = "c" # d',
  };
  test('colores por lenguaje', () {
    samples.forEach((f, txt) {
      final lang = languageOf(f);
      expect(lang, isNotNull, reason: f);
      final spans = highlight(txt, lang, const TextStyle());
      final plain = spans.map((s) => s.toPlainText()).join();
      expect(plain, txt, reason: f);
      final colored = (spans.first.children ?? []).where((c) => (c as TextSpan).style?.color != null).length;
      expect(colored, greaterThan(0), reason: f);
      // ignore: avoid_print
      print('$f → ${languageName(lang)}: $colored trozos con color');
    });
  });
}
