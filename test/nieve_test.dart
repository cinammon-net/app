// Nieve de invierno (1.9.1): capa blanca en botones e insignias, copos en los banners y la «c.» de carga.
import 'dart:io';

import 'package:cinammon/adornos.dart';
import 'package:cinammon/nieve.dart';
import 'package:cinammon/season.dart';
import 'package:cinammon/ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    final inter = FontLoader('Inter');
    for (final f in ['Regular', 'SemiBold', 'Bold']) {
      inter.addFont(Future.value(ByteData.view(File('assets/fonts/Inter-$f.ttf').readAsBytesSync().buffer)));
    }
    await inter.load();
  });

  var toques = 0;
  Future<void> pinta(WidgetTester t, String clave, {bool quieto = false}) async {
    await t.binding.setSurfaceSize(const Size(520, 640));
    Adornos.activos.value = true;
    Season.i.key.value = '$clave:#0090ff:#7dd3fc';
    C.pink = const Color(0xFF0090FF);
    C.purple = const Color(0xFF7DD3FC);
    addTearDown(() => Season.i.key.value = 'cinammon');
    await t.pumpWidget(MaterialApp(
      theme: cinTheme(),
      debugShowCheckedModeBanner: false,
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: quieto), child: w!),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 150,
                child: Stack(fit: StackFit.expand, children: [
                  DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [C.pink, const Color(0xFF1E1B4B)]))),
                  const NieveBanner(),
                ]),
              ),
            ),
            const SizedBox(height: 24),
            Row(children: [
              FilledButton(onPressed: () => toques++, child: const Text('Comprar')),
              const SizedBox(width: 12),
              OutlinedButton(onPressed: () {}, child: const Text('Ver más')),
            ]),
            const SizedBox(height: 24),
            Wrap(spacing: 8, children: [
              for (final r in ['Owner', 'Cliente Premium', 'Beta'])
                Nevado(
                  radio: 99,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: C.tint, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.pink.withValues(alpha: .35))),
                    child: Text(r, style: TextStyle(color: C.pink, fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
                ),
            ]),
            const SizedBox(height: 40),
            const Center(child: Cargando()),
          ]),
        ),
      ),
    ));
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(t.takeException(), isNull);
  }

  testWidgets('en invierno: nieve en todo y los botones se pueden tocar', (t) async {
    toques = 0;
    await pinta(t, 'winter');
    expect(Nieve.on, isTrue);
    await t.tap(find.text('Comprar'));
    expect(toques, 1);
    // La «c.» es una imagen: hay que dejarla cargar de verdad antes de la captura
    await t.runAsync(() => precacheImage(const AssetImage('assets/c-mark.png'), t.element(find.byType(Cargando))));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await expectLater(find.byType(Scaffold), matchesGoldenFile('capturas/nieve-invierno.png'));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('fuera del invierno o sin adornos no hay nieve', (t) async {
    await pinta(t, 'autumn');
    expect(Nieve.on, isFalse);
    await pinta(t, 'christmas');
    expect(Nieve.on, isTrue);
    Adornos.activos.value = false;
    await t.pump();
    expect(Nieve.on, isFalse);
    Adornos.activos.value = true;
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('quieto si el sistema pide menos movimiento', (t) async {
    await pinta(t, 'winter', quieto: true);
    await t.pumpWidget(const SizedBox());
  });
}
