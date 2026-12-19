import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import 'api.dart';
import 'i18n.dart';

/// Letra, colores y efecto del nombre de cada persona en Discord (los que se ponen con Nitro), 1.8.2.
/// El panel los da en /nombres; aquí se buscan por la foto, que lleva el id de Discord, o por la cuenta de la web.
class Nombres extends ChangeNotifier {
  Nombres._();
  static final Nombres i = Nombres._();

  Map<String, dynamic> _estilos = const {}, _fotos = const {}, _nombres = const {};
  DateTime? _visto;
  bool _pidiendo = false;

  static Map<String, dynamic> _m(Object? x) => x is Map ? x.cast<String, dynamic>() : const {};

  void pon(Map<String, dynamic> j) {
    _estilos = _m(j['estilos']);
    _fotos = _m(j['fotos']);
    _nombres = _m(j['nombres']);
    notifyListeners();
  }

  /// Se piden al ver el primer nombre y, después, como mucho cada 10 minutos.
  Future<void> refresca() async {
    final v = _visto;
    if (_pidiendo || Api.testing || (v != null && DateTime.now().difference(v).inMinutes < 10)) return;
    _pidiendo = true;
    try {
      pon(await Api.i.get('/nombres'));
      _visto = DateTime.now();
    } catch (_) {
      _visto = DateTime.now().subtract(const Duration(minutes: 9)); // sin red: otra vez en un minuto
    } finally {
      _pidiendo = false;
    }
  }

  static final _id = RegExp(r'cdn\.discordapp\.com/(?:avatars|guilds/\d+/users)/(\d{15,22})/');

  /// Solo se mira el nombre si no hay foto con la que saberlo: dos personas pueden llamarse igual en Discord.
  Map<String, dynamic>? busca(String nombre, Object? foto) {
    final f = foto is String ? foto : '';
    final id = _id.firstMatch(f)?[1] ?? _fotos[f] ?? (f.isEmpty ? _nombres[nombre] : null);
    final e = id == null ? null : _estilos['$id'];
    return e is Map ? e.cast<String, dynamic>() : null;
  }
}

/// Letra de Discord (font_id) → la misma en letras libres, como TranscriptExtras::NAME_FONTS del panel. Las que Discord
/// no deja usar (7, 10 y 17) van con la más parecida. El 11 es la normal.
const _letras = <int, (String, double)>{
  1: ('Bangers', 0),
  2: ('BioRhyme', 0),
  3: ('CherryBombOne', .04),
  4: ('Chicle', 0),
  6: ('MuseoModerno', .01),
  7: ('PirataOne', .02),
  8: ('PixelifySans', .02),
  10: ('Creepster', .01),
  12: ('ZillaSlab', .03),
  13: ('PlaypenSans', 0),
  14: ('Orbitron', .03),
  15: ('NewRocker', 0),
  16: ('Kalam', 0),
  17: ('Anton', .02),
};

Color? _hex(Object? h) {
  final s = '$h'.replaceFirst('#', ''), n = int.tryParse(s, radix: 16);
  return s.length == 6 && n != null ? Color(0xFF000000 | n) : null;
}

/// Sobre el fondo oscuro de la app, un color casi negro no se lee: se aclara lo justo.
Color _legible(Color c) {
  final h = HSLColor.fromColor(c);
  return c.computeLuminance() < .12 ? h.withLightness(h.lightness < .6 ? .6 : h.lightness).toColor() : c;
}

/// El nombre de una persona como se ve en Discord. Sin estilo, es un Text normal.
class Nombre extends StatelessWidget {
  const Nombre(this.nombre, {super.key, this.foto, this.style, this.sufijo = '', this.align});
  final String nombre, sufijo;
  final Object? foto;
  final TextStyle? style;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) {
    unawaited(Nombres.i.refresca());
    return ListenableBuilder(listenable: Nombres.i, builder: (context, _) => _pinta(context));
  }

  Widget _pinta(BuildContext context) {
    final e = Nombres.i.busca(nombre, foto);
    if (e == null) return Text('$nombre$sufijo', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: align, style: style);

    final base = DefaultTextStyle.of(context).style.merge(style);
    final letra = _letras[e['f']];
    var t = letra == null ? base : base.copyWith(fontFamily: letra.$1, fontFamilyFallback: const ['Inter'], fontWeight: FontWeight.w400, letterSpacing: letra.$2 * (base.fontSize ?? 14));
    final cs = [for (final c in (e['c'] as List? ?? const [])) ?_hex(c)];
    final ef = e['e'] as int? ?? 1;
    Widget texto(TextStyle s) => Text(nombre, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: align, style: s);
    Widget degradado(List<Color> c) => ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => LinearGradient(colors: c).createShader(r),
      child: texto(t.copyWith(color: Colors.white)),
    );
    final Widget w;
    if (cs.isEmpty) {
      w = texto(t);
    } else {
      final a = cs.first, claro = _legible(a), b = cs.length > 1 ? _legible(cs[1]) : Color.lerp(claro, Colors.white, .5)!;
      w = switch (ef) {
        2 => degradado([claro, b]),
        3 => texto(
          t.copyWith(
            color: Colors.white,
            shadows: [
              Shadow(color: claro, blurRadius: 4),
              Shadow(color: claro, blurRadius: 10),
            ],
          ),
        ), // neón
        4 => Stack(
          children: [
            // dibujos: borde y relleno claro
            texto(
              t.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 3
                  ..strokeJoin = StrokeJoin.round
                  ..color = a,
              ),
            ),
            texto(t.copyWith(color: a.computeLuminance() > .85 ? const Color(0xFF1A1A1A) : b)),
          ],
        ),
        5 => texto(
          t.copyWith(
            color: b,
            shadows: [Shadow(color: claro, offset: const Offset(1, 1))],
          ),
        ), // relieve
        6 => degradado([claro, claro, Colors.white, claro, claro]), // brillo
        7 => degradado(cs.length > 1 ? cs.map(_legible).toList() : const [Color(0xFFFF5F6D), Color(0xFFFFC371), Color(0xFF7BED9F), Color(0xFF70A1FF), Color(0xFFC56CF0)]), // prisma
        8 => texto(
          t.copyWith(
            color: claro,
            shadows: [
              const Shadow(color: Color(0x8CFFFFFF), offset: Offset(0, 1)),
              Shadow(color: claro, blurRadius: 5, offset: const Offset(0, 2)),
            ],
          ),
        ),
        _ => texto(t.copyWith(color: claro)),
      };
    }
    if (sufijo.isEmpty) return w;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: w),
        Text(sufijo, style: style),
      ],
    );
  }
}
