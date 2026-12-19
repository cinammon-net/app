// En Webs, el botón de un bot entra a su sección aunque el bot esté en varios de tus servidores.
import 'dart:convert';
import 'dart:io';

import 'package:cinammon/api.dart';
import 'package:cinammon/screens/bots.dart';
import 'package:cinammon/ui.dart';
import 'package:cinammon/web.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('bot desde Webs', (t) async {
    t.view.physicalSize = const Size(1200, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    Api.testing = true;
    nativeFor = (u) => u.host == 'bot.cinammon.net' && u.path.length < 2 ? const BotsScreen() : null;
    Api.client = MockClient((r) async {
      final p = r.url.path;
      final b = p.endsWith('/webs')
          ? jsonDecode(File('test/webs.json').readAsStringSync())
          : p.endsWith('/bot/servidores')
          ? {
              'servers': [for (var i = 0; i < 9; i++) {'id': '$i', 'name': 'Servidor $i', 'members': 5}],
              'totales': {'bot': 14, 'musica': 4},
              'otros': [{'id': '99', 'name': 'Servidor ajeno', 'members': 8}],
              'presence': {for (var i = 0; i < 9; i++) '$i': {'bot': true, 'musica': i < 1}},
            }
          : {'stats': {'total': 1200, 'guilds': 14, 'members': 4551}, 'bots': [], 'invites': {}, 'mods': []};
      return http.Response(jsonEncode(b), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    });
    await t.pumpWidget(const MaterialApp(home: WebsScreen()));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    await t.tap(find.text('En 14 · 9 tuyos'));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.byType(BotsScreen), findsOneWidget);
    expect(find.text('Bots de Cinammon'), findsOneWidget);
    expect(find.text('Servidor 0'), findsNothing);
    await t.tap(find.text('Tus servidores'));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('servidores en total'), findsOneWidget);
    expect(find.text('puedes entrar'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Servidor ajeno'), 200, scrollable: find.byType(Scrollable).last);
    await t.tap(find.text('Servidor ajeno'));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(ServidorBotScreen), findsNothing); // con candado: no se abre
    expect(t.takeException(), isNull);
  });
}
