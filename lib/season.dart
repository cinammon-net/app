import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'icono.dart';
import 'ui.dart';

/// Colores de la temporada o fiesta (los mismos que la web). Se guardan para arrancar ya pintada
/// y se piden otra vez al abrir y cada hora; si cambian, la app se repinta.
class Season {
  Season._();
  static final Season i = Season._();

  /// Cambia cuando hay colores nuevos: la app se vuelve a dibujar entera.
  final key = ValueNotifier<String>('cinammon');
  String name = 'Cinammon';
  String? icon;

  /// La C de la app con los colores de ahora, para el menú del ordenador (1.8.4).
  String? appIcon;

  static Color? _hex(Object? v) {
    final s = '$v'.replaceFirst('#', '');
    final n = int.tryParse(s, radix: 16);
    return s.length == 6 && n != null ? Color(0xFF000000 | n) : null;
  }

  void _apply(Map<String, dynamic> j) {
    final p = _hex(j['primary']);
    final s = _hex(j['secondary']);
    if (p == null) return;
    C.pink = p;
    C.purple = s ?? p;
    name = '${j['name'] ?? 'Cinammon'}';
    icon = j['icon'] as String?;
    appIcon = j['app_icon'] is Map ? j['app_icon']['url'] as String? : null;
    key.value = '${j['key']}:${j['primary']}:${j['secondary']}';
  }

  Future<void> loadCached() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString('temporada');
      if (raw != null) _apply(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {}
  }

  Future<void> refresh() async {
    if (Api.testing) return;
    try {
      final pais = (await SharedPreferences.getInstance()).getString('pais'); // el elegido en Inicio (1.8.5)
      final r = await Api.client.get(Uri.parse('${Api.base}/season${pais == null ? '' : '?pais=$pais'}')).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return;
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      _apply(j);
      unawaited(Icono.aplica(j['app_icon']));
      await (await SharedPreferences.getInstance()).setString('temporada', jsonEncode(j));
    } on http.ClientException catch (_) {
    } catch (_) {}
  }
}
