// Un icono de partner que falla o no existe enseña un dibujo, no un cuadro vacío.
import 'package:cinammon/screens/partners.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final url in [null, '', 'https://cdn.discordapp.com/icons/1/no.png']) {
    testWidgets('sin icono: $url', (t) async {
      await t.pumpWidget(MaterialApp(home: CommunityAvatar(url)));
      expect(find.byType(Icon), findsOneWidget); // cargando
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pump(); // aquí las descargas dan siempre error
      expect(find.byType(Icon), findsOneWidget);
    });
  }
}
