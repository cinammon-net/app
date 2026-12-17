// Captura del chat de ticket con lo de Discord (2026-12-17). Datos de ejemplo, nadie real.
// flutter test test/captura_ticket_test.dart --update-goldens  → test/capturas/18-ticket-discord.png
import 'dart:convert';
import 'dart:io';

import 'package:cinammon/api.dart';
import 'package:cinammon/screens/tickets.dart';
import 'package:cinammon/ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'capturas_test.dart' show tema, fuentes;

String iso(Duration ago) => DateTime.now().subtract(ago).toUtc().toIso8601String();
const badge = 'https://cdn.discordapp.com/guild-tag-badges/1190032384096206909/ec848f500637a15293cab8b0090a9e25.png?size=24';
const av = 'https://cdn.discordapp.com/embed/avatars/';

Map<String, dynamic> ticket() => {
  'ticket': {'id': 77, 'subject': 'Lavalink variables', 'status': 'pending', 'category_label': 'Otra consulta', 'user': 'Lucía', 'message': '', 'created_at': iso(const Duration(minutes: 40))},
  'messages': [
    {'id': 1, 'mine': false, 'client': true, 'author': 'Lucía', 'text': '<@200000000000000002> help', 'images': [], 'at': iso(const Duration(minutes: 39)),
      'dc': {'name': 'LUCÍA', 'avatar': '${av}2.png', 'tag': 'CINA', 'badge': badge, 'c1': '#f77f9e'}},
    {'id': 2, 'mine': true, 'client': false, 'author': 'Tú', 'text': 'Que fue', 'images': [], 'at': iso(const Duration(minutes: 38)),
      'dc': {'name': 'Álex', 'avatar': '${av}4.png', 'tag': 'CINA', 'badge': badge, 'c1': '#ffb641', 'role': 'CEO', 'role_color': '#ffb641'}},
    {'id': 3, 'mine': false, 'client': true, 'author': 'Lucía', 'text': 'necesito esto\nLAVALINK_HOST=\nLAVALINK_PORT=25589\nLAVALINK_PASSWORD=\nLAVALINK_SECURE=false\n\nla clave ya la tengo yo xd pero necesito que poner en lavalink host <@200000000000000002>', 'images': [], 'at': iso(const Duration(minutes: 36)),
      'dc': {'name': 'LUCÍA', 'avatar': '${av}2.png', 'tag': 'CINA', 'badge': badge, 'c1': '#f77f9e'}, 'reactions': [{'e': '👍', 'n': 1}]},
    {'id': 4, 'mine': true, 'client': false, 'author': 'Tú', 'text': 'En LAVALINK_HOST pon el nombre de tu servidor Lavalink:\n```\nLAVALINK_HOST=lucia-50ae.cinammon.net\nLAVALINK_PORT=25589\nLAVALINK_PASSWORD=(la que ya tienes)\nLAVALINK_SECURE=false\n```\nGuarda el .env y reinicia el bot. Si al arrancar sale «Nodo conectado», ya está.', 'images': [], 'at': iso(const Duration(minutes: 30)),
      'dc': {'name': 'Álex', 'avatar': '${av}4.png', 'tag': 'CINA', 'badge': badge, 'c1': '#ffb641', 'role': 'CEO', 'role_color': '#ffb641'}},
  ],
  'discord': {
    'owner': {'name': 'LUCÍA', 'avatar': '${av}2.png', 'tag': 'CINA', 'badge': badge, 'c1': '#f77f9e'},
    'names': {'200000000000000001': 'LUCÍA', '200000000000000002': 'Álex'},
    'mentions': {'200000000000000001': {'c1': '#f77f9e'}, '200000000000000002': {'c1': '#ffb641'}},
    'roles': {'300000000000000001': {'n': 'Co-Owner', 'c1': '#ff9c28'}, '300000000000000002': {'n': 'CEO', 'c1': '#ffb641'}},
    'bot': {
      'profile': {'name': 'Cinammon', 'avatar': '${av}0.png', 'c1': '#ffaf38', 'c2': '#ffa161', 'role': 'Bot Cinammon', 'role_color': '#ffaf38'},
      'messages': [
        {'at': iso(const Duration(minutes: 40)), 'text': '-# Ticket #77 · Otra consulta · Esperando tu respuesta\n## Lavalink variables\nAbierto por <@200000000000000001>', 'links': [{'label': 'Ver en el panel', 'url': 'https://tickets.cinammon.net/77'}], 'images': [], 'reactions': []},
        {'at': iso(const Duration(minutes: 40)), 'text': '<@&300000000000000001> <@&300000000000000002> nuevo ticket **VIP** para **Atención al cliente** (nivel Dirección): Otra consulta.', 'links': [], 'images': [], 'reactions': []},
      ],
    },
  },
};

void main() {
  testWidgets('ticket-discord', (t) async {
    SharedPreferences.setMockInitialValues({});
    Api.testing = true;
    Api.client = MockClient((req) async => http.Response.bytes(utf8.encode(jsonEncode(ticket())), 200, headers: {'content-type': 'application/json'}));
    HttpOverrides.global = null; // fotos de verdad del CDN de Discord
    await t.runAsync(() async {
      await fuentes();
      await Api.i.load();
    });
    C.pink = const Color(0xFFF59E0B);
    C.purple = const Color(0xFFEA580C);
    t.view.physicalSize = const Size(1080, 2600);
    t.view.devicePixelRatio = 3;
    await t.runAsync(() async {
      await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: tema(), home: const TicketChat(id: 77, subject: 'Lavalink variables', staff: true)));
      await Future<void>.delayed(const Duration(seconds: 2));
      await t.pump();
      await Future<void>.delayed(const Duration(seconds: 4));
    });
    await t.pump(const Duration(milliseconds: 500));
    await t.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        final img = e.widget as Image;
        await precacheImage(img.image, e);
      }
    });
    await t.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('capturas/18-ticket-discord.png'));
  });
}
