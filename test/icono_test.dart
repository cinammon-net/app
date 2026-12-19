// Icono de temporada: en el ordenador descarga el PNG y lo pasa al sistema una sola vez; sin datos o con datos raros, nada.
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
}
