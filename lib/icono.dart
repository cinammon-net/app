import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'api.dart';

/// Icono de la app con los colores de la temporada (1.8.2). Lo elige el panel (/season → app_icon).
/// - Ordenador: se descarga y se pone mientras la app está abierta. En Mac se queda también al cerrarla (1.8.3); en
///   Windows y Linux, cerrada, se ve el que trae instalado.
/// - Android: uno de los que van dentro; se cambia al salir de la app, porque cambiarlo abierta puede cerrarla.
/// - iPhone: uno de los que van dentro; el sistema enseña su propio aviso.
class Icono {
  static const canal = MethodChannel('cinammon/icono');
  static String? _puesto;

  static Future<void> aplica(Object? datos) async {
    if (datos is! Map) return;
    final movil = Platform.isAndroid || Platform.isIOS;
    final key = '${movil ? datos['movil'] : datos['key']}';
    if (key == _puesto || !RegExp(r'^[a-zA-Z_]{3,30}$').hasMatch(key) || key == 'null') return;
    try {
      if (movil) {
        await canal.invokeMethod<void>('movil', key);
      } else {
        final u = Uri.parse('${Platform.isMacOS ? datos['mac'] : datos['url']}');
        if (u.scheme != 'https' || !u.host.endsWith('cinammon.net')) return;
        final r = await Api.client.get(u).timeout(const Duration(seconds: 15));
        if (r.statusCode != 200 || r.bodyBytes.length < 8 || r.bodyBytes[0] != 0x89) return;
        await canal.invokeMethod<void>('png', r.bodyBytes);
      }
      _puesto = key;
    } catch (e) {
      debugPrint('Icono: $e'); // se queda el de siempre
    }
  }

  @visibleForTesting
  static void olvida() => _puesto = null;
}
