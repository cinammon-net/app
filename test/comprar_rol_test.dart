// Tienda de la economía: comprar un rol pide confirmación, manda el precio visto y no deja si no llega.
import 'dart:convert';
import 'dart:io';

import 'package:cinammon/api.dart';
import 'package:cinammon/screens/economia.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('comprar un rol', (t) async {
    SharedPreferences.setMockInitialValues({});
    Api.testing = true;
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final tienda = (jsonDecode(File('test/eco.json').readAsStringSync()) as Map)['tienda'];
    final enviado = <Map<String, dynamic>>[];
    Api.client = MockClient((r) async {
      Object j = tienda;
      if (r.method == 'POST') {
        enviado.add(jsonDecode(r.body) as Map<String, dynamic>);
        j = {'res': {'ok': true, 'cartera': 1, 'venta': {'estado': 'activo', 'tipo': 'rol'}}};
      }
      return http.Response.bytes(utf8.encode(jsonEncode(j)), 200, headers: {'content-type': 'application/json'});
    });
    Future<void> sigue() async {
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 250));
      }
    }

    await t.pumpWidget(const MaterialApp(home: TiendaEcoScreen()));
    await sigue();
    expect(find.text('Búho nocturno'), findsOneWidget);
    expect(find.text('Ya lo tienes'), findsOneWidget);
    expect(find.textContaining('Te faltan'), findsOneWidget); // Realeza, 40.000
    await t.tap(find.text('Comprar').first);
    await sigue();
    expect(enviado, isEmpty);
    await t.tap(find.text('Comprar').last);
    await sigue();
    expect(enviado.single, {'accion': 'rol', 'item': '1', 'precio': 1500});
    expect(find.text('Ya llevas el rol Búho nocturno en Discord.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });
}
