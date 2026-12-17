// Capturas de las secciones del servidor en la app (2026-12-17). Datos de ejemplo, nadie real.
// flutter test test/captura_secciones_test.dart --update-goldens  → test/capturas/19-…png
import 'dart:convert';

import 'package:cinammon/api.dart';
import 'package:cinammon/screens/secciones.dart';
import 'package:cinammon/screens/secciones2.dart';
import 'package:cinammon/screens/secciones3.dart';
import 'package:cinammon/ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'capturas_test.dart' show tema, fuentes;

String iso(Duration d) => DateTime.now().add(d).toIso8601String();

Map<String, dynamic> datos(String path) {
  if (path.endsWith('/bot/info')) return {'bot': true, 'discord': true};
  if (path.endsWith('/lavalink')) {
    return {
      'lavalink': true,
      'datos': {'host': 'musica-7c1e.cinammon.net', 'port': 25575, 'password': 'ejemplo-clave-1234', 'secure': false},
      'bots': [
        {'id': 1, 'name': 'Mi bot de música'},
      ],
    };
  }
  if (path.endsWith('/errores')) {
    return {
      'errores': [
        {
          'id': 1,
          'titulo': 'No conecta con la base de datos',
          'que': 'El servidor intenta conectarse a otra máquina (base de datos, Lavalink…) y no le contesta.',
          'como': '1. Revisa la dirección, el puerto, el usuario y la contraseña.\n2. Comprueba que la otra máquina está encendida.',
          'ejemplo': '[MUSIC] Error en el nodo: connect ECONNREFUSED 10.0.0.5:2333',
          'veces': 7,
          'hoy': 7,
          'ultima': DateTime.now().millisecondsSinceEpoch ~/ 1000 - 600,
        },
      ],
    };
  }
  if (path.endsWith('/admin')) return {};
  if (path.endsWith('/menu')) return {'players': true, 'addons': 'plugins', 'errores': 1, 'admin': false};
  if (path.endsWith('/players/online')) return {'reachable': true, 'online': 2, 'max': 20, 'version': 'Paper 1.21', 'players': [{'name': 'Leo_mc'}, {'name': 'Aitana22'}]};
  if (path.endsWith('/addons/list')) {
    Map<String, dynamic> a(String n, String v, int kb, bool on) => {'file': '$n.jar', 'name': n, 'version': v, 'size': kb * 1024, 'enabled': on};
    return {'kind': 'plugins', 'folders': {'plugins': [a('EssentialsX', '2.21.0', 1180, true), a('LuckPerms', '5.4.141', 1420, true), a('WorldEdit', '7.3.8', 2950, true), a('Vault', '1.7.3', 48, false)]}};
  }
  if (path.endsWith('/tareas/lista')) {
    return {
      'schedules': [
        {
          'id': 1,
          'name': 'Reiniciar cada día a las 5:00',
          'cron': {'minute': '0', 'hour': '5', 'day_of_month': '*', 'month': '*', 'day_of_week': '*'},
          'expression': '0 5 * * *',
          'is_active': true,
          'next_run_at': iso(const Duration(hours: 6)),
          'last_run_at': iso(const Duration(hours: -18)),
          'last_result': 'ok',
          'tasks': [
            {'action': 'command', 'payload': 'say Reinicio en 1 minuto', 'time_offset': 0},
            {'action': 'power', 'payload': 'restart', 'time_offset': 60},
          ],
        },
        {
          'id': 2,
          'name': 'Copia cada noche a las 4:00',
          'cron': {'minute': '0', 'hour': '4', 'day_of_month': '*', 'month': '*', 'day_of_week': '*'},
          'expression': '0 4 * * *',
          'is_active': false,
          'tasks': [
            {'action': 'backup', 'payload': '', 'time_offset': 0},
          ],
        },
      ],
    };
  }
  return {};
}

Future<void> foto(WidgetTester t, Widget w, String file) async {
  t.view.physicalSize = const Size(1080, 2200);
  t.view.devicePixelRatio = 3;
  await t.runAsync(() async {
    await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: tema(), home: w));
    await Future<void>.delayed(const Duration(milliseconds: 800));
  });
  await t.pump(const Duration(milliseconds: 600));
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('capturas/$file'));
}

void main() {
  final server = {'id': 9, 'name': 'Mi servidor', 'web': 'https://panel.cinammon.net/servers/9'};

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Api.testing = true;
    Api.client = MockClient((req) async => http.Response.bytes(utf8.encode(jsonEncode(datos(req.url.path))), 200, headers: {'content-type': 'application/json'}));
  });

  testWidgets('menú', (t) async {
    await t.runAsync(() async {
      await fuentes();
      await Api.i.load();
    });
    await foto(t, Scaffold(appBar: AppBar(title: const Text('Mi servidor')), body: SeccionesServidor(server: server)), '19-secciones-menu.png');
  });
  testWidgets('tareas', (t) async {
    await t.runAsync(fuentes);
    await foto(t, TareasSeccion(server: server), '20-secciones-tareas.png');
  });
  testWidgets('errores', (t) async {
    await t.runAsync(fuentes);
    await foto(t, ErroresSeccion(server: server), '21-secciones-errores.png');
  });
  testWidgets('lavalink', (t) async {
    await t.runAsync(fuentes);
    await foto(t, LavalinkSeccion(server: server), '22-secciones-lavalink.png');
  });
  testWidgets('jugadores', (t) async {
    await t.runAsync(fuentes);
    await foto(t, JugadoresSeccion(server: server), '23-secciones-jugadores.png');
  });
  testWidgets('plugins', (t) async {
    await t.runAsync(fuentes);
    await foto(t, AddonsSeccion(server: server, kind: 'plugins'), '24-secciones-plugins.png');
  });
}
