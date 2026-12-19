// Idioma, país, estadísticas y comentarios (1.8.5). Lo más importante: a traducir solo van los textos fijos de la app.
import 'dart:convert';
import 'dart:io';

import 'package:cinammon/api.dart';
import 'package:cinammon/i18n.dart' as i;
import 'package:cinammon/main.dart' show Shell;
import 'package:cinammon/screens/comentarios.dart';
import 'package:cinammon/screens/inicio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response j(Object o, [int c = 200]) => http.Response.bytes(utf8.encode(jsonEncode(o)), c, headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  final webs = jsonDecode(File('test/webs.json').readAsStringSync());
  final pedidos = <String>[];
  final guardado = <Map>[];
  String? lang;
  var comentarios = <Map<String, dynamic>>[];
  var falla = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    pedidos.clear();
    guardado.clear();
    lang = null;
    falla = false;
    comentarios = [];
    Api.testing = true;
    await i.I18n.i.cambia('es');
    Api.client = MockClient.streaming((r, body) async {
      final raw = await body.toBytes();
      final p = r.url.path;
      http.Response x;
      if (p == '/api/i18n') {
        final t = ((jsonDecode(utf8.decode(raw)) as Map)['texts'] as List).cast<String>();
        pedidos.addAll(t);
        x = j({'t': {for (final s in t) s: 'EN $s'}});
      } else if (p.endsWith('/idioma') && r.method == 'POST') {
        final b = jsonDecode(utf8.decode(raw)) as Map;
        guardado.add(b);
        lang = b['lang'] as String? ?? lang;
        x = j({'lang': lang});
      } else if (p.endsWith('/idioma')) {
        x = j({'country': 'ES', 'lang': lang, 'countries': [{'code': 'ES', 'name': 'España', 'currency': 'EUR'}, {'code': 'MX', 'name': 'México', 'currency': 'MXN'}], 'langs': [{'code': 'es', 'name': 'Español', 'es': 'español'}, {'code': 'en', 'name': 'English', 'es': 'inglés'}], 'fijos': ['Comunidad', 'Sugerencias', 'Lo tuyo', 'Personas en Discord']});
      } else if (p.endsWith('/webs')) {
        x = j(webs as Object);
      } else if (p.endsWith('/estadisticas')) {
        x = j({'dias': 30, 'grupos': [{'titulo': 'Lo tuyo', 'datos': [{'icono': 'server', 'n': 4, 't': 'Servidores', 'sub': '3 encendidos', 'ir': 'servidores'}, {'icono': 'users', 'n': 1109, 't': 'Personas en Discord', 'sub': null, 'ir': null}], 'graficos': []}]});
      } else if (p.endsWith('/me')) {
        x = j({
          'user': {'name': 'Ana Soto'},
          'store': {'coins': 5, 'streak': 9, 'orders': [{'name': 'Servidor secreto de Ana', 'status': 'active'}]},
          'stats': {'mine': [{'key': 'servidores', 'n': 12, 'on': 3}, {'key': 'tickets', 'n': 1}], 'all': [{'key': 'miembros', 'n': 1109}]},
          'locale': {'country': 'ES', 'country_name': 'España', 'lang': lang, 'lang_name': lang == 'en' ? 'English' : 'Español'},
        });
      } else if (p.endsWith('/comentarios') && r.method == 'POST') {
        if (falla) {
          x = j({'message': 'Estás silenciado.'}, 422);
        } else {
          comentarios.add({'author': 'Ana', 'text': RegExp(r'name="message"\r\n(?:[^\r]*\r\n)*\r\n([\s\S]*?)\r\n--').firstMatch(utf8.decode(raw))![1], 'mine': true, 'images': []});
          x = j({'ok': true}, 201);
        }
      } else if (p.endsWith('/comentarios')) {
        x = j({'ok': true, 'messages': comentarios});
      } else {
        x = j({});
      }
      return http.StreamedResponse(Stream.value(x.bodyBytes), x.statusCode, headers: x.headers);
    });
  });

  Future<void> pasa(WidgetTester t, [int n = 10]) async {
    for (var k = 0; k < n; k++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  void vista(WidgetTester t, Size s) {
    t.view.physicalSize = s;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  testWidgets('estadísticas, y elegir idioma cambia los textos sin mandar datos de la persona', (t) async {
    vista(t, const Size(400, 4000));
    await t.pumpWidget(MaterialApp(home: InicioScreen(go: (_) {})));
    await pasa(t);
    expect(find.textContaining('3 encendidos'), findsOneWidget);
    expect(find.text('1.109'), findsOneWidget);
    expect(pedidos, isEmpty);
    await t.tap(find.text('Idioma'));
    await pasa(t);
    await t.enterText(find.byType(TextField), 'ingles');
    await pasa(t, 2);
    expect(find.text('Español'), findsOneWidget); // solo el del botón de detrás
    await t.tap(find.text('English'));
    await pasa(t, 15);
    expect(guardado, [{'lang': 'en'}]);
    expect(find.text('EN LO TUYO'), findsOneWidget);
    expect(find.textContaining('EN racha 9'), findsOneWidget);
    expect(find.text('EN Personas en Discord'), findsOneWidget);
    expect(pedidos.where((s) => s.contains('Ana') || s.contains('secreto')), isEmpty);
    expect(t.takeException(), isNull);
  });

  test('lo que escribe la gente no se traduce ni se manda', () async {
    await i.I18n.i.cambia('en');
    for (final s in ['hola de nuevo, soy Ana', 'Ana de Soto', 'mi clave es 1234', 'ven a casa el 5 de mayo', 'Pedro · Madrid', 'correo: ana@x.es']) {
      expect(i.tr(s), s);
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(pedidos.where((s) => RegExp('Ana|1234|Pedro|mayo').hasMatch(s)), isEmpty);
    await i.I18n.i.cambia('es');
  });

  testWidgets('escribir un comentario; si el servidor dice que no, no se pierde lo escrito', (t) async {
    vista(t, const Size(400, 800));
    await t.pumpWidget(const MaterialApp(home: ComentariosScreen(ruta: '/sugerencias/19', kicker: 'Sugerencia', titulo: 'Idea', texto: 'Texto')));
    await pasa(t, 3);
    expect(find.text('Todavía no hay comentarios. Escribe el primero.'), findsOneWidget);
    falla = true;
    await t.enterText(find.byType(TextField), 'Me gusta');
    await t.tap(find.byTooltip('Enviar'));
    await pasa(t, 4);
    expect(find.text('Estás silenciado.'), findsOneWidget);
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, 'Me gusta');
    falla = false;
    await t.tap(find.byTooltip('Enviar'));
    await pasa(t, 4);
    expect(comentarios.single['text'], 'Me gusta');
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(find.textContaining('Me gusta'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('menú del ordenador con las secciones por temas, que se pliegan', (t) async {
    vista(t, const Size(1300, 1600));
    await t.pumpWidget(MaterialApp(home: Shell(onLogout: () {})));
    await pasa(t);
    final menu = find.byType(ListView).first;
    Finder en(String s) => find.descendant(of: menu, matching: find.text(s));
    expect(en('Sugerencias'), findsOneWidget);
    await t.tap(en('COMUNIDAD'));
    await pasa(t, 2);
    expect(en('Sugerencias'), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  });
}
