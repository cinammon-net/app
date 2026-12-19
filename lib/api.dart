import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Conexión con Cinammon (panel.cinammon.net/api/app/v1).
class Api {
  Api._();
  static final Api i = Api._();

  static const base = 'https://panel.cinammon.net/api/app/v1';
  // En Mac sin firma de Apple el llavero «data protection» no está disponible: se usa el clásico
  static const _store = FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
  String? _token;

  /// Se puede cambiar en las pruebas (capturas con datos de ejemplo).
  static http.Client client = http.Client();
  static bool testing = false;

  bool get loggedIn => _token != null;

  /// «Ver como» (1.8.7): rol con el que el Owner ve la app. Solo en memoria; el servidor lo ignora si no es Owner.
  static final verComo = ValueNotifier<String?>(null);

  // En Linux el llavero (libsecret) cierra la app de golpe si no hay servicio de llavero, sin poder
  // capturar el error: allí la sesión va en las preferencias de la app (carpeta del usuario).
  static bool get _sinLlavero => Platform.isLinux;

  Future<void> load() async {
    if (testing) {
      _token = 'prueba';
      return;
    }
    if (_sinLlavero) {
      _token = (await SharedPreferences.getInstance()).getString(
        'token_respaldo',
      );
      return;
    }
    try {
      _token = await _store.read(key: 'token');
    } catch (_) {
      _token = null;
    }
    // Si el llavero falló al guardar, la sesión quedó en las preferencias
    _token ??= (await SharedPreferences.getInstance()).getString(
      'token_respaldo',
    );
  }

  Future<void> _save(String token) async {
    _token = token;
    if (_sinLlavero) {
      await (await SharedPreferences.getInstance()).setString(
        'token_respaldo',
        token,
      );
      return;
    }
    try {
      await _store.write(key: 'token', value: token);
    } catch (_) {
      await (await SharedPreferences.getInstance()).setString(
        'token_respaldo',
        token,
      );
    }
  }

  Future<void> _forget() async {
    _token = null;
    verComo.value = null;
    if (!_sinLlavero)
      try {
        await _store.delete(key: 'token');
      } catch (_) {}
    await (await SharedPreferences.getInstance()).remove('token_respaldo');
  }

  Future<void> logout() async {
    try {
      await post('/logout', {});
    } catch (_) {}
    await _forget();
  }

  /// Cabeceras con la sesión, para imágenes protegidas (capturas de reportes).
  Map<String, String> get authHeaders => _headers;

  Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
    if (verComo.value != null) 'X-Ver-Como': Uri.encodeComponent(verComo.value!),
    // Para los roles «Android» e «iPhone» de Discord
    'X-Cinammon-Platform': Platform.isAndroid
        ? 'android'
        : (Platform.isIOS ? 'ios' : Platform.operatingSystem),
  };

  String get _device =>
      '${Platform.operatingSystem} ${Platform.operatingSystemVersion}'.trim();

  /// Primer paso: devuelve null si ya entró, o el "challenge" si pide 2FA.
  Future<String?> login(String email, String password) async {
    final j = await post('/login', {
      'email': email,
      'password': password,
      'device': _device,
    });
    if (j['two_factor'] == true) return j['challenge'] as String;
    await _save(j['token'] as String);
    return null;
  }

  Future<void> twoFactor(String challenge, String code) async {
    final j = await post('/login/2fa', {'challenge': challenge, 'code': code});
    await _save(j['token'] as String);
  }

  /// Crear cuenta o cambiar la contraseña (1.5.0): la respuesta trae la sesión, o el «challenge» si pide 2FA.
  Future<String?> session(Map<String, dynamic> j) async {
    if (j['two_factor'] == true) return j['challenge'] as String;
    await _save(j['token'] as String);
    return null;
  }

  String get device => _device;

  /// Entrar con el navegador (cuentas de Discord): la web confirma el código y la app recoge el token.
  Future<Map<String, dynamic>> deviceStart() =>
      post('/login/device', {'device': _device});

  /// true cuando ya ha entrado; false si sigue esperando.
  Future<bool> devicePoll(String deviceCode) async {
    final j = await post('/login/device/poll', {'device_code': deviceCode});
    if (j['token'] is String) {
      await _save(j['token'] as String);
      return true;
    }
    return false;
  }

  Future<Map<String, dynamic>> get(String path) async {
    final r = await client
        .get(Uri.parse('$base$path'), headers: _headers)
        .timeout(const Duration(seconds: 20));
    return _decode(r);
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final r = await client
        .post(
          Uri.parse('$base$path'),
          headers: _headers,
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 40));
    return _decode(r);
  }

  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) async {
    final r = await client.put(Uri.parse('$base$path'), headers: _headers, body: jsonEncode(body)).timeout(const Duration(seconds: 40));
    return _decode(r);
  }

  /// Bytes de una descarga (copias de seguridad) con la sesión de la app.
  Future<http.Response> raw(String path) => client.get(Uri.parse('$base$path'), headers: _headers).timeout(const Duration(minutes: 10));

  Future<Map<String, dynamic>> delete(String path) async {
    final r = await client.delete(Uri.parse('$base$path'), headers: _headers).timeout(const Duration(seconds: 20));
    return _decode(r);
  }

  /// Envío con archivos (multipart): campos de texto, listas (`campo[]`) y archivos.
  Future<Map<String, dynamic>> multipart(String path, Map<String, String> fields, {Map<String, List<String>> lists = const {}, String fileField = 'files[]', List<File> files = const []}) async {
    final req = http.MultipartRequest('POST', Uri.parse('$base$path'))
      ..headers.addAll({'Accept': 'application/json', if (_token != null) 'Authorization': 'Bearer $_token'})
      ..fields.addAll(fields);
    lists.forEach((k, v) {
      for (var i = 0; i < v.length; i++) {
        req.fields['$k[$i]'] = v[i];
      }
    });
    for (final f in files) {
      req.files.add(await http.MultipartFile.fromPath(fileField, f.path));
    }
    final r = await http.Response.fromStream(await client.send(req).timeout(const Duration(seconds: 120)));
    return _decode(r);
  }

  /// Respuesta de ticket con imágenes (multipart).
  Future<Map<String, dynamic>> reply(
    int ticket,
    String text,
    List<File> images, {
    String prefix = '',
  }) async {
    final req =
        http.MultipartRequest(
            'POST',
            Uri.parse('$base$prefix/tickets/$ticket/messages'),
          )
          ..headers.addAll({
            'Accept': 'application/json',
            if (_token != null) 'Authorization': 'Bearer $_token',
          })
          ..fields['message'] = text;
    for (final f in images) {
      req.files.add(await http.MultipartFile.fromPath('images[]', f.path));
    }
    final r = await http.Response.fromStream(
      await client.send(req).timeout(const Duration(seconds: 60)),
    );
    return _decode(r);
  }

  Map<String, dynamic> _decode(http.Response r) {
    Map<String, dynamic> j = {};
    try {
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      if (d is Map<String, dynamic>) j = d;
    } catch (_) {}
    if (r.statusCode == 401) {
      _forget();
      throw ApiError('Tu sesión ha terminado. Vuelve a entrar.', 401);
    }
    if (r.statusCode >= 400) {
      final errors = j['errors'];
      String? first;
      if (errors is Map && errors.isNotEmpty) {
        final v = errors.values.first;
        first = v is List && v.isNotEmpty ? '${v.first}' : '$v';
      }
      throw ApiError(
        first ??
            (j['message'] as String?) ??
            'Algo ha fallado (${r.statusCode}). Prueba otra vez.',
        r.statusCode,
      );
    }
    return j;
  }
}

class ApiError implements Exception {
  ApiError(this.message, [this.status = 0]);
  final String message;
  final int status;
  @override
  String toString() => message;
}
