// Inicio solo lleva estadísticas (1.8.7); todas las secciones están en «Todas las webs», y cada una abre su pantalla.
import 'dart:convert';
import 'dart:io';

import 'package:cinammon/api.dart';
import 'package:cinammon/main.dart' show Shell, pantallaDe;
import 'package:cinammon/screens/inicio.dart';
import 'package:cinammon/season.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final webs = jsonDecode(File('test/webs.json').readAsStringSync()) as Map<String, dynamic>;
  Future<void> pinta(WidgetTester t, {required bool falla}) async {
    t.view.physicalSize = const Size(400, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    Api.testing = true;
    Api.client = MockClient((r) async {
      final p = r.url.path;
      if (p.endsWith('/webs')) return http.Response(falla ? '{"message":"x"}' : jsonEncode(webs), falla ? 500 : 200, headers: {'content-type': 'application/json; charset=utf-8'});
      return http.Response(jsonEncode(p.endsWith('/me') ? {'user': {'name': 'Ana'}} : <String, dynamic>{}), 200, headers: {'content-type': 'application/json'});
    });
    await t.pumpWidget(MaterialApp(home: InicioScreen(key: UniqueKey(), go: (_) {})));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('todas las secciones, desde el botón de Inicio', (t) async {
    await pinta(t, falla: false);
    expect(find.text('Sugerencias'), findsNothing);
    await t.tap(find.byTooltip('Todas las webs'));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    for (final g in webs['groups'] as List) {
      for (final w in g['webs'] as List) {
        if (w['host'] != 'cinammon.net') expect(find.text('${w['name']}'), findsOneWidget, reason: '${w['name']}');
      }
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('sin la lista, Inicio sale igual', (t) async {
    await pinta(t, falla: true);
    expect(find.textContaining('Ana'), findsOneWidget);
    expect(find.text('Sugerencias'), findsNothing);
  });

  test('cada sección nueva abre su pantalla de la app', () {
    for (final u in ['sugerencias.cinammon.net', 'postulaciones.cinammon.net', 'panel.cinammon.net/dudas', 'panel.cinammon.net/pasaporte', 'panel.cinammon.net/ayuda', 'panel.cinammon.net/reportar-error']) {
      expect(pantallaDe(Uri.parse('https://$u')), isNotNull, reason: u);
    }
  });

  testWidgets('la C del menú del ordenador es la de la temporada', (t) async {
    t.view.physicalSize = const Size(1300, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      'temporada': jsonEncode({'key': 'autumn', 'primary': '#f59e0b', 'secondary': '#ea580c', 'app_icon': {'key': 'autumn', 'url': 'https://panel.cinammon.net/pwa/icons/app/autumn.png'}}),
    });
    Api.testing = true;
    Api.client = MockClient((r) async => http.Response(jsonEncode(r.url.path.endsWith('/me') ? {'user': {'name': 'Ana'}} : <String, dynamic>{}), 200, headers: {'content-type': 'application/json'}));
    await Season.i.loadCached();
    await t.pumpWidget(MaterialApp(home: Shell(onLogout: () {})));
    await t.pump();
    expect(find.byWidgetPredicate((w) => w is Image && w.image is NetworkImage && (w.image as NetworkImage).url.endsWith('/app/autumn.png')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  });
}
