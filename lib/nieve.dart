import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Text;

import 'adornos.dart';
import 'ui.dart';

/// Nieve de invierno y Navidad sobre botones, insignias y banners (1.9.1), la misma que pone season.js en las webs:
/// una capa blanca encima de botones e insignias (una cúpula en los redondos) y copos cayendo con nieve arriba en
/// los banners. Sale sola con la temporada y se quita con los adornos de Inicio.
class Nieve {
  Nieve._();
  static bool get on => Adornos.nieve && Adornos.activos.value;
}

/* ------------------------------------------------------------ formas (las mismas que los SVG de la web) */

/// Lee un trazo SVG sencillo (M, L, H, V, C, S y Z, en absoluto), escalado a [w]×[h] desde su viewBox [vw]×[vh].
Path _svg(String d, double vw, double vh, double w, double h) {
  final t = RegExp(r'[MLHVCSZ]|-?\d*\.?\d+').allMatches(d).map((m) => m.group(0)!).toList();
  final p = Path();
  var i = 0, cmd = 'M';
  double x = 0, y = 0, cx = 0, cy = 0;
  double n() => double.parse(t[i++]);
  double sx(double v) => v * w / vw;
  double sy(double v) => v * h / vh;
  while (i < t.length) {
    if (RegExp(r'^[A-Z]$').hasMatch(t[i])) cmd = t[i++];
    switch (cmd) {
      case 'M':
        x = n(); y = n(); p.moveTo(sx(x), sy(y)); cx = x; cy = y; cmd = 'L';
      case 'L':
        x = n(); y = n(); p.lineTo(sx(x), sy(y)); cx = x; cy = y;
      case 'H':
        x = n(); p.lineTo(sx(x), sy(y)); cx = x; cy = y;
      case 'V':
        y = n(); p.lineTo(sx(x), sy(y)); cx = x; cy = y;
      case 'C':
        final a = n(), b = n(), c = n(), e = n(); x = n(); y = n();
        p.cubicTo(sx(a), sy(b), sx(c), sy(e), sx(x), sy(y)); cx = c; cy = e;
      case 'S':
        final a = 2 * x - cx, b = 2 * y - cy, c = n(), e = n(); x = n(); y = n();
        p.cubicTo(sx(a), sy(b), sx(c), sy(e), sx(x), sy(y)); cx = c; cy = e;
      case 'Z':
        p.close();
    }
  }
  return p;
}

const _tapa = 'M3 4C3 1.5 5 0 8 0H52C55 0 57 1.5 57 4C55 7 52 5 49 7.5S43 9 40 6.5 33 5 30 8 23 9.5 20 6.5 13 5 10 7.5 5 7 3 4Z';
const _domo = 'M1 8C3 3 8 0 15 0S27 3 29 8C27 10 24 7 21 9S15 10 12 8 6 7 4 9 1 9 1 8Z';
const _banda = 'M0 0H240V5C234 9 228 4 222 7S210 11 204 6 192 3 186 8 172 10 166 5 154 4 148 8 136 10 130 6 118 3 112 7 100 11 94 6 82 4 76 8 64 10 58 5 46 3 40 8 28 10 22 6 10 4 4 7L0 5Z';

final _sombra = Paint()
  ..color = const Color(0x8C78A0DC)
  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1);
final _blanco = Paint()..color = Colors.white;

void _pinta(Canvas c, Path p, {double baja = 1}) {
  c.drawPath(p.shift(Offset(0, baja)), _sombra);
  c.drawPath(p, _blanco);
}

/* ------------------------------------------------------------ botones e insignias */

/// Capa de nieve encima de lo que tenga dentro (botón o insignia). [radio] es el de sus esquinas, para que la nieve no
/// sobresalga en los extremos redondeados; si es [redondo] (un círculo) lleva una cúpula.
class Nevado extends StatelessWidget {
  const Nevado({super.key, required this.child, this.radio = 12, this.redondo = false});
  final Widget child;
  final double radio;
  final bool redondo;
  @override
  Widget build(BuildContext context) => CustomPaint(foregroundPainter: _Tapa(radio, redondo), child: child);
}

class _Tapa extends CustomPainter {
  _Tapa(this.radio, this.redondo) : super(repaint: Adornos.activos);
  final double radio;
  final bool redondo;

  @override
  void paint(Canvas canvas, Size s) {
    if (!Nieve.on || s.height < 14 || s.width < 14) return;
    final alto = (s.height * .22).clamp(5.0, 10.0);
    if (redondo) {
      final l = s.width * .16;
      _pinta(canvas, _svg(_domo, 30, 10, s.width - 2 * l, alto).shift(Offset(l, -2)));
    } else {
      final l = math.max(2.0, math.min(radio, s.height / 2) * .6).roundToDouble();
      _pinta(canvas, _svg(_tapa, 60, 10, s.width - 2 * l, alto).shift(Offset(l, -3)));
    }
  }

  @override
  bool shouldRepaint(_Tapa o) => o.radio != radio || o.redondo != redondo;
}

/// Para los temas de botones (ButtonStyle.backgroundBuilder): la nieve sobre todo el botón.
ButtonLayerBuilder nieveBoton(double radio) => (context, states, child) => Nevado(radio: radio, child: child ?? const SizedBox());

/* ------------------------------------------------------------ banners */

/// Copos cayendo y nieve en el borde de arriba, por encima de un banner. Va dentro de un Stack con el banner:
/// `Positioned.fill(child: NieveBanner())`. No se puede tocar ni la leen los lectores de pantalla.
class NieveBanner extends StatefulWidget {
  const NieveBanner({super.key});
  @override
  State<NieveBanner> createState() => _NieveBannerState();
}

class _NieveBannerState extends State<NieveBanner> with SingleTickerProviderStateMixin {
  // 70 s: las dos capas caen un número exacto de veces su dibujo, así la vuelta no da un salto
  late final AnimationController t = AnimationController(vsync: this, duration: const Duration(seconds: 70));

  @override
  void dispose() {
    t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Adornos.activos,
        builder: (context, _) {
          if (!Nieve.on) {
            if (t.isAnimating) t.stop();
            return const SizedBox.shrink();
          }
          final quieto = MediaQuery.disableAnimationsOf(context);
          if (quieto) {
            t.stop();
          } else if (!t.isAnimating) {
            t.repeat();
          }
          return IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(child: CustomPaint(painter: _Copos(t), size: Size.infinite)),
            ),
          );
        },
      );
}

class _Copos extends CustomPainter {
  _Copos(this.t) : super(repaint: t);
  final Animation<double> t;

  // 14 puntos por dibujo, en los mismos sitios que en la web
  static final _puntos = [
    for (var i = 0; i < 14; i++) ((i * 37 + 11) % 100 / 100, (i * 53 + 7) % 100 / 100, 1 + (i % 3) * .6, .45 + (i % 4) * .13),
  ];

  void _capa(Canvas c, Size s, double lado, double baja, double opacidad) {
    final p = Paint();
    for (var ty = -lado + baja % lado; ty < s.height; ty += lado) {
      for (var tx = 0.0; tx < s.width; tx += lado) {
        for (final (x, y, r, a) in _puntos) {
          p.color = Colors.white.withValues(alpha: a * opacidad);
          c.drawCircle(Offset(tx + x * lado, ty + y * lado), r, p);
        }
      }
    }
  }

  @override
  void paint(Canvas canvas, Size s) {
    if (s.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & s);
    final seg = t.value * 70;
    _capa(canvas, s, 140, seg * 10, .85); // 700 px = 5 dibujos
    _capa(canvas, s, 220, seg * 660 / 70, .6); // 660 px = 3 dibujos
    _pinta(canvas, _svg(_banda, 240, 12, s.width, 11), baja: 1);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Copos o) => false;
}

/* ------------------------------------------------------------ icono de carga */

/// Mientras carga (1.9.1): el icono del servidor, la «c.» con sus dos rayas, dibujado con los colores de la temporada,
/// igual que en la pantalla de carga de las webs. Sustituye al círculo que gira en las pantallas.
class Cargando extends StatefulWidget {
  const Cargando({super.key, this.size = 64});
  final double size;
  @override
  State<Cargando> createState() => _CargandoState();
}

class _CargandoState extends State<Cargando> with SingleTickerProviderStateMixin {
  late final AnimationController t = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void dispose() {
    t.dispose();
    super.dispose();
  }

  static Color _mezcla(Color a, Color b, double cuanto) => Color.lerp(b, a, cuanto)!;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      t.value = .5;
    } else if (!t.isAnimating) {
      t.repeat();
    }
    final a = C.pink, b = C.purple, fondo = const Color(0xFF100C14);
    final k = widget.size / 64;
    return Semantics(
      label: 'Cargando',
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: t,
          builder: (context, _) {
            final ola = .5 - .5 * math.cos(t.value * 2 * math.pi); // 0 → 1 → 0, suave
            Widget raya(double x, double y, double w) => Positioned(
                  left: x * k,
                  top: y * k,
                  child: Transform(
                    transform: Matrix4.diagonal3Values(.72 + .28 * ola, 1, 1),
                    child: Container(
                      width: w * k,
                      height: 2 * k,
                      decoration: BoxDecoration(color: b, borderRadius: BorderRadius.circular(k), boxShadow: [BoxShadow(color: b, blurRadius: 5 * k)]),
                    ),
                  ),
                );
            Widget marca(Shader Function(Rect) shader) => ShaderMask(
                  shaderCallback: shader,
                  blendMode: BlendMode.srcIn,
                  child: Image.asset('assets/c-mark.png', width: 33 * k, height: 37 * k, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
                );
            return Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20 * k),
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_mezcla(a, fondo, .30), _mezcla(b, fondo, .26)]),
                boxShadow: [BoxShadow(color: a.withValues(alpha: .6), blurRadius: 30 * k)],
              ),
              child: Stack(children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(colors: [a.withValues(alpha: .34), a.withValues(alpha: .08)], stops: const [0, .75]),
                    ),
                  ),
                ),
                Positioned(
                  left: 11 * k,
                  top: 8 * k,
                  child: DecoratedBox(
                    decoration: BoxDecoration(boxShadow: [BoxShadow(color: a.withValues(alpha: .35 + .35 * ola), blurRadius: (2 + 4 * ola) * k)]),
                    child: Stack(children: [
                      marca((r) => LinearGradient(
                            begin: const Alignment(-.26, -1),
                            end: const Alignment(.26, 1),
                            colors: [_mezcla(a, Colors.white, .55), a, _mezcla(a, b, .55)],
                          ).createShader(r)),
                      // Brillo que cruza la letra
                      marca((r) {
                        final x = -2.5 + 5 * t.value;
                        return LinearGradient(
                          begin: Alignment(x - 1, -.4),
                          end: Alignment(x + 1, .4),
                          colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: .6), Colors.white.withValues(alpha: 0)],
                          stops: const [.35, .5, .65],
                        ).createShader(r);
                      }),
                    ]),
                  ),
                ),
                Positioned(
                  left: 47 * k,
                  top: 40 * k,
                  child: Container(
                    width: 6 * k,
                    height: 6 * k,
                    decoration: BoxDecoration(color: b.withValues(alpha: 1 - .45 * ola), boxShadow: [BoxShadow(color: b, blurRadius: 6 * k)]),
                  ),
                ),
                raya(10, 49, 43),
                raya(15, 55, 35),
              ]),
            );
          },
        ),
      ),
    );
  }
}
