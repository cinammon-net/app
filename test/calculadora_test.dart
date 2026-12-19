// Calculadora dentro de la app (1.8.9): se abre desde su enlace, y cambia con el servicio, el pago y el tiempo.
import 'dart:convert';

import 'package:cinammon/api.dart';
import 'package:cinammon/main.dart' show pantallaDe;
import 'package:cinammon/screens/calculadora.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Map<String, dynamic> plan(int id, String n, int ram, int cpu, int disco, double p, [String? egg]) =>
      {'id': id, 'name': n, 'egg': egg, 'role': null, 'ram_mb': ram, 'cpu_pct': cpu, 'storage_gb': disco, 'price': p, 'prices': {'monthly': p, 'yearly': p * 10}};
  final planes = {'categories': [
    {'key': 'minecraft', 'plans': [plan(1, 'Coal', 2048, 100, 10, 2), plan(3, 'Gold', 6144, 200, 30, 6), plan(4, 'Otro juego', 6144, 400, 90, 1, 'Forge')]},
    {'key': 'roleplay', 'plans': [plan(9, 'MTA', 1024, 100, 10, 1.5, 'Multi Theft Auto')]},
  ]};
  const tarifa = {'enabled': true, 'full': false, 'rate': 300, 'base': 10, 'ram_gb': 20, 'cpu': 10, 'disk_gb': 2, 'durations': [3, 7, 14], 'per_user': 1, 'max': {'minecraft': {'ram_mb': 2048, 'cpu_pct': 100, 'disk_gb': 10}}};

  Future<void> abre(WidgetTester t, Object? calc, {double ancho = 360}) async {
    SharedPreferences.setMockInitialValues({});
    Api.testing = true;
    Api.client = MockClient((r) async => http.Response.bytes(utf8.encode(jsonEncode({'plans': planes, 'calc': calc})), 200, headers: {'content-type': 'application/json'}));
    t.view.physicalSize = Size(ancho, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: pantallaDe(Uri.parse('https://calculadora.cinammon.net'))));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 300));
  }

  for (final ancho in [320.0, 1200.0]) {
    testWidgets('en euros y en cinetas, a $ancho de ancho', (t) async {
      await abre(t, tarifa, ancho: ancho);
      expect(find.byType(CalculadoraScreen), findsOneWidget);
      expect(find.text('Plan recomendado'), findsOneWidget); // 20 jugadores: 4 GB, 200 %, 22 GB
      expect(find.text('Gold'), findsOneWidget);
      await t.tap(find.text('1 año'));
      await t.pump();
      expect(find.textContaining('por 1 año, sale a'), findsOneWidget);
      await t.tap(find.text('Cinetas'));
      await t.pump();
      expect(find.text('Lo máximo con cinetas'), findsOneWidget);
      expect(find.text('560'), findsOneWidget); // (10 + 40 + 10 + 20) × 7 días
      await t.tap(find.text('14 días'));
      await t.pump();
      expect(find.text('1.120'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('mover la barra, cambiar de servicio y sin precios', (t) async {
    await abre(t, null);
    await t.drag(find.byType(Slider), const Offset(400, 0));
    await t.pump();
    expect(find.text('El plan más grande que hay'), findsOneWidget);
    await t.tap(find.text('Multi Theft Auto'));
    await t.pump();
    expect(find.text('50'), findsOneWidget);
    expect(find.text('MTA'), findsOneWidget);
    await t.tap(find.text('MariaDB'));
    await t.pump();
    expect(find.text('Ir a la tienda'), findsOneWidget);
    await t.tap(find.text('Cinetas'));
    await t.pump();
    expect(find.textContaining('no se puede cargar la tarifa'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
