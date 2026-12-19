// Icono de temporada: en el ordenador descarga el PNG y lo pasa al sistema una sola vez; sin datos o con datos raros, nada.
import 'dart:io';

import 'package:cinammon/api.dart';
import 'package:cinammon/icono.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('icono de temporada', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final llamadas = <MethodCall>[];
    var bajadas = 0, cuerpo = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 1, 2, 3, 4, 5]);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(Icono.canal, (c) async {
      llamadas.add(c);
      return null;
    });
    Api.client = MockClient((r) async {
      bajadas++;
      return http.Response.bytes(cuerpo, 200);
    });
    Map<String, String> d(String k, [String host = 'panel.cinammon.net']) => {'key': k, 'movil': k, 'url': 'https://$host/$k.png', 'mac': 'https://$host/$k-mac.png'};
    Icono.olvida();
    await Icono.aplica(null);
    await Icono.aplica({'key': null});
    await Icono.aplica(d('winter', 'otra.example'));
    expect(llamadas, isEmpty);
    await Icono.aplica(d('autumn'));
    await Icono.aplica(d('autumn'));
    expect(bajadas, 1);
    expect(llamadas.single.method, 'png');
    expect(llamadas.single.arguments, cuerpo);
    await Icono.aplica(d('national_ES'));
    expect(llamadas.length, 2);
    cuerpo = Uint8List.fromList('<html>error</html>'.codeUnits);
    await Icono.aplica(d('winter')); // no es una imagen
    expect(llamadas.length, 2);
  });

  // flutter_launcher_icons los deja todos iguales: tras usarlo, python3 tool/manifiesto.py
  test('cada temporada tiene su icono en Android y iPhone', () {
    final m = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final alias = RegExp(r'<activity-alias(.*?)</activity-alias>', dotAll: true).allMatches(m).map((x) => x[1]!).toList();
    expect(alias.length, 14);
    expect(alias.where((a) => a.contains('android:enabled="true"')).length, 1);
    final ios = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    for (final a in alias) {
      final k = RegExp(r'Icono_([a-z_]+)"').firstMatch(a)![1]!;
      expect(a, contains('"@mipmap/ic_l_$k"'));
      expect(File('android/app/src/main/res/mipmap-anydpi-v26/ic_l_$k.xml').readAsStringSync(), contains('ic_c_$k"'));
      expect(File('android/app/src/main/res/drawable-xxxhdpi/ic_c_$k.png').existsSync(), isTrue);
      final deFabrica = a.contains('android:enabled="true"');
      expect(File('ios/Runner/Assets.xcassets/Icono-$k.appiconset/icono.png').existsSync(), !deFabrica);
      if (!deFabrica) expect(RegExp('Icono-$k[ "]').allMatches(ios).length, 3);
    }
  });
}
