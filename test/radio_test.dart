// Radio dentro de la app (1.8.9): qué suena, buscar emisoras de otros países y cambiarla.
import 'dart:convert';

import 'package:cinammon/api.dart';
import 'package:cinammon/main.dart' show pantallaDe;
import 'package:cinammon/screens/bots_otros.dart';
import 'package:cinammon/screens/radio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late List<Map<String, dynamic>> ordenes;
  var falla = false;

  Future<void> abre(WidgetTester t, {bool dentro = false, double ancho = 360}) async {
    ordenes = [];
    SharedPreferences.setMockInitialValues({});
    Api.testing = true;
    Api.client = MockClient((r) async {
      Object j;
      if (r.url.path.endsWith('radios-mundo.json')) {
        if (falla) return http.Response('no', 500);
        j = {'countries': [['ES', 'España', [for (var i = 0; i < 50; i++) ['es-$i', 'Emisora $i']]], ['MX', 'México', [['mx-a', 'Estación Á'], ['mx-b', 'Ritmo']]]]};
      } else if (r.method == 'POST') {
        ordenes.add(jsonDecode(r.body) as Map<String, dynamic>);
        j = {'ok': 'Cambiada'};
      } else {
        j = {
          'online': true, 'myCc': 'ES', 'user': {'discord': true}, 'radioBot': {'name': 'Cinammon Radio'}, 'radioChannel': {'id': '9', 'guild': '1'},
          'stations': [{'key': 'lofi', 'name': 'Lofi'}],
          'sessions': [
            {'guild': {'id': '1', 'name': 'Casa', 'main': true}, 'channel': {'id': '9', 'name': 'radio'}, 'radio': {'key': 'es-3', 'name': 'Emisora 3', 'is247': true, 'sleeping': !dentro, 'live': null}, 'volume': 80, 'listeners': 2},
          ],
          'me': {'voice': {'guild': '1', 'channel': dentro ? '9' : '7'}},
        };
      }
      return http.Response.bytes(utf8.encode(jsonEncode(j)), 200, headers: {'content-type': 'application/json'});
    });
    t.view.physicalSize = Size(ancho, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: pantallaDe(Uri.parse('https://radio.cinammon.net'))));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 300));
  }

  for (final ancho in [320.0, 1200.0]) {
    testWidgets('busca en otros países y la cambia, a $ancho de ancho', (t) async {
      await abre(t, ancho: ancho);
      expect(find.byType(RadioScreen), findsOneWidget);
      expect(find.text('En pausa hasta que entre alguien al canal.'), findsOneWidget);
      expect(find.text('Entrar en el canal'), findsOneWidget);
      expect(find.byType(Volumen), findsNothing);
      expect(find.text('Emisora 45'), findsNothing);
      await t.tap(find.text('Ver más (10)'));
      await t.pump();
      expect(find.text('Emisora 45'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'estacion a');
      await t.pump();
      await t.tap(find.text('Estación Á · México'));
      await t.pump(const Duration(milliseconds: 300));
      expect(ordenes.single, {'accion': 'radio', 'emisora': 'mx-a'});
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('dentro del canal sale el volumen, y sin lista se puede reintentar', (t) async {
    falla = true;
    await abre(t, dentro: true);
    expect(find.byType(Volumen), findsOneWidget);
    expect(find.text('Sonando en directo.'), findsOneWidget);
    falla = false;
    await t.tap(find.text('Reintentar'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('52 emisoras de 2 países'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
