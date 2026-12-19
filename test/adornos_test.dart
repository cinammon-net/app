// Adornos de la temporada (1.8.8): salen los de cada una, no estorban, se quitan y se recuerda.
import 'package:cinammon/adornos.dart';
import 'package:cinammon/season.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  var toques = 0;
  Future<void> pinta(WidgetTester t, String clave, {bool quieto = false}) async {
    SharedPreferences.setMockInitialValues({});
    Adornos.activos.value = true;
    toques = 0;
    Season.i.key.value = '$clave:#f59e0b:#ea580c';
    addTearDown(() => Season.i.key.value = 'cinammon');
    await t.pumpWidget(MaterialApp(
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: quieto), child: CapaAdornos(child: w!)),
      home: Scaffold(body: ListView(children: [FilledButton(onPressed: () => toques++, child: const SizedBox(width: 800, height: 400)), const PieAdornos()])),
    ));
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(t.takeException(), isNull);
  }

  final lluvia = find.byWidgetPredicate((w) => '${w.runtimeType}' == '_Lluvia');

  testWidgets('todas las temporadas y fiestas se dibujan', (t) async {
    for (final k in ['autumn', 'winter', 'spring', 'summer', 'christmas', 'new_year', 'reyes', 'valentine', 'black_friday', 'halloween', 'national_es', 'una_nueva']) {
      await pinta(t, k);
      expect(lluvia, findsOneWidget, reason: k);
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('no tapan los botones, se quitan y se recuerda', (t) async {
    await pinta(t, 'autumn');
    await t.tap(find.byType(FilledButton));
    expect(toques, 1);
    await t.tap(find.text('Quitar los adornos de temporada'));
    await t.pump();
    expect(lluvia, findsNothing);
    expect((await SharedPreferences.getInstance()).getBool('adornos'), false);
    await t.tap(find.text('Poner los adornos de temporada'));
    await t.pump();
    expect(lluvia, findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('con «reducir movimiento» no cae nada, y sin temporada tampoco', (t) async {
    await pinta(t, 'autumn', quieto: true);
    expect(lluvia, findsNothing);
    await pinta(t, 'cinammon');
    expect(lluvia, findsNothing);
    expect(find.textContaining('adornos'), findsNothing);
  });
}
