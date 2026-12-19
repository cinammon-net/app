// Capturas de las pantallas con datos de ejemplo (sin datos reales de nadie).
// flutter test test/capturas_test.dart --update-goldens  → test/capturas/*.png
import 'dart:convert';
import 'dart:io';

import 'package:cinammon/adornos.dart';
import 'package:cinammon/api.dart';
import 'package:cinammon/screens/radio.dart';
import 'package:cinammon/screens/calculadora.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cinammon/avisos.dart';
import 'package:cinammon/main.dart';
import 'package:cinammon/screens/ayuda.dart';
import 'package:cinammon/screens/alta.dart';
import 'package:cinammon/screens/herramientas.dart';
import 'package:cinammon/screens/bots.dart';
import 'package:cinammon/screens/bots_otros.dart';
import 'package:cinammon/screens/comandos_propios.dart';
import 'package:cinammon/screens/plantillas.dart';
import 'package:cinammon/screens/economia.dart';
import 'package:cinammon/screens/gestion.dart';
import 'package:cinammon/screens/dudas.dart';
import 'package:cinammon/screens/partners.dart';
import 'package:cinammon/screens/promo.dart';
import 'package:cinammon/screens/social.dart';
import 'package:cinammon/screens/participa.dart';
import 'package:cinammon/screens/comentarios.dart';
import 'package:cinammon/screens/pagar.dart';
import 'package:cinammon/screens/ajustes.dart';
import 'package:cinammon/screens/login.dart';
import 'package:cinammon/season.dart';
import 'package:cinammon/screens/servidores.dart';
import 'package:cinammon/screens/tickets.dart';
import 'package:cinammon/screens/tienda.dart';
import 'package:cinammon/screens/apidocs.dart';
import 'package:cinammon/screens/tiendas_extra.dart';
import 'package:cinammon/screens/bots_extra.dart';
import 'package:cinammon/ui.dart';
import 'package:cinammon/web.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

String iso(Duration ago) => DateTime.now().subtract(ago).toUtc().toIso8601String();

bool staff = false;

final eco = jsonDecode(File('test/eco.json').readAsStringSync()) as Map<String, dynamic>;

final partners = jsonDecode(File('test/partners.json').readAsStringSync()) as Map<String, dynamic>;

final promo = jsonDecode(File('test/promo.json').readAsStringSync()) as Map<String, dynamic>;

final tiendaJ = jsonDecode(File('test/tienda.json').readAsStringSync()) as Map<String, dynamic>;

final social = jsonDecode(File('test/social.json').readAsStringSync()) as Map<String, dynamic>;

final botsJ = jsonDecode(File('test/datos/bots.json').readAsStringSync()) as Map<String, dynamic>;

final ayudaJ = jsonDecode(File('test/datos/ayuda.json').readAsStringSync()) as Map<String, dynamic>;

final herrJ = jsonDecode(File('test/datos/herramientas.json').readAsStringSync()) as Map<String, dynamic>;
final eco180 = jsonDecode(File('test/datos/eco180.json').readAsStringSync()) as Map<String, dynamic>;
final extraJ = jsonDecode(File('test/datos/extra160.json').readAsStringSync()) as Map<String, dynamic>;

Map<String, dynamic> datos(String path) {
  final sp = path.split('?').first;
  if (botsJ.containsKey(Uri.decodeComponent(path))) return botsJ[Uri.decodeComponent(path)] as Map<String, dynamic>;
  if (ayudaJ.containsKey(Uri.decodeComponent(sp))) return ayudaJ[Uri.decodeComponent(sp)] as Map<String, dynamic>;
  if (herrJ.containsKey(sp)) return herrJ[sp] as Map<String, dynamic>;
  if (extraJ.containsKey(sp)) return extraJ[sp] as Map<String, dynamic>;
  const soc = {'/ranking': 'ranking', '/boosters': 'boosters', '/amigos-de-cinammon': 'amigos', '/etiqueta': 'etiqueta', '/invitaciones': 'invitaciones', '/sugerencias': 'sugerencias', '/resenas': 'resenas', '/postulaciones': 'postulaciones', '/rincon': 'rincon'};
  if (soc.containsKey(sp)) return social[soc[sp]] as Map<String, dynamic>;
  if (sp.endsWith('/comentarios')) {
    return {
      'ok': true,
      'messages': [
        {'mine': false, 'team': false, 'author': 'Marcos', 'text': 'Me vendría genial, cada vez que subo archivos tengo que entrar otra vez.', 'images': <String>[], 'at': iso(const Duration(hours: 5))},
        {'mine': false, 'team': true, 'author': 'Nini', 'text': 'Lo estamos mirando. ¿Con 24 horas os bastaría?', 'images': <String>[], 'at': iso(const Duration(hours: 1))},
        {'mine': true, 'team': false, 'author': 'Lucía', 'text': 'Sí, con un día entero perfecto.', 'images': <String>[], 'at': iso(const Duration(minutes: 3))},
      ],
    };
  }
  if (sp == '/webs') return jsonDecode(File('test/webs.json').readAsStringSync()) as Map<String, dynamic>;
  if (sp == '/admin/reports/fallos/7/chat') {
    return {
      'where': 'discord',
      'messages': [
        {'mine': false, 'author': 'Lucía', 'text': 'Qué pasa: al darle a «Liberar» en /mascota sale «Algo ha fallado».', 'images': <String>[], 'at': iso(const Duration(hours: 5))},
        {'mine': false, 'bot': true, 'author': 'Cinammon', 'text': 'En revisión\nGracias por avisar, el equipo ya lo está mirando.', 'images': <String>[], 'at': iso(const Duration(hours: 4))},
        {'mine': true, 'author': 'Nini', 'text': 'Ya lo hemos encontrado: el botón fallaba al preguntar por tu mascota. Prueba ahora y nos dices.', 'images': <String>[], 'at': iso(const Duration(minutes: 20))},
        {'mine': false, 'author': 'Lucía', 'text': '¡Ya funciona, gracias!', 'images': <String>[], 'at': iso(const Duration(minutes: 3))},
      ],
    };
  }
  if (path == '/tienda/cinetas') return tiendaJ['cinetas'] as Map<String, dynamic>;
  if (path == '/tienda/compras') return tiendaJ['compras'] as Map<String, dynamic>;
  if (path.startsWith('/tienda/facturas/')) return tiendaJ['factura'] as Map<String, dynamic>;
  if (path == '/cuenta') return tiendaJ['cuenta'] as Map<String, dynamic>;
  if (path == '/publicidad') return promo['publicidad'] as Map<String, dynamic>;
  if (path.startsWith('/publicidad/')) return promo['anuncio'] as Map<String, dynamic>;
  if (path == '/patrocinio') return promo['patrocinio'] as Map<String, dynamic>;
  if (path.startsWith('/patrocinio/')) return promo['patrocinado'] as Map<String, dynamic>;
  if (path == '/partners') return partners['partners'] as Map<String, dynamic>;
  if (path.startsWith('/partners/mia')) return partners['mia'] as Map<String, dynamic>;
  if (path.startsWith('/dudas')) return partners['dudas'] as Map<String, dynamic>;
  if (eco180.containsKey(Uri.decodeComponent(path))) return eco180[Uri.decodeComponent(path)] as Map<String, dynamic>;
  if (path == '/eco') return eco['eco'] as Map<String, dynamic>;
  if (path == '/eco/torre') return eco['torre'] as Map<String, dynamic>;
  if (path == '/eco/tienda') return eco['tienda'] as Map<String, dynamic>;
  if (path == '/eco/ranking') return eco['ranking'] as Map<String, dynamic>;
  if (path == '/eco/recolectar') return eco['recolectar'] as Map<String, dynamic>;
  if (path == '/admin' && staff) {
    return {'role': 'Owner', 'sections': ['pedidos', 'usuarios', 'tickets', 'reportes', 'estado', 'staff', 'equipo'], 'counts': {'pedidos': 2, 'tickets': 3, 'usuarios': 98, 'reportes': 1, 'estado': 18, 'staff': 1}};
  }
  if (path.startsWith('/admin/payments')) {
    return {
      'awaiting': [
        {'id': 30, 'number': 'CIN-202612-0031', 'amount': 4.99, 'status': 'awaiting', 'concept': 'Servidor Iron · mensual', 'user': {'name': 'Marcos'}, 'payer_note': 'Pagado por Bizum a las 18:02', 'reference': 'BZ-55812', 'has_proof': true, 'updated_at': iso(const Duration(hours: 2))},
        {'id': 31, 'number': 'CIN-202612-0032', 'amount': 12.0, 'status': 'awaiting', 'concept': 'Dominio cinamon.es', 'user': {'name': 'Sara'}, 'payer_note': null, 'reference': null, 'has_proof': false, 'updated_at': iso(const Duration(hours: 5))},
      ],
      'unpaid': [
        {'id': 17, 'number': 'CIN-202612-0002', 'amount': 44.99, 'status': 'pending', 'concept': 'Rango Synthwave', 'user': {'name': 'Lucía'}, 'created_at': iso(const Duration(days: 1))},
      ],
      'recent': [
        {'id': 12, 'number': 'CIN-202612-0010', 'amount': 3.99, 'status': 'paid', 'concept': 'Servidor Iron · mensual', 'user': {'name': 'Leo'}, 'updated_at': iso(const Duration(days: 2))},
      ],
    };
  }
  if (path.startsWith('/admin/tickets')) {
    return {
      'tickets': [
        {'id': 41, 'subject': 'No arranca mi servidor', 'status': 'open', 'category_label': 'Servidores', 'level': 1, 'user': 'Marcos', 'messages': 4, 'updated_at': iso(const Duration(minutes: 12))},
        {'id': 39, 'subject': 'Cambiar de plan', 'status': 'open', 'category_label': 'Pagos', 'level': 2, 'user': 'Sara', 'messages': 2, 'updated_at': iso(const Duration(hours: 1))},
        {'id': 36, 'subject': 'Plugins no cargan', 'status': 'pending', 'category_label': 'Servidores', 'level': 1, 'user': 'Leo', 'messages': 7, 'updated_at': iso(const Duration(hours: 6))},
      ],
      'counts': {'open': 2, 'pending': 1},
    };
  }
  if (path.startsWith('/admin/status')) {
    return {
      'nodes': [
        {'id': 1, 'name': 'Nodo Cinammon 1', 'online': true, 'latency': 23.6, 'servers': 24, 'running': 18, 'maintenance': false, 'version': '1.0.4'},
      ],
      'services': [{'name': 'Base de datos', 'ok': true}, {'name': 'Caché', 'ok': true}],
      'servers': {'total': 24, 'running': 18},
      'vps': {'load': [1.2, 0.9, 0.8], 'cpus': 9, 'mem_total': 32 * 1073741824, 'mem_used': 14 * 1073741824, 'disk_total': 160 * 1073741824, 'disk_used': 71 * 1073741824, 'uptime': 1209600},
    };
  }
  if (path.contains('radios-mundo')) return jsonDecode(File('test/radios.json').readAsStringSync()) as Map<String, dynamic>;
  if (path.startsWith('/estadisticas')) return jsonDecode(File('test/estadisticas.json').readAsStringSync()) as Map<String, dynamic>;
  if (path.startsWith('/me')) {
    return {
      'locale': {'country': null, 'country_name': 'España', 'lang': null, 'lang_name': 'Español'},
      'stats': {
        'mine': [{'key': 'servidores', 'n': 2, 'on': 2}, {'key': 'tickets', 'n': 1}, {'key': 'ideas', 'n': 3}, {'key': 'dias', 'n': 47}],
        'all': [{'key': 'miembros', 'n': 109}, {'key': 'conectados', 'n': 24}, {'key': 'ideas', 'n': 26}, {'key': 'hechas', 'n': 23}],
      },
      'user': {
        'id': 12, 'name': 'Lucía', 'email': 'lucia@ejemplo.com', 'avatar': null, 'discord_linked': true,
        'roles': ['Cliente Cinammon', 'Partner Cinammon', 'Coleccionista'], 'staff': false, 'two_factor': true,
        'web': {'panel': 'https://panel.cinammon.net', 'carnet': '', 'settings': ''},
      },
      'store': {
        'coins': 2480, 'streak': 9,
        'referral': {'url': 'https://billing.cinammon.net/r/lucia', 'invited': 4, 'active': 2},
        'orders': [
          {'id': 1, 'name': 'Survival con amigos', 'status': 'active', 'renews_at': DateTime.now().add(const Duration(days: 3)).toIso8601String(), 'free': false},
          {'id': 2, 'name': 'Bot de mi Discord', 'status': 'active', 'renews_at': DateTime.now().add(const Duration(days: 24)).toIso8601String(), 'free': false},
          {'id': 3, 'name': 'Servidor gratis', 'status': 'active', 'renews_at': null, 'free': true},
        ],
      },
      'eco': {'cartera': 840, 'camara': 3200, 'nivel': 6, 'racha': 4, 'piso': 40, 'puesto': 18, 'url': 'https://economia.cinammon.net'},
      'changelog': {
        'version': 'v2.12.0', 'title': 'Apelaciones, verificación y mascotas que viajan',
        'changes': ['Apelaciones en apelar.cinammon.net', 'Verificación al entrar con Cinammon Security', 'Tus mascotas traen regalos de sus viajes'],
        'url': 'https://changelog.cinammon.net',
      },
    };
  }
  if (path.startsWith('/notifications')) {
    return {
      'items': [
        {'id': 'tm1', 'kind': 'ticket', 'title': 'Respuesta en «No arranca mi servidor»', 'body': 'Ya lo hemos revisado: faltaba memoria. Prueba ahora.', 'at': iso(const Duration(minutes: 12)), 'ticket_id': 41},
        {'id': 'rn1', 'kind': 'renewal', 'title': 'Renovación de Survival con amigos', 'body': 'Vence en 3 días.', 'at': iso(const Duration(hours: 5))},
        {'id': 'mt1', 'kind': 'maintenance', 'title': 'Mantenimiento programado', 'body': 'Mejoras en el nodo de Miami. Unos 10 minutos.', 'at': iso(const Duration(hours: 20))},
      ],
    };
  }
  if (path.startsWith('/plans')) {
    Map<String, dynamic> plan(int id, String n, int ram, int cpu, int disk, double price, {bool pop = false}) => {
          'id': id, 'name': n, 'ram_mb': ram, 'cpu_pct': cpu, 'storage_gb': disk, 'price': price, 'coin_cost': null, 'popular': pop,
          'features': ['Java y Bedrock', 'Instalador de modpacks', 'Backups automáticos', 'Protección DDoS', 'Soporte 24/7'],
        };
    return {
      'plans': {
        'categories': [
          {'key': 'minecraft', 'title': 'Minecraft', 'tagline': 'Servidores de Minecraft con modpacks en un clic y backups automáticos.', 'plans': [
            plan(1, 'Coal', 2048, 100, 10, 1.99), plan(2, 'Iron', 4096, 150, 20, 3.99, pop: true), plan(3, 'Gold', 6144, 200, 30, 5.99), plan(4, 'Diamond', 8192, 300, 50, 7.99), plan(5, 'Netherite', 12288, 400, 80, 11.99),
          ]},
          {'key': 'survival', 'title': 'Survival', 'plans': []},
          {'key': 'bots', 'title': 'Bots', 'plans': []},
          {'key': 'ranks', 'title': 'Rangos VIP', 'plans': []},
        ],
      },
    };
  }
  if (path.startsWith('/quote')) {
    return {
      'plan': {'id': 2, 'name': 'Iron', 'rank': false},
      'cycles': [
        {'key': 'monthly', 'label': 'Mensual', 'base': 3.99, 'price': 3.59, 'discount': 10, 'reason': 'Partners Cinammon'},
        {'key': 'quarterly', 'label': 'Trimestral', 'base': 11.37, 'price': 10.23, 'discount': 10, 'reason': 'Partners Cinammon'},
        {'key': 'yearly', 'label': 'Anual', 'base': 38.30, 'price': 34.47, 'discount': 10, 'reason': 'Partners Cinammon'},
      ],
      'egg_choices': [],
      'store_blocked': false,
    };
  }
  if (path.startsWith('/coins')) {
    return {
      'coins': 2480,
      'items': [
        {'id': 1, 'amount': 50, 'reason': 'checkin', 'detail': null, 'at': iso(const Duration(hours: 3))},
        {'id': 2, 'amount': 1000, 'reason': 'discord_bonus', 'detail': 'Por añadir el bot a tu servidor', 'at': iso(const Duration(days: 1))},
        {'id': 3, 'amount': -600, 'reason': 'renewal', 'detail': 'Renovación de Servidor gratis', 'at': iso(const Duration(days: 4))},
        {'id': 4, 'amount': 200, 'reason': 'referral', 'detail': 'Tu amigo creó su cuenta', 'at': iso(const Duration(days: 6))},
      ],
    };
  }
  if (path.startsWith('/servers?')) {
    return {
      'scope': 'mine', 'staff': false, 'lock': {'active': false, 'unlocked': false},
      'folders': [{'id': 1, 'name': 'Amigos', 'color': '#e0559a', 'parent_id': null}],
      'servers': [
        {'id': 7, 'name': 'Survival con amigos', 'folder': 1, 'look': {}, 'banner': 'https://panel.cinammon.net/storage/server-defaults/minecraft.webp?v=1', 'status': 'online', 'installed': true, 'game': 'Paper', 'category': 'minecraft', 'icon': 'https://panel.cinammon.net/api/egg-icons/bea22443-441c-41c1-a837-7a8895c23792', 'plan': 'De pago', 'address': 'survival-7a2c.cinammon.net', 'mine': true, 'owner': 'Lucía', 'limits': {'cpu': 150, 'memory': 4096, 'disk': 20480}, 'node': 'Nodo Cinammon 1', 'web': 'https://panel.cinammon.net/servers/7/console'},
        {'id': 9, 'name': 'Bot de mi Discord', 'folder': null, 'look': {'bot': 'Canelita', 'icon': 'https://panel.cinammon.net/api/egg-icons/1da1a5da-12b7-4c31-ad8a-d15f48757a5a', 'banner': 'https://panel.cinammon.net/storage/server-defaults/bot.webp?v=1'}, 'banner': null, 'status': 'offline', 'installed': true, 'game': 'node.js generic', 'category': 'bots', 'icon': null, 'plan': 'Gratis', 'address': null, 'mine': true, 'owner': 'Lucía', 'limits': {'cpu': 50, 'memory': 512, 'disk': 2048}, 'web': 'https://panel.cinammon.net/servers/9/console'},
      ],
    };
  }
  if (RegExp(r'^/servers/\d+/usage$').hasMatch(path)) {
    return path.contains('/7/')
        ? {'state': 'running', 'players': {'online': 3, 'max': 20}, 'utilization': {'cpu_absolute': 37.5, 'memory_bytes': 2147483648, 'disk_bytes': 6442450944, 'uptime': 3600}}
        : {'state': 'offline', 'utilization': null};
  }
  if (path.startsWith('/servers/7/runtime')) {
    return {'state': 'running', 'installed': true, 'eula_accepted': true, 'bot_status': null,
      'utilization': {'cpu_absolute': 37.5, 'memory_bytes': 2147483648, 'disk_bytes': 6442450944, 'uptime': 5400000},
      'logs': '\x1B[33mcinammon@survival ~ \x1B[0mServer marked as starting...\n[12:00:01] [Server thread/INFO]: \x1B[32mStarting minecraft server version 1.21.4\x1B[0m\n[12:00:02] [Server thread/\x1B[93mWARN\x1B[0m]: \x1B[93mPlugin X is outdated\x1B[0m\n[12:00:01] [Server thread/INFO]: Starting minecraft server version 1.21.4\n[12:00:03] [Server thread/INFO]: Preparing level "world"\n[12:00:09] [Server thread/INFO]: Done (8.1s)! For help, type "help"\n[12:04:12] [Server thread/INFO]: Lucia joined the game\n[12:05:40] [Server thread/INFO]: <Lucia> hola!\n[12:06:02] [Server thread/INFO]: Marcos joined the game'};
  }
  if (path.startsWith('/servers/7/files/list')) {
    return {'directory': '', 'data': [
      {'name': 'world', 'directory': true, 'size': 4096, 'private': false},
      {'name': 'plugins', 'directory': true, 'size': 4096, 'private': false},
      {'name': 'server.properties', 'directory': false, 'size': 1380, 'private': false},
      {'name': 'eula.txt', 'directory': false, 'size': 10, 'private': false},
      {'name': 'paper.jar', 'directory': false, 'size': 52428800, 'private': false},
    ]};
  }
  if (path.startsWith('/servers/7/usage/history')) {
    return {'range': '24h', 'step': 300, 'points': [for (var i = 0; i < 288; i++) i > 60 && i < 80 ? {'t': i, 'cpu': null, 'memory': null, 'disk': null} : {'t': i, 'cpu': 20 + 15 * ((i % 37) / 37), 'memory': 1800 + (i % 50) * 8, 'disk': 6100}]};
  }
  if (path == '/tickets') {
    return {
      'tickets': [
        {'id': 41, 'subject': 'No arranca mi servidor', 'status': 'answered', 'category_label': 'Mi servidor', 'updated_at': iso(const Duration(minutes: 12)),
          'last': {'mine': false, 'author': 'Soporte Cinammon', 'text': 'Ya lo hemos revisado: faltaba memoria. Prueba ahora.'}},
        {'id': 37, 'subject': 'Duda con la factura de noviembre', 'status': 'closed', 'category_label': 'Pagos y facturas', 'updated_at': iso(const Duration(days: 9)),
          'last': {'mine': true, 'author': 'Tú', 'text': '¡Gracias, ya está!'}},
      ],
      'categories': [
        {'key': 'servidor', 'label': 'Mi servidor', 'hint': 'No arranca, va lento, errores, archivos o configuración'},
        {'key': 'pagos', 'label': 'Pagos y facturas', 'hint': 'Cobros, facturas, renovaciones o cinetas'},
        {'key': 'cuenta', 'label': 'Cuenta', 'hint': 'Acceso, correo, Discord'},
      ],
    };
  }
  if (path.startsWith('/tickets/')) {
    return {
      'ticket': {'id': 41, 'subject': 'No arranca mi servidor', 'status': 'answered', 'category_label': 'Mi servidor', 'message': 'Hola, desde esta mañana mi servidor de Minecraft no arranca y se queda en «Iniciando».', 'created_at': iso(const Duration(hours: 2))},
      'messages': [
        {'id': 1, 'mine': false, 'author': 'Soporte Cinammon', 'avatar': null, 'text': '¡Hola Lucía! Lo miro ahora mismo.', 'images': [], 'at': iso(const Duration(hours: 1))},
        {'id': 2, 'mine': true, 'author': 'Tú', 'avatar': null, 'text': 'Vale, gracias. Instalé un modpack nuevo ayer.', 'images': [], 'at': iso(const Duration(minutes: 50))},
        {'id': 3, 'mine': false, 'author': 'Soporte Cinammon', 'avatar': null, 'text': 'Ya lo hemos revisado: el modpack necesitaba más memoria. Te he subido el servidor a 4 GB de prueba. Prueba ahora.', 'images': [], 'at': iso(const Duration(minutes: 12))},
      ],
    };
  }
  if (path.startsWith('/webs')) return jsonDecode(File('test/webs.json').readAsStringSync()) as Map<String, dynamic>;
  if (path.startsWith('/community')) {
    return {
      'communities': [
        {'id': 1, 'name': 'Aldea Pixel', 'avatar_url': null, 'sap': 64, 'status': 'active', 'mine': true, 'rank': 3,
          'level': {'key': 'rama', 'name': 'Plata', 'progress': 52, 'next': {'name': 'Oro', 'missing': 36}}, 'page': '', 'manage': ''},
        {'id': 2, 'name': 'Reino Survival', 'avatar_url': null, 'sap': 12, 'status': 'active', 'mine': false, 'rank': 14,
          'level': {'key': 'brote', 'name': 'Bronce', 'progress': 48, 'next': {'name': 'Plata', 'missing': 13}}, 'page': '', 'manage': ''},
      ],
      'levels': [
        {'key': 'brote', 'name': 'Bronce', 'min': 0, 'perks': ['Tu anuncio en el canal de aliados', 'Descuento para tu gente']},
        {'key': 'rama', 'name': 'Plata', 'min': 25, 'perks': ['Servidor de juego gratis para tu comunidad']},
        {'key': 'arbol', 'name': 'Oro', 'min': 100, 'perks': ['Servidor más grande', 'Cinetas cada mes']},
      ],
      'alliances': {'total': 7, 'week': 2, 'month': 5, 'rank': 4},
    };
  }
  return {};
}

Future<void> fuentes() async {
  final dir = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final f in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf']) {
    roboto.addFont(Future.value(ByteData.view(File('$dir/$f').readAsBytesSync().buffer)));
  }
  await roboto.load();
  // Los botones sin familia usan la letra por defecto de las pruebas: que también sea Roboto
  final def = FontLoader('FlutterTest');
  for (final f in ['Roboto-Medium.ttf', 'Roboto-Bold.ttf']) {
    def.addFont(Future.value(ByteData.view(File('$dir/$f').readAsBytesSync().buffer)));
  }
  await def.load();
  // Letras de la web (2026-12-17): Inter y Orbitron, como en la app
  final inter = FontLoader('Inter');
  for (final f in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    inter.addFont(Future.value(ByteData.view(File('assets/fonts/Inter-$f.ttf').readAsBytesSync().buffer)));
  }
  await inter.load();
  // Letra de código (en el móvil la pone el sistema)
  final mono = FontLoader('monospace')..addFont(Future.value(ByteData.view(File('/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf').readAsBytesSync().buffer)));
  await mono.load();
  final orb = FontLoader('Orbitron')..addFont(Future.value(ByteData.view(File('assets/fonts/Orbitron.ttf').readAsBytesSync().buffer)));
  await orb.load();
  final icons = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(File('$dir/MaterialIcons-Regular.otf').readAsBytesSync().buffer)));
  await icons.load();
  final pub = '${Platform.environment['HOME']}/.pub-cache/hosted/pub.dev';
  final luc = Directory(pub).listSync().whereType<Directory>().firstWhere((d) => d.path.contains('lucide_icons_flutter-'));
  final l = FontLoader('packages/lucide_icons_flutter/Lucide')..addFont(Future.value(ByteData.view(File('${luc.path}/assets/lucide.ttf').readAsBytesSync().buffer)));
  await l.load();
}

ThemeData tema() {
  final t = cinTheme();
  return t.copyWith(
    filledButtonTheme: FilledButtonThemeData(
      style: t.filledButtonTheme.style!.copyWith(textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 15))),
    ),
  );
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    Api.testing = true;
    Api.client = MockClient((req) async => http.Response.bytes(utf8.encode(jsonEncode(datos(req.url.path.replaceFirst('/api/app/v1', '') + (req.url.hasQuery ? '?${req.url.query}' : '')))), 200, headers: {'content-type': 'application/json'}));
    await fuentes();
    // Colores de otoño, como ahora en la web
    C.pink = const Color(0xFFF59E0B);
    C.purple = const Color(0xFFEA580C);
    Season.i.name = 'Otoño';
    await Api.i.load();
  });

  Future<void> shot(WidgetTester t, Widget home, String name, {Future<void> Function()? then, bool pc = false, bool play = false}) async {
    t.view.physicalSize = pc ? const Size(2560, 1600) : (play ? const Size(1080, 1920) : const Size(1080, 2340));
    t.view.devicePixelRatio = pc ? 2 : 3;
    // RED=1: con los dibujos de verdad (tarda más)
    final red = Platform.environment['RED'] == '1';
    if (red) HttpOverrides.global = null;
    await t.runAsync(() async {
      await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: tema(), home: home));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump(const Duration(milliseconds: 300));
    if (then != null) await then();
    if (red) {
      // Las descargas que empiezan en el reloj simulado no acaban nunca: se anotan los dibujos, se cargan aparte y se pinta de nuevo
      final l = {for (final e in find.byType(Image).evaluate()) (e.widget as Image).image}.whereType<NetworkImage>().toList();
      await t.pumpWidget(const SizedBox());
      imageCache.clear();
      imageCache.clearLiveImages();
      await t.runAsync(() async {
        await t.pumpWidget(const MaterialApp(home: SizedBox()));
        final c = t.element(find.byType(SizedBox).first);
        await Future.wait([for (final i in l) precacheImage(i, c, onError: (x, _) => debugPrint('DIBUJO $x')).timeout(const Duration(seconds: 4), onTimeout: () => debugPrint('TARDA $i'))]);
        await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: tema(), home: KeyedSubtree(key: UniqueKey(), child: home)));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await t.pump(const Duration(milliseconds: 300));
      if (then != null) await then();
    }
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('capturas/$name.png'));
    Avisos.i.stop();
    await t.pumpWidget(const SizedBox());
  }

  Future<void> tab(WidgetTester t, String label) async {
    final menu = find.descendant(of: find.byWidgetPredicate((w) => w is NavigationBar || w is NavigationRail || w is MenuLateral), matching: find.text(label));
    await t.tap(menu.evaluate().isEmpty ? find.text(label).last : menu.first); // en Inicio hay cuadros con el mismo nombre
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump(const Duration(milliseconds: 400));
  }

  // Bots (1.3.0)
  const g = '900000000000000000', home = '1190032384096206909';
  testWidgets('bots', (t) => shot(t, const BotsScreen(), '70-bots'));
  testWidgets('bots-servidores', (t) => shot(t, const ServidoresBotScreen(), '71-bots-servidores'));
  testWidgets('bots-resumen', (t) => shot(t, const ServidorBotScreen(g: g, name: 'Servidor'), '72-bots-resumen'));
  testWidgets('bots-ajustes', (t) => shot(t, const ServidorBotScreen(g: g, name: 'Servidor'), '73-bots-ajustes', then: () => tab(t, 'Ajustes')));
  testWidgets('bots-modulos', (t) => shot(t, const ServidorBotScreen(g: g, name: 'Servidor'), '74-bots-modulos', then: () => tab(t, 'Módulos')));
  testWidgets('bots-moderacion', (t) => shot(t, const PaginaBotScreen(g: g, p: 'moderacion', title: 'Moderación y registros'), '75-bots-moderacion'));
  testWidgets('bots-music', (t) => shot(t, const OtroBotScreen(g: home, b: 'musica', title: 'Cinammon Music'), '76-bots-music'));
  testWidgets('bots-live', (t) => shot(t, const OtroBotScreen(g: home, b: 'noticias', title: 'Cinammon Live'), '77-bots-live'));
  testWidgets('bots-security', (t) => shot(t, const OtroBotScreen(g: home, b: 'seguridad', title: 'Cinammon Security'), '78-bots-security'));
  testWidgets('musica', (t) => shot(t, const MusicaScreen(), '79-musica'));
  testWidgets('live', (t) => shot(t, const LiveScreen(), '80-live'));
  testWidgets('security', (t) => shot(t, const SecurityScreen(), '81-security'));
  testWidgets('shards', (t) => shot(t, const ShardsScreen(), '82-shards'));
  testWidgets('plantillas', (t) => shot(t, const PlantillasScreen(), '83-plantillas'));
  testWidgets('plantilla', (t) => shot(t, const PlantillaScreen(code: '16329538', name: 'Plantilla'), '84-plantilla'));
  testWidgets('cmd-bot', (t) => shot(t, const ComandosBotScreen(), '85-comandos-bot'));
  testWidgets('cmd-propios', (t) => shot(t, const ComandosPropiosScreen(), '86-comandos-propios'));
  testWidgets('cmd-servidor', (t) => shot(t, const ComandosServidorScreen(g: g, name: 'Comunidad Aurora'), '87-comandos-servidor'));
  testWidgets('cmd-editor', (t) => shot(t, const ComandosServidorScreen(g: g, name: 'Comunidad Aurora'), '88-comandos-editor', then: () async {
    await t.tap(find.text('/normas'));
    await t.pumpAndSettle();
  }));
  testWidgets('notif', (t) => shot(t, const NotifBotScreen(), '89-notif'));
  // Herramientas y crear cuenta (1.5.0)
  testWidgets('correos', (t) => shot(t, const CorreosScreen(), '90-correos'));
  testWidgets('correo', (t) => shot(t, const CorreoScreen(source: 'billing', uuid: '00000000-0000-4000-8000-000000000001', subject: 'Pago recibido · CIN-202612-0031'), '91-correo'));
  testWidgets('claves', (t) => shot(t, const ClavesScreen(), '92-claves'));
  testWidgets('crear-web', (t) => shot(t, const CrearWebScreen(), '93-crear-web'));
  testWidgets('crear-web-sitio', (t) => shot(t, const CrearWebSitioScreen(id: 12), '94-crear-web-sitio'));
  testWidgets('beta', (t) => shot(t, const BetaScreen(), '95-beta'));
  testWidgets('beta-pro', (t) => shot(t, const BetaProScreen(), '96-beta-pro'));
  testWidgets('registro', (t) => shot(t, RegistroScreen(onDone: () {}), '97-registro'));
  testWidgets('recuperar', (t) => shot(t, RecuperarScreen(onDone: () {}), '98-recuperar'));
  testWidgets('sorteo', (t) => shot(t, const SorteoScreen(id: 'abc123'), '100-sorteo'));
  testWidgets('eventos', (t) => shot(t, const EventosScreen(), '101-eventos'));
  testWidgets('persona-eco', (t) => shot(t, const PersonaEcoScreen(nombre: 'Lucia'), '102-persona-eco'));
  testWidgets('soy-premium', (t) => shot(t, const SoyPremiumScreen(), '103-soy-premium'));
  testWidgets('mc-tienda', (t) => shot(t, const MinecraftTiendaScreen(), '104-mc-tienda'));
  testWidgets('claves-ssh', (t) => shot(t, const ApiClavesScreen(), '105-claves-ssh'));
  testWidgets('entrar', (t) => shot(t, LoginScreen(onDone: () {}), '1-entrar'));
  testWidgets('inicio', (t) => shot(t, Shell(onLogout: () {}), '2-inicio'));
  testWidgets('tienda', (t) => shot(t, Shell(onLogout: () {}), '3-tienda', then: () => tab(t, 'Tienda')));
  testWidgets('plan', (t) => shot(t, const PlanScreen(plan: {'id': 2, 'name': 'Iron', 'ram_mb': 4096, 'cpu_pct': 150, 'storage_gb': 20, 'price': 3.99, 'features': ['Java y Bedrock', 'Instalador de modpacks', 'Backups automáticos', 'Protección DDoS']}), '4-plan'));
  testWidgets('cinetas', (t) => shot(t, Shell(onLogout: () {}), '5-cinetas', then: () async {
        await tab(t, 'Tienda');
        await tab(t, 'Cinetas');
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
        await t.pump(const Duration(milliseconds: 500));
      }));
  testWidgets('tickets', (t) => shot(t, Shell(onLogout: () {}), '6-tickets', then: () => tab(t, 'Tickets')));
  testWidgets('chat', (t) => shot(t, const TicketChat(id: 41, subject: 'No arranca mi servidor'), '7-chat'));
  testWidgets('comunidad', (t) => shot(t, Shell(onLogout: () {}), '8-comunidad', then: () => tab(t, 'Comunidad')));
  testWidgets('cuenta', (t) => shot(t, Shell(onLogout: () {}), '9-cuenta', then: () => tab(t, 'Cuenta')));
  testWidgets('reporte-chat', (t) => shot(
    t,
    const ReporteScreen(
      tab: 'fallos',
      item: {'id': 7, 'title': 'Liberar mascota da error', 'body': 'Al darle a «Liberar» sale «Algo ha fallado».', 'who': 'Lucía', 'where': 'bot', 'status': 'review', 'status_label': 'En revisión', 'at': '2026-12-17T10:00:00Z', 'details': <Map>[], 'shots': 0},
      statuses: [],
    ),
    '16-reporte-chat',
  ));
  testWidgets('gestion', (t) async {
    staff = true;
    await shot(t, Shell(onLogout: () {}), '15-gestion', then: () => tab(t, 'Gestión'));
    staff = false;
  });
  testWidgets('pagos', (t) => shot(t, const PedidosScreen(), '16-pagos'));
  testWidgets('tickets-staff', (t) => shot(t, const TicketsStaffScreen(), '17-tickets-staff'));
  testWidgets('estado', (t) => shot(t, const EstadoVpsScreen(), '18-estado'));
  testWidgets('eco-cartera', (t) => shot(t, const EconomiaScreen(), '19-eco-cartera'));
  testWidgets('eco-torre', (t) => shot(t, const EconomiaScreen(tab: 2), '20-eco-torre'));
  testWidgets('eco-recolectar', (t) => shot(t, const EconomiaScreen(tab: 3), '21-eco-recolectar'));
  testWidgets('eco-tienda', (t) => shot(t, const EconomiaScreen(tab: 4), '22-eco-tienda'));
  testWidgets('eco-ranking', (t) => shot(t, const EconomiaScreen(tab: 5), '23-eco-ranking'));
  // Economía completa (1.8.0)
  testWidgets('eco-explorar', (t) => shot(t, const EconomiaScreen(tab: 1), '110-eco-explorar'));
  for (final k in (eco180.keys.where((k) => RegExp(r'^/eco/guia/[a-z]+$').hasMatch(k)))) {
    final n = k.split('/').last;
    testWidgets('eco-s-$n', (t) => shot(t, EcoSeccionScreen(k: n, nombre: n), '111-eco-$n'));
  }
  for (final (i, n) in ['Misiones', 'Mis cosas', 'Negocios', 'Mascotas', 'Tradeos', 'Movimientos'].indexed) {
    testWidgets('eco-c-$n', (t) => shot(t, const EconomiaScreen(), '112-eco-cartera-$i', pc: true, then: () => tab(t, n)));
  }
  for (final i in [0, 1, 2, 3, 4]) {
    testWidgets('eco-b-$i', (t) => shot(t, BabelMasScreen(tab: i), '113-babel-$i'));
  }
  for (final (i, n) in ['Objetos', 'Títulos', 'Marcos', 'Colores', 'De otras personas'].indexed) {
    testWidgets('eco-t-$n', (t) => shot(t, const EconomiaScreen(tab: 4), '116-eco-tienda-$i', then: () => tab(t, n)));
  }
  testWidgets('eco-tradeo', (t) => shot(t, const TradeoScreen(code: 'T-7K2Q-9MXA'), '114-tradeo'));
  testWidgets('eco-pliegue', (t) => shot(t, const EcoSeccionScreen(k: 'pelajes'), '115-eco-pliegue', then: () => tab(t, 'Gato negro')));
  testWidgets('pc-eco-explorar', (t) => shot(t, const EconomiaScreen(tab: 1), 'pc-8-explorar', pc: true));
  testWidgets('pc-eco', (t) => shot(t, const EconomiaScreen(), 'pc-7-economia', pc: true));
  testWidgets('partners', (t) => shot(t, const PartnersScreen(), '24-partners'));
  testWidgets('mi-comunidad', (t) => shot(t, const MiComunidadScreen(), '25-mi-comunidad'));
  testWidgets('dudas', (t) => shot(t, const DudasScreen(), '26-dudas'));
  testWidgets('compras', (t) => shot(t, const ComprasScreen(), '32-compras'));
  testWidgets('factura', (t) => shot(t, const FacturaScreen(id: 31), '33-pagar'));
  testWidgets('perfil', (t) => shot(t, const PerfilScreen(), '34-perfil'));
  testWidgets('seguridad', (t) => shot(t, const SeguridadScreen(), '35-seguridad'));
  testWidgets('carnet', (t) => shot(t, const CarnetScreen(), '36-carnet'));
  testWidgets('discord', (t) => shot(t, const DiscordScreen(), '37-discord'));
  testWidgets('patrocinio', (t) => shot(t, const PatrocinioScreen(), '27-patrocinio'));
  testWidgets('mi-patrocinio', (t) => shot(t, const MiPatrocinioScreen(id: 3), '28-mi-patrocinio'));
  testWidgets('publicidad', (t) => shot(t, const PublicidadScreen(), '29-publicidad'));
  testWidgets('mi-publicidad', (t) => shot(t, const MiAnuncioScreen(id: 4), '30-mi-publicidad'));
  testWidgets('pedir-patrocinio', (t) => shot(t, SolicitarPatrocinioScreen(data: promo['patrocinio'] as Map<String, dynamic>), '31-pedir-patrocinio'));
  testWidgets('ranking', (t) => shot(t, const RankingScreen(), '38-ranking'));
  testWidgets('boosters', (t) => shot(t, const BoostersScreen(), '39-boosters'));
  testWidgets('amigos', (t) => shot(t, const AmigosCinammonScreen(), '40-amigos'));
  testWidgets('etiqueta', (t) => shot(t, const EtiquetaScreen(), '41-etiqueta'));
  testWidgets('invitaciones', (t) => shot(t, const InvitacionesScreen(), '42-invitaciones'));
  testWidgets('sugerencias', (t) => shot(t, const SugerenciasScreen(), '43-sugerencias'));
  testWidgets('resenas', (t) => shot(t, const ResenasScreen(), '44-resenas'));
  testWidgets('postulaciones', (t) => shot(t, const UneteEquipoScreen(), '45-postulaciones'));
  testWidgets('rincon', (t) => shot(t, const RinconScreen(), '46-rincon'));
  testWidgets('postular', (t) => shot(t, PostularScreen(p: (social['postulaciones']['positions'] as List).first as Map<String, dynamic>), '47-postular'));
  testWidgets('webs', (t) => shot(t, const WebsScreen(), '10-webs'));
  testWidgets('servidores', (t) => shot(t, Shell(onLogout: () {}), '11-servidores', then: () => tab(t, 'Servidores')));
  testWidgets('servidor', (t) => shot(t, const ServidorScreen(server: {'id': 7, 'name': 'Survival con amigos', 'limits': {'cpu': 150, 'memory': 4096, 'disk': 20480}, 'address': 'survival-7a2c.cinammon.net', 'node': 'Nodo Cinammon 1', 'game': 'Paper', 'category': 'minecraft', 'web': 'https://panel.cinammon.net/servers/7/console'}), '12-consola'));
  testWidgets('archivos', (t) => shot(t, const ServidorScreen(server: {'id': 7, 'name': 'Survival con amigos', 'limits': {'cpu': 150, 'memory': 4096, 'disk': 20480}, 'web': 'x'}), '13-archivos', then: () async {
        await t.tap(find.text('Archivos'));
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 400));
        }
      }));
  testWidgets('uso', (t) => shot(t, const ServidorScreen(server: {'id': 7, 'name': 'Survival con amigos', 'limits': {'cpu': 150, 'memory': 4096, 'disk': 20480}, 'web': 'x'}), '14-uso', then: () async {
        await t.tap(find.text('Uso'));
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 400));
        }
      }));
  testWidgets('pc-servidor', (t) => shot(t, const ServidorScreen(server: {'id': 7, 'name': 'Survival con amigos', 'limits': {'cpu': 150, 'memory': 4096, 'disk': 20480}, 'web': 'x'}), 'pc-6-consola', pc: true));
  testWidgets('pc-inicio', (t) => shot(t, Shell(onLogout: () {}), 'pc-1-inicio', pc: true));
  testWidgets('comentarios', (t) => shot(t, const ComentariosScreen(ruta: '/sugerencias/19', kicker: 'Sugerencia', titulo: 'Conexión SFTP de 24 horas', texto: 'Que la conexión del SFTP esté activa 24 horas como mínimo, para no estar cambiándola cada 6.', thread: '1'), '44-comentarios'));
  // Menú fijo (1.8.6): una pantalla abierta desde Inicio
  Future<void> dentro(WidgetTester t) async {
    nativeFor = pantallaDe; // en la app lo pone main()
    addTearDown(() => nativeFor = null);
    if (find.byType(NavigationBar).evaluate().isNotEmpty) await tab(t, 'Comunidad'); // en el móvil se abre desde ahí
    final f = find.text('Sugerencias');
    for (var i = 0; i < 10 && f.evaluate().isEmpty; i++) {
      await t.drag(find.byType(Scrollable).hitTestable().last, const Offset(0, -250));
      await t.pump(const Duration(milliseconds: 200));
    }
    await t.ensureVisible(f.last);
    await t.pump();
    await t.tap(f.last);
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> carga(WidgetTester t) async {
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('estadisticas', (t) async {
    await shot(t, Shell(onLogout: () {}), '47-estadisticas', then: () async {
      await carga(t);
      await t.dragFrom(const Offset(180, 500), const Offset(0, -1750));
      await t.pump(const Duration(milliseconds: 400));
    });
  });
  for (final pc in [false, true]) {
    testWidgets('adornos-$pc', (t) async {
      Season.i.key.value = 'autumn:#f59e0b:#ea580c';
      addTearDown(() => Season.i.key.value = 'cinammon');
      await shot(t, CapaAdornos(child: Shell(onLogout: () {})), pc ? 'pc-8-adornos' : '48-adornos', pc: pc, then: () async {
        await carga(t);
        for (var i = 0; i < 8; i++) {
          await t.dragFrom(Offset(pc ? 800 : 180, 500), const Offset(0, -3000));
          await t.pump(const Duration(milliseconds: 100));
        }
      });
    });
  }
  testWidgets('calculadora', (t) => shot(t, const CalculadoraScreen(), '49-calculadora'));
  testWidgets('pc-calculadora', (t) => shot(t, const CalculadoraScreen(), 'pc-9-calculadora', pc: true));
  testWidgets('radio', (t) => shot(t, const RadioScreen(), '50-radio'));
  testWidgets('pc-radio', (t) => shot(t, const RadioScreen(), 'pc-10-radio', pc: true));
  testWidgets('pc-estadisticas', (t) => shot(t, Shell(onLogout: () {}), 'pc-7-estadisticas', pc: true, then: () async {
    await carga(t);
    await t.dragFrom(const Offset(800, 600), const Offset(0, -1500));
    await t.pump(const Duration(milliseconds: 400));
  }));
  testWidgets('menu-fijo', (t) => shot(t, Shell(onLogout: () {}), '46-menu-fijo', then: () => dentro(t)));
  testWidgets('pc-menu-fijo', (t) => shot(t, Shell(onLogout: () {}), 'pc-6-menu-fijo', pc: true, then: () => dentro(t)));
  testWidgets('pc-tienda', (t) => shot(t, Shell(onLogout: () {}), 'pc-2-tienda', pc: true, then: () => tab(t, 'Tienda')));
  testWidgets('pc-tickets', (t) => shot(t, Shell(onLogout: () {}), 'pc-3-tickets', pc: true, then: () => tab(t, 'Tickets')));
  testWidgets('pc-comunidad', (t) => shot(t, Shell(onLogout: () {}), 'pc-4-comunidad', pc: true, then: () => tab(t, 'Comunidad')));
  testWidgets('pc-webs', (t) => shot(t, const WebsScreen(), 'pc-5-webs', pc: true));
  testWidgets('play-inicio', (t) => shot(t, Shell(onLogout: () {}), 'play-1-inicio', play: true));
  testWidgets('play-tienda', (t) => shot(t, Shell(onLogout: () {}), 'play-2-tienda', play: true, then: () => tab(t, 'Tienda')));
  testWidgets('play-chat', (t) => shot(t, const TicketChat(id: 41, subject: 'No arranca mi servidor'), 'play-3-chat', play: true));
  testWidgets('play-comunidad', (t) => shot(t, Shell(onLogout: () {}), 'play-4-comunidad', play: true, then: () => tab(t, 'Comunidad')));
  testWidgets('play-webs', (t) => shot(t, const WebsScreen(), 'play-5-webs', play: true));
  testWidgets('ayuda', (t) => shot(t, const AyudaScreen(), '40-ayuda'));
  testWidgets('fallos', (t) => shot(t, const FallosScreen(), '41-fallos'));
  testWidgets('guias', (t) => shot(t, const GuiasScreen(), '42-guias'));
  testWidgets('guia', (t) => shot(t, const GuiaScreen(slug: 'errores-comunes', title: 'Errores comunes'), '43-guia'));
  testWidgets('guia-docs', (t) => shot(t, const GuiaScreen(slug: 'docs:wings/docker', title: 'Docker y redes'), '44-guia-docs'));
  testWidgets('novedades', (t) => shot(t, const NovedadesScreen(), '45-novedades'));
  testWidgets('estado-servicios', (t) => shot(t, const EstadoScreen(), '46-estado'));
  testWidgets('legal', (t) => shot(t, const LegalScreen(), '47-legal'));
  testWidgets('legal-doc', (t) => shot(t, const LegalDocScreen(slug: 'privacidad', title: 'Política de privacidad'), '48-legal-doc'));
  testWidgets('play-entrar', (t) => shot(t, LoginScreen(onDone: () {}), 'play-6-entrar', play: true));
}
