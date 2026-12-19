// El menú se queda a la vista al abrir cualquier pantalla (1.8.6), en móvil, tableta y ordenador.
import 'dart:convert';
import 'dart:io';

import 'package:cinammon/api.dart';
import 'package:cinammon/main.dart' show MenuLateral, Shell, pantallaDe;
import 'package:cinammon/ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final webs = jsonDecode(File('test/webs.json').readAsStringSync()) as Map<String, dynamic>;

  Future<void> pasa(WidgetTester t, [int n = 6]) async {
    for (var i = 0; i < n; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> abre(WidgetTester t, Size s) async {
    t.view.physicalSize = s;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    Api.testing = true;
    Api.client = MockClient((r) async {
      final p = r.url.path;
      return http.Response(jsonEncode(p.endsWith('/webs') ? webs : p.endsWith('/me') ? {'user': {'name': 'Ana'}} : <String, dynamic>{}), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    });
    await t.pumpWidget(MaterialApp(home: Shell(onLogout: () {})));
    await pasa(t);
  }

  Future<void> cierra(WidgetTester t) async {
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  }

  final menu = find.byWidgetPredicate((w) => w is NavigationBar || w is NavigationRail || w is MenuLateral);
  Finder en(String s) => find.descendant(of: menu, matching: find.text(s)).first;
  NavigatorState nav(WidgetTester t) => t.state<NavigatorState>(find.byType(Navigator).hitTestable().last);
  Widget pagina(String s, {bool bloquea = false}) => PopScope(
    canPop: !bloquea,
    child: Scaffold(appBar: AppBar(title: Text(s)), body: Text('dentro de $s')),
  );
  Future<void> empuja(WidgetTester t, Widget w) async {
    nav(t).push(MaterialPageRoute<void>(builder: (_) => w));
    await pasa(t);
  }

  for (final (nombre, s) in [('móvil', const Size(400, 850)), ('tableta', const Size(1000, 800)), ('ordenador', const Size(1300, 1600))]) {
    testWidgets('$nombre: el menú sigue con una pantalla abierta', (t) async {
      await abre(t, s);
      await empuja(t, pagina('Una'));
      expect(menu.hitTestable(), findsOneWidget);
      expect(t.getRect(menu).overlaps(t.getRect(find.text('dentro de Una'))), isFalse);
      // Otra sección y vuelta: sigue donde estaba
      await t.tap(en('Comunidad'));
      await pasa(t);
      expect(find.text('dentro de Una').hitTestable(), findsNothing);
      await t.tap(en('Inicio'));
      await pasa(t);
      expect(find.text('dentro de Una').hitTestable(), findsOneWidget);
      // Tocar la misma sección: al principio
      await t.tap(en('Inicio'));
      await pasa(t);
      expect(find.text('dentro de Una'), findsNothing);
      await cierra(t);
    });
  }

  testWidgets('botón atrás: pantalla, Inicio y salir', (t) async {
    final salidas = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (m) async {
      salidas.add(m.method);
      return null;
    });
    await abre(t, const Size(400, 850));
    await t.tap(en('Comunidad'));
    await pasa(t);
    await empuja(t, pagina('Una'));
    await t.binding.handlePopRoute();
    await pasa(t);
    expect(find.text('dentro de Una'), findsNothing);
    expect(t.widget<NavigationBar>(menu).selectedIndex, isNot(0));
    await t.binding.handlePopRoute();
    await pasa(t);
    expect(t.widget<NavigationBar>(menu).selectedIndex, 0);
    expect(salidas, isNot(contains('SystemNavigator.pop')));
    await t.binding.handlePopRoute();
    await pasa(t);
    expect(salidas, contains('SystemNavigator.pop'));
    await cierra(t);
  });

  testWidgets('con cambios sin guardar no se cierra sola', (t) async {
    await abre(t, const Size(400, 850));
    await empuja(t, pagina('Editor', bloquea: true));
    await t.tap(en('Inicio'));
    await pasa(t);
    expect(find.text('dentro de Editor'), findsOneWidget);
    await cierra(t);
  });

  testWidgets('enlace a una sección desde dentro de otra', (t) async {
    await abre(t, const Size(400, 850));
    goTab!('cuenta');
    await pasa(t);
    await empuja(t, pagina('Una'));
    goTab!('cuenta');
    await pasa(t);
    expect(find.text('dentro de Una'), findsNothing);
    await cierra(t);
  });

  testWidgets('menú del ordenador: abre al lado y cambia sin amontonar', (t) async {
    await abre(t, const Size(1300, 1600));
    nativeFor = pantallaDe; // en la app lo pone main()
    addTearDown(() => nativeFor = null);
    await t.tap(en('Sugerencias'));
    await pasa(t);
    expect(menu.hitTestable(), findsOneWidget);
    expect(nav(t).canPop(), isTrue);
    await t.tap(en('Ranking'));
    await pasa(t);
    nav(t).pop();
    await pasa(t);
    expect(nav(t).canPop(), isFalse);
    await cierra(t);
  });
}
