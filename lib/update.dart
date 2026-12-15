import 'dart:io';

import 'api.dart';

/// Versión de esta app. Al subirla en pubspec.yaml hay que cambiarla aquí también (la comprueba test/version_test.dart).
const appVersion = '1.0.7';

String get _platform => Platform.isMacOS ? 'mac' : Platform.isWindows ? 'windows' : Platform.isLinux ? 'linux' : Platform.isAndroid ? 'android' : 'ios';

bool _newer(String a, String b) {
  final x = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  final y = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  for (var i = 0; i < 3; i++) {
    final p = i < x.length ? x[i] : 0, q = i < y.length ? y[i] : 0;
    if (p != q) return p > q;
  }
  return false;
}

/// Si hay una versión más nueva publicada: {version, url}. Si no, o si falla, null.
Future<Map<String, String>?> checkUpdate() async {
  if (Platform.isIOS) return null; // en iPhone se actualiza desde la tienda
  try {
    final j = await Api.i.get('/version?platform=$_platform');
    final v = j['version'] as String?;
    if (v != null && _newer(v, appVersion)) return {'version': v, 'url': '${j['url']}'};
  } catch (_) {}
  return null;
}
