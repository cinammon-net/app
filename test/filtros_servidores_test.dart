// Filtros de Servidores (buscador, estado, tipo y carpeta) y cara propia de cada servidor.
import 'dart:convert';

import 'package:cinammon/api.dart';
import 'package:cinammon/screens/servidores.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:cinammon/i18n.dart' show Text;
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:shared_preferences/shared_preferences.dart';

const png = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

Map<String, dynamic> srv(int id, String n, String st, String cat, {int? folder, Object? look}) => {
  'id': id,
  'name': n,
  'status': st,
  'game': 'Juego',
  'plan': 'Gratis',
  'category': cat,
  'mine': true,
  'folder': folder,
  'look': look,
};

void main() {
  testWidgets('filtros y cara de los servidores', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    Api.testing = true;
    final looks = <String>[];
    Api.client = MockClient((r) async {
      final p = r.url.path;
      if (p.endsWith('/look')) looks.add(p);
      final b = p.endsWith('/usage')
          ? {'state': 'running'}
          : p.endsWith('/look')
          ? {
              'look': {'bot': 'Canelita', 'icon': null, 'banner': null},
            }
          : {
              'folders': [
                {'id': 5, 'name': 'Amigos', 'color': '#ff0000'},
              ],
              'servers': [
                srv(1, 'Survival', 'online', 'minecraft', folder: 5, look: {'icon': 'data:image/png;base64,$png'}),
                srv(2, 'Mi bot', 'offline', 'generic'),
                srv(3, 'Palmundo', 'online', 'games', look: []),
              ],
            };
      return http.Response(jsonEncode(b), 200, headers: {'content-type': 'application/json'});
    });
    Future<void> espera() async {
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
    }

    void ven(List<String> si) {
      for (final n in ['Survival', 'Mi bot', 'Palmundo']) {
        expect(find.text(n), si.contains(n) ? findsOneWidget : findsNothing, reason: n);
      }
    }

    Finder chip(String x) => find.widgetWithText(ChoiceChip, x);
    Future<void> toca(String x) async {
      await t.tap(find.byWidgetPredicate((w) => w is ChoiceChip && (w.label as Text).textSpan!.toPlainText().startsWith(x)));
      await espera();
    }

    await t.pumpWidget(const MaterialApp(home: ServidoresScreen()));
    await espera();
    ven(['Survival', 'Mi bot', 'Palmundo']);
    expect(looks.length, 1); // solo se pregunta por el que aún no se sabe
    expect(find.textContaining('Canelita'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage), findsOneWidget);
    expect(chip('Webs'), findsNothing);

    await toca('Encendidos');
    ven(['Survival', 'Palmundo']);
    await toca('Todos');
    await toca('Bots');
    ven(['Mi bot']); // un servidor genérico cuenta como bot, como en la web
    await toca('Bots');
    await toca('Amigos');
    ven(['Survival']);
    await toca('Sin carpeta');
    ven(['Mi bot', 'Palmundo']);
    await toca('Sin carpeta');
    await t.enterText(find.byType(TextField), 'canelita'); // también por el nombre del bot
    await espera();
    ven(['Mi bot']);
    await toca('Encendidos');
    ven([]);
    await t.tap(find.text('Quitar filtros'));
    await espera();
    ven(['Survival', 'Mi bot', 'Palmundo']);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  });

  testWidgets('míos, de otros y compartidos conmigo', (t) async {
    t.view.physicalSize = const Size(400, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    Api.testing = true;
    final pedidos = <String?>[];
    Api.client = MockClient((r) async {
      final p = r.url.path;
      if (p.endsWith('/servers')) pedidos.add(r.url.queryParameters['scope']);
      final b = p.endsWith('/usage')
          ? {'state': 'running'}
          : {
              'staff': true,
              'folders': [],
              'servers': r.url.queryParameters['scope'] == 'others'
                  ? [
                      {...srv(9, 'Ajeno', 'online', 'games', look: []), 'mine': false, 'owner': 'Ana'},
                    ]
                  : [
                      srv(1, 'Propio', 'online', 'games', look: []),
                      {...srv(2, 'Prestado', 'online', 'games', look: []), 'mine': false, 'owner': 'Ana'},
                    ],
            };
      return http.Response(jsonEncode(b), 200, headers: {'content-type': 'application/json'});
    });
    Future<void> toca(Finder f) async {
      if (f.evaluate().isNotEmpty) await t.tap(f);
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
    }

    Finder chip(String x) => find.byWidgetPredicate((w) => w is ChoiceChip && (w.label as Text).textSpan!.toPlainText().startsWith(x));
    await t.pumpWidget(const MaterialApp(home: ServidoresScreen()));
    await toca(find.text('nada'));
    await toca(chip('Solo míos'));
    expect(find.text('Propio'), findsOneWidget);
    expect(find.text('Prestado'), findsNothing);
    await toca(chip('Compartidos conmigo'));
    expect(find.text('Propio'), findsNothing);
    expect(find.text('Prestado'), findsOneWidget);
    await toca(find.text('De otros'));
    expect(pedidos, ['mine', 'others']);
    expect(find.text('Ajeno'), findsOneWidget);
    expect(chip('Solo míos'), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  });
}
