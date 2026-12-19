// Botón «Actualizar» de Servidores: vuelve a pedir la lista y el uso, y avisa si no hay conexión.
import 'dart:convert';

import 'package:cinammon/api.dart';
import 'package:cinammon/screens/servidores.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('actualizar servidores', (t) async {
    SharedPreferences.setMockInitialValues({});
    Api.testing = true;
    var lista = 0, uso = 0, falla = false;
    Api.client = MockClient((r) async {
      if (falla) throw http.ClientException('sin red');
      if (r.url.path.endsWith('/look')) return http.Response('{"look":{}}', 200, headers: {'content-type': 'application/json'});
      final u = r.url.path.endsWith('/usage');
      u ? uso++ : lista++;
      return http.Response(jsonEncode(u ? {'state': 'running'} : {'servers': [{'id': 1, 'name': 'Prueba $lista', 'status': 'offline', 'game': 'Minecraft', 'plan': 'Gratis', 'category': 'minecraft', 'mine': true}]}), 200, headers: {'content-type': 'application/json'});
    });
    await t.pumpWidget(const MaterialApp(home: ServidoresScreen()));
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(find.text('Prueba 1'), findsOneWidget);
    final antes = uso;
    await t.tap(find.text('Actualizar'));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Prueba 2'), findsOneWidget);
    expect(uso, greaterThan(antes));
    expect(find.text('Servidores actualizados'), findsOneWidget);
    await t.pump(const Duration(seconds: 10));
    await t.pump(const Duration(seconds: 1));
    falla = true;
    await t.tap(find.text('Actualizar'));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('No se ha podido actualizar'), findsOneWidget);
    expect(find.text('Prueba 2'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });
}
