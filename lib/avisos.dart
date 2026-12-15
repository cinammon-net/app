import 'dart:async';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

/// Avisos: respuestas del equipo en tus tickets, renovaciones y mantenimientos.
/// La app pregunta a Cinammon cada minuto mientras está abierta y al volver a ella,
/// y enseña lo nuevo como notificación del sistema.
class Avisos {
  Avisos._();
  static final Avisos i = Avisos._();

  final _plugin = FlutterLocalNotificationsPlugin();
  Timer? _timer;
  void Function(int ticketId)? _openTicket;
  bool _ready = false;

  Future<void> init() async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // El permiso se pide después de abrir la app (en start), no al arrancar: si no, la ventana se queda sin dibujar
          iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
          macOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
          windows: WindowsInitializationSettings(appName: 'Cinammon', appUserModelId: 'Cinammon.App', guid: '6b0d6b3e-5a7c-4a41-9a8f-2c1f0e9d7a51'),
        ),
        onDidReceiveNotificationResponse: (r) {
          final id = int.tryParse(r.payload ?? '');
          if (id != null) _openTicket?.call(id);
        },
      );
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> start({void Function(int ticketId)? onOpenTicket}) async {
    _openTicket = onOpenTicket;
    if (_ready && Platform.isAndroid) {
      await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    }
    if (_ready && Platform.isIOS) {
      await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, badge: true, sound: true);
    }
    if (_ready && Platform.isMacOS) {
      await _plugin.resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, badge: true, sound: true);
    }
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => check());
    check();
  }

  void stop() => _timer?.cancel();

  /// Lista para la pantalla de inicio (los últimos 7 días).
  Future<List<Map<String, dynamic>>> list() async {
    final j = await Api.i.get('/notifications');
    return (j['items'] as List? ?? []).cast<Map<String, dynamic>>();
  }

  Future<void> check() async {
    if (!Api.i.loggedIn) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final seen = (prefs.getStringList('avisos_vistos') ?? []).toSet();
      final first = !prefs.containsKey('avisos_vistos');
      final items = await list();
      final nuevos = items.where((x) => !seen.contains('${x['id']}')).toList();
      // La primera vez no se avisa de lo que ya había
      if (!first && _ready) {
        for (final x in nuevos.take(5)) {
          await _plugin.show(
            id: '${x['id']}'.hashCode & 0x7fffffff,
            title: '${x['title']}',
            body: '${x['body']}',
            notificationDetails: const NotificationDetails(
              android: AndroidNotificationDetails('avisos', 'Avisos de Cinammon', channelDescription: 'Tickets, renovaciones y mantenimientos', importance: Importance.high, priority: Priority.high),
              iOS: DarwinNotificationDetails(),
              macOS: DarwinNotificationDetails(),
              windows: WindowsNotificationDetails(),
            ),
            payload: x['ticket_id']?.toString(),
          );
        }
      }
      seen.addAll(items.map((x) => '${x['id']}'));
      await prefs.setStringList('avisos_vistos', seen.toList().reversed.take(300).toList());
    } catch (_) {
      // Sin conexión: se vuelve a probar en un minuto
    }
  }
}
