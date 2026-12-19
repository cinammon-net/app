// Inicio con estadísticas y gráficos (1.8.7) y «Ver como» otro rol.
import 'dart:convert';
import 'dart:io';

import 'package:cinammon/api.dart';
import 'package:cinammon/main.dart' show ConVista;
import 'package:cinammon/screens/estadisticas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final todo = jsonDecode(File('test/estadisticas.json').readAsStringSync()) as Map<String, dynamic>;
  late List<(String, String?)> pedidos;
  var falla = false, owner = true;

  Future<void> pasa(WidgetTester t, [int n = 6]) async {
    for (var i = 0; i < n; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> abre(WidgetTester t, {Size s = const Size(400, 9000)}) async {
    pedidos = [];
    t.view.physicalSize = s;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(() => Api.verComo.value = null);
    SharedPreferences.setMockInitialValues({});
    Api.testing = true;
    Api.client = MockClient((r) async {
      final rol = r.headers['X-Ver-Como'] ?? r.headers['x-ver-como'];
      pedidos.add((r.url.path.split('/v1').last + (r.url.hasQuery ? '?${r.url.query}' : ''), rol));
      final p = r.url.path;
      Object j = <String, dynamic>{};
      var c = 200;
      if (p.endsWith('/me')) j = {'user': {'name': 'Ana', 'id': 5}, 'store': {'coins': 1250, 'streak': 4}};
      if (p.endsWith('/admin')) {
        if (rol == null && owner) {
          j = {'role': 'Owner', 'sections': ['tickets'], 'counts': <String, dynamic>{}};
        } else {
          c = 403;
          j = {'message': 'no'};
        }
      }
      if (p.endsWith('/estadisticas')) {
        c = falla ? 500 : 200;
        final g = todo['grupos'] as List;
        j = {...todo, 'dias': int.parse(r.url.queryParameters['dias']!), 'grupos': rol == null && owner ? g : g.take(2).toList(), 'ver_como': owner ? {'ahora': rol, 'roles': ['Admin', 'Helper', 'Cliente Cinammon', 'Guardián de Datos']} : null};
      }
      return http.Response.bytes(utf8.encode(jsonEncode(j)), c, headers: {'content-type': 'application/json'});
    });
    await t.pumpWidget(MaterialApp(home: ConVista(onLogout: () {})));
    await pasa(t);
  }

  Future<void> cierra(WidgetTester t) async {
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  }

  for (final (n, s) in [('móvil', const Size(360, 9000)), ('ordenador', const Size(1400, 6000))]) {
    testWidgets('$n: salen todos los grupos y gráficos', (t) async {
      await abre(t, s: s);
      final graficos = (todo['grupos'] as List).expand((g) => g['graficos'] as List).length;
      expect(find.byType(Grafico), findsNWidgets(graficos));
      expect(find.text('Cinetas'), findsOneWidget);
      expect(find.textContaining('1.250'), findsOneWidget);
      await cierra(t);
    });
  }

  testWidgets('tocar un gráfico enseña el valor y cambiar de periodo vuelve a pedir', (t) async {
    await abre(t);
    final g = find.byType(Grafico).first;
    expect(find.descendant(of: g, matching: find.textContaining('Ahora')), findsOneWidget);
    await t.tap(find.descendant(of: g, matching: find.byType(GestureDetector)).first);
    await pasa(t, 2);
    expect(find.descendant(of: g, matching: find.textContaining('Ahora')), findsNothing);
    await t.tap(find.text('7 días'));
    await pasa(t);
    expect(pedidos.last.$1, '/estadisticas?dias=7');
    await cierra(t);
  });

  testWidgets('ver como otro rol y volver', (t) async {
    await abre(t);
    expect(find.text('Gestión'), findsWidgets);
    await t.tap(find.text('Ver como otro rol'));
    await pasa(t);
    await t.tap(find.text('Guardián de Datos'));
    await pasa(t, 10);
    expect(find.text('Viendo como Guardián de Datos'), findsOneWidget);
    expect(pedidos.last.$2, Uri.encodeComponent('Guardián de Datos'));
    expect(find.text('Gestión'), findsNothing); // ni la pestaña ni las estadísticas
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Tienda')), findsOneWidget); // la pestaña de cliente
    await t.tap(find.text('Volver a mi vista'));
    await pasa(t, 10);
    expect(find.textContaining('Viendo como'), findsNothing);
    expect(pedidos.last.$2, isNull);
    expect(find.text('Gestión'), findsWidgets);
    await cierra(t);
  });

  testWidgets('quien no es Owner no puede ver como otro', (t) async {
    owner = false;
    addTearDown(() => owner = true);
    await abre(t);
    expect(find.text('Ver como otro rol'), findsNothing);
    await cierra(t);
  });

  testWidgets('si fallan, se dice y se puede reintentar', (t) async {
    falla = true;
    addTearDown(() => falla = false);
    await abre(t);
    expect(find.text('Cinetas'), findsOneWidget);
    falla = false;
    await t.tap(find.text('Reintentar'));
    await pasa(t);
    expect(find.byType(Grafico), findsWidgets);
    await cierra(t);
  });
}
