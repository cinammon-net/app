// Saca los textos fijos de la app a lib/textos.dart: son los ÚNICOS que se mandan a traducir (lib/i18n.dart), así ningún
// mensaje, nombre ni dato de una persona sale de la app. Los huecos ${...} quedan como ⟦0⟧, ⟦1⟧…, igual que en la web.
// Antes de cada versión:  cd tool/textos && dart pub get && dart run textos.dart
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

final out = <String>{};
final palabra = RegExp(r'\p{L}{2,}', unicode: true);

class V extends RecursiveAstVisitor<void> {
  int dentro = 0; // dentro de una interpolación: valen también las palabras sueltas en minúscula

  void add(String s) {
    s = s.trim();
    if (!palabra.hasMatch(s.replaceAll(RegExp('⟦\\d+⟧'), '')) || s.length > 1500) return;
    if (RegExp(r'^(https?:|/|#|\.|assets/|package:|dart:|[\w-]+://)').hasMatch(s)) return;
    final suelto = !s.contains(RegExp(r'\s'));
    if (suelto && RegExp(r'[/_\\@=\[\]{}<>$]|\w\.\w').hasMatch(s)) return;
    if (suelto && dentro == 0 && !RegExp(r'^[¿¡«(]?\p{Lu}', unicode: true).hasMatch(s)) return;
    if (RegExp(r'^[a-z0-9.:_*-]+$').hasMatch(s) && dentro == 0) return;
    out.add(s);
  }

  (String, bool) parts(StringLiteral n, List<int> k) {
    if (n is SimpleStringLiteral) return (n.value, true);
    if (n is AdjacentStrings) return (n.strings.map((x) => parts(x, k).$1).join(), true);
    final b = StringBuffer();
    for (final e in (n as StringInterpolation).elements) {
      b.write(e is InterpolationString ? e.value : '⟦${k[0]++}⟧');
    }
    return (b.toString(), true);
  }

  void huecos(AstNode n) {
    if (n is AdjacentStrings) {
      n.strings.forEach(huecos);
    } else if (n is StringInterpolation) {
      dentro++;
      for (final e in n.elements) {
        if (e is InterpolationExpression) e.expression.accept(this);
      }
      dentro--;
    }
  }

  void texto(StringLiteral n) {
    final p = n.parent;
    if (p is IndexExpression || p is MapLiteralEntry && p.key == n || p is Directive) return;
    if (n.thisOrAncestorOfType<Directive>() != null) return;
    if (p is ArgumentList && p.parent is InstanceCreationExpression && '${(p.parent as InstanceCreationExpression).constructorName}' == 'RegExp') return;
    if (p is ArgumentList && p.parent is MethodInvocation && const {'RegExp', 'debugPrint', 'ValueKey', 'get', 'post', 'put', 'delete'}.contains((p.parent as MethodInvocation).methodName.name)) return;
    add(parts(n, [0]).$1);
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral n) => texto(n);
  @override
  void visitStringInterpolation(StringInterpolation n) {
    texto(n);
    huecos(n);
  }

  @override
  void visitAdjacentStrings(AdjacentStrings n) {
    texto(n);
    huecos(n);
  }
}

void main() {
  for (final f in Directory('../../lib').listSync(recursive: true).whereType<File>()) {
    if (!f.path.endsWith('.dart') || RegExp(r'(textos|lucide_nombres|codigo|season|api)\.dart$').hasMatch(f.path)) continue;
    parseString(content: f.readAsStringSync(), throwIfDiagnostics: false).unit.accept(V());
  }
  final l = out.toList()..sort();
  String q(String s) => "'${s.replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll(r'$', r'\$').replaceAll('\n', r'\n')}'";
  File('../../lib/textos.dart').writeAsStringSync('// Generado por tool/textos/textos.dart: no tocar a mano.\nconst textos = <String>[\n${l.map((s) => '  ${q(s)},\n').join()}];\n');
  stdout.writeln('${l.length} textos');
}
