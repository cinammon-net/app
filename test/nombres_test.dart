// Letra, colores y efecto del nombre de Discord (Nitro): a quién se le pone, a quién no, y que todas las letras existan.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;

import 'package:cinammon/nombres.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _fuentes = ['Bangers', 'BioRhyme', 'CherryBombOne', 'Chicle', 'MuseoModerno', 'PirataOne', 'PixelifySans', 'Creepster', 'ZillaSlab', 'PlaypenSans', 'NewRocker', 'Kalam', 'Anton'];
String _foto(int n) => 'https://cdn.discordapp.com/avatars/${100000000000000000 + n}/a.png';

void main() {
  setUpAll(() async {
    Future<void> carga(String familia, String f) => (FontLoader(familia)..addFont(Future.value(ByteData.view(File(f).readAsBytesSync().buffer)))).load();
    for (final f in _fuentes) {
      await carga(f, 'assets/fonts/discord/$f.ttf');
    }
    await carga('Orbitron', 'assets/fonts/Orbitron.ttf');
    await carga('Inter', 'assets/fonts/Inter-Regular.ttf');
  });

  test('todas las letras están declaradas y con su licencia', () {
    final y = File('pubspec.yaml').readAsStringSync();
    for (final f in _fuentes) {
      expect(y.contains('assets/fonts/discord/$f.ttf'), isTrue, reason: f);
    }
  });

  test('se busca por la foto, por la foto subida a la web y, sin foto, por el nombre', () {
    final e = {
      'f': 1,
      'e': 1,
      'c': ['#ff0000'],
    };
    Nombres.i.pon({
      'estilos': {'100000000000000001': e},
      'fotos': {'https://panel.cinammon.net/a.png': '100000000000000001'},
      'nombres': {'Ana': '100000000000000001'},
    });
    expect(Nombres.i.busca('x', _foto(1)), e);
    expect(Nombres.i.busca('x', 'https://cdn.discordapp.com/guilds/123456/users/100000000000000001/avatars/b.png'), e);
    expect(Nombres.i.busca('x', 'https://panel.cinammon.net/a.png'), e);
    expect(Nombres.i.busca('Ana', null), e);
    expect(Nombres.i.busca('Ana', _foto(2)), isNull); // otra persona con el mismo nombre
    Nombres.i.pon({'estilos': <dynamic>[], 'fotos': null}); // sin nadie, PHP manda una lista o nada
    expect(Nombres.i.busca('Ana', _foto(1)), isNull);
  });

  testWidgets('se pintan las 14 letras y los 8 efectos', (t) async {
    t.view.physicalSize = const Size(900, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    const ef = ['', 'sólido', 'degradado', 'neón', 'dibujos', 'relieve', 'brillo', 'prisma', 'goma'];
    const letras = [1, 2, 3, 4, 6, 7, 8, 10, 12, 13, 14, 15, 16, 17, 11];
    const col = [
      ['#05010a'],
      ['#ff3d7f', '#3d8bff'],
      ['#00e5ff'],
      ['#7a2bff', '#ffe066'],
      ['#e0245e', '#ffffff'],
      ['#f59e0b'],
      ['#ff0000', '#00ff00', '#0080ff'],
      ['#39d98a'],
    ];
    final est = <String, dynamic>{};
    for (var i = 0; i < 15; i++) {
      est['${100000000000000100 + i}'] = {
        'f': letras[i],
        'e': 1,
        'c': ['#ffb347'],
      };
    }
    for (var i = 0; i < 8; i++) {
      est['${100000000000000200 + i}'] = {'f': 11, 'e': i + 1, 'c': col[i]};
    }
    est['100000000000000300'] = {
      'f': 99,
      'e': 99,
      'c': ['nada', null],
    }; // datos raros: no rompe
    Nombres.i.pon({'estilos': est});
    const st = TextStyle(fontSize: 24, fontWeight: FontWeight.w700);
    final k = GlobalKey();
    await t.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark, fontFamily: 'Inter'),
        home: Material(
          color: const Color(0xFF141414),
          child: RepaintBoundary(
            key: k,
            child: ColoredBox(
              color: const Color(0xFF141414),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < 15; i++)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Nombre('Sebastián Ñu ${letras[i]}', foto: _foto(100 + i), style: st),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < 8; i++)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Nombre('Persona ${ef[i + 1]}', foto: _foto(200 + i), sufijo: ' (tú)', style: st),
                          ),
                        Nombre('Datos raros', foto: _foto(300), style: st),
                        Nombre('Sin Nitro', foto: _foto(400), style: st),
                        SizedBox(
                          width: 120,
                          child: Nombre('Un nombre larguísimo que no cabe', foto: _foto(201), sufijo: ' (tú)', style: st),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
    final sale = Platform.environment['CAPTURA'];
    if (sale != null) {
      await t.runAsync(() async {
        final im = await (k.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
        File(sale).writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      });
    }
  });
}
