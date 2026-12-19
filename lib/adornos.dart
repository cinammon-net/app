import 'dart:async';
import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:shared_preferences/shared_preferences.dart';

import 'i18n.dart';
import 'season.dart';
import 'ui.dart';

enum _F { hoja, petalo, copo, luz, confeti, chispa, corazon, moneda }

/// Adornos de la temporada (1.8.8), los mismos que en las webs: hojas en otoño, nieve en invierno, pétalos en
/// primavera… La temporada o la fiesta la dice el panel (Season), así que cambian solos. Se pueden quitar en Inicio.
class Adornos {
  Adornos._();
  static final activos = ValueNotifier<bool>(true);
  static final cambios = Listenable.merge([activos, Season.i.key]);

  static Future<void> carga() async {
    activos.value = (await SharedPreferences.getInstance()).getBool('adornos') ?? true;
  }

  static Future<void> cambia(bool v) async {
    activos.value = v;
    await (await SharedPreferences.getInstance()).setBool('adornos', v);
  }

  static String get clave => Season.i.key.value.split(':').first;
  static bool get nieve => clave == 'winter' || clave == 'christmas';

  static _F? get _forma => switch (clave) {
    'autumn' || 'thanksgiving' => _F.hoja,
    'winter' || 'christmas' => _F.copo,
    'spring' || 'easter' || 'book_day' || 'muertos' => _F.petalo,
    'summer' || 'halloween' => _F.luz,
    'new_years_eve' || 'new_year' || 'carnival' => _F.confeti,
    'valentine' => _F.corazon,
    'black_friday' => _F.moneda,
    'cinammon' => null, // aún no se sabe la temporada
    final k => k.startsWith('national_') ? _F.confeti : _F.chispa,
  };

  static List<Color> get _colores => switch (_forma) {
    _F.copo => const [Color(0xFFE2F0FF)],
    _F.hoja => [C.pink, C.purple, const Color(0xFFDC2626), const Color(0xFFCA8A04)],
    _F.confeti => const [Color(0xFFF472B6), Color(0xFF22D3EE), Color(0xFFA78BFA), Color(0xFFFACC15), Color(0xFF34D399)],
    _F.moneda => const [Color(0xFFF5C542)],
    _ => [C.pink, C.purple],
  };
}

/// Pone los adornos por encima de toda la app, sin estorbar: no se pueden tocar y lo de debajo se lee.
class CapaAdornos extends StatelessWidget {
  const CapaAdornos({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(children: [
    Positioned.fill(child: child),
    Positioned.fill(
      child: ListenableBuilder(
        listenable: Adornos.cambios,
        builder: (context, _) => Adornos.activos.value && Adornos._forma != null && !MediaQuery.disableAnimationsOf(context)
            ? const IgnorePointer(child: ExcludeSemantics(child: RepaintBoundary(child: _Lluvia())))
            : const SizedBox(),
      ),
    ),
  ]);
}

class _P {
  _P(math.Random r, _F f, {required bool alAzar}) {
    double en(double a, double b) => a + r.nextDouble() * (b - a);
    x = r.nextDouble();
    final (v0, v1, s0, s1) = switch (f) {
      _F.copo => (20.0, 60.0, 1.6, 5.0),
      _F.luz => (10.0, 24.0, 2.0, 4.5),
      _F.confeti => (40.0, 80.0, 4.0, 8.0),
      _ => (20.0, 46.0, 5.0, 10.0),
    };
    v = en(v0, v1);
    s = en(s0, s1);
    y = alAzar ? r.nextDouble() : null;
    fase = en(0, math.pi * 2);
    giro = en(0, math.pi * 2);
    vgiro = en(-1.4, 1.4);
    alfa = f == _F.copo ? en(.45, .85) : en(.3, .6);
    color = r.nextInt(100);
  }
  late double x, v, s, fase, giro, vgiro, alfa;
  double? y; // de 0 a 1 al empezar; null = entra por el borde
  double? py;
  late int color;
}

class _Lluvia extends StatefulWidget {
  const _Lluvia();
  @override
  State<_Lluvia> createState() => _LluviaState();
}

class _LluviaState extends State<_Lluvia> with WidgetsBindingObserver {
  final _r = math.Random();
  final _tick = ValueNotifier<int>(0);
  final _ps = <_P>[];
  Timer? _t;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _anda();
  }

  // 30 dibujos por segundo bastan, y con la app en segundo plano se para: así no gasta batería.
  void _anda() => _t ??= Timer.periodic(const Duration(milliseconds: 33), (_) => _tick.value++);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _anda();
    } else {
      _t?.cancel();
      _t = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _t?.cancel();
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.infinite, painter: _Pinta(_ps, _r, _tick, Adornos._forma ?? _F.hoja, Adornos._colores));
}

class _Pinta extends CustomPainter {
  _Pinta(this.ps, this.r, Listenable tick, this.f, this.colores) : super(repaint: tick);
  final List<_P> ps;
  final math.Random r;
  final _F f;
  final List<Color> colores;

  @override
  void paint(Canvas canvas, Size z) {
    if (z.isEmpty) return;
    final n = (z.width * z.height / 42000).round().clamp(9, 26) * (f == _F.copo ? 2 : 1);
    while (ps.length < n) {
      ps.add(_P(r, f, alAzar: true));
    }
    if (ps.length > n) ps.removeRange(n, ps.length);
    const dt = .033;
    final sube = f == _F.luz || f == _F.corazon;
    for (var i = 0; i < ps.length; i++) {
      var p = ps[i];
      p.py ??= p.y != null ? p.y! * z.height : (sube ? z.height + 20 : -20);
      p.py = p.py! + p.v * dt * (sube ? -1 : 1);
      p.fase += .7 * dt;
      p.giro += p.vgiro * dt;
      if (p.py! > z.height + 30 || p.py! < -30) {
        p = ps[i] = _P(r, f, alAzar: false)..py = sube ? z.height + 20 : -20;
      }
      canvas.save();
      canvas.translate(p.x * z.width + math.sin(p.fase) * 34, p.py!);
      canvas.rotate(p.giro);
      _dibuja(canvas, f, p.s, colores[p.color % colores.length].withValues(alpha: p.alfa));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Pinta o) => o.f != f || o.colores != colores;
}

void _dibuja(Canvas k, _F f, double s, Color c) {
  final b = Paint()..color = c;
  switch (f) {
    case _F.hoja:
      k.drawPath(Path()..moveTo(0, -s)..quadraticBezierTo(s * .95, -s * .1, 0, s)..quadraticBezierTo(-s * .95, -s * .1, 0, -s), b);
      k.drawLine(Offset(0, -s * .75), Offset(0, s * 1.35), Paint()..color = Colors.black.withValues(alpha: c.a * .55)..strokeWidth = .9);
    case _F.petalo:
      k.drawOval(Rect.fromCenter(center: Offset.zero, width: s * .9, height: s * 1.8), b);
    case _F.copo:
      if (s < 3.6) {
        k.drawCircle(Offset.zero, s, b);
      } else {
        final l = Paint()..color = c..strokeWidth = 1.1..strokeCap = StrokeCap.round;
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3, o = Offset(math.cos(a), math.sin(a)) * s * 1.5;
          k.drawLine(Offset.zero, o, l);
          for (final g in [.7, -.7]) {
            k.drawLine(o * .55, o * .55 + Offset(math.cos(a + g), math.sin(a + g)) * s * .5, l);
          }
        }
      }
    case _F.luz:
      k.drawCircle(Offset.zero, s * 2, Paint()..shader = RadialGradient(colors: [c, c.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: Offset.zero, radius: s * 2)));
    case _F.confeti:
      k.drawRect(Rect.fromCenter(center: Offset.zero, width: s, height: s / 2), b);
    case _F.chispa:
      k.drawPath(Path()..moveTo(0, -s)..quadraticBezierTo(0, 0, s, 0)..quadraticBezierTo(0, 0, 0, s)..quadraticBezierTo(0, 0, -s, 0)..quadraticBezierTo(0, 0, 0, -s), b);
    case _F.corazon:
      k.drawPath(Path()..moveTo(0, s * .6)..cubicTo(-s * 1.2, -s * .3, -s * .5, -s, 0, -s * .35)..cubicTo(s * .5, -s, s * 1.2, -s * .3, 0, s * .6), b);
    case _F.moneda:
      k.drawCircle(Offset.zero, s * .8, b);
      k.drawCircle(Offset.zero, s * .5, Paint()..color = const Color(0xFF8A5A0A).withValues(alpha: c.a)..style = PaintingStyle.stroke..strokeWidth = 1.2);
  }
}

/// El paisaje del final de Inicio, con montañas y hojas caídas (o nieve), y el botón de quitar los adornos.
class PieAdornos extends StatelessWidget {
  const PieAdornos({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Adornos.cambios,
    builder: (context, _) {
      final on = Adornos.activos.value;
      if (Adornos._forma == null) return const SizedBox();
      return Column(children: [
            if (on) ...[
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ExcludeSemantics(child: CustomPaint(size: const Size(double.infinity, 120), painter: _Paisaje(Adornos._forma!, Adornos.nieve, C.pink, C.purple, Adornos._colores))),
              ),
            ],
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => Adornos.cambia(!on),
              style: TextButton.styleFrom(foregroundColor: C.muted),
              icon: Icon(on ? LucideIcons.eyeOff : LucideIcons.sparkles, size: 16),
              label: Text(on ? 'Quitar los adornos de temporada' : 'Poner los adornos de temporada'),
            ),
          ]);
    },
  );
}

class _Paisaje extends CustomPainter {
  _Paisaje(this.f, this.nieve, this.c1, this.c2, this.colores);
  final _F f;
  final bool nieve;
  final Color c1, c2;
  final List<Color> colores;

  @override
  void paint(Canvas k, Size z) {
    double sx(double x) => x / 1200 * z.width;
    double sy(double y) => y / 120 * z.height;
    k.drawRect(Offset.zero & z, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c2.withValues(alpha: 0), c2.withValues(alpha: .22)]).createShader(Offset.zero & z));
    void monte(Path p, Color relleno, Color borde, double w) {
      k.drawPath(Path.from(p)..lineTo(z.width, z.height)..lineTo(0, z.height)..close(), Paint()..color = relleno);
      k.drawPath(p, Paint()..color = borde..style = PaintingStyle.stroke..strokeWidth = w);
    }

    final fondo = Path()..moveTo(0, sy(70));
    for (final (x, y) in const [(90, 40), (170, 75), (260, 30), (360, 80), (450, 45), (560, 85), (650, 35), (760, 78), (860, 42), (960, 82), (1060, 50), (1200, 72)]) {
      fondo.lineTo(sx(x.toDouble()), sy(y.toDouble()));
    }
    monte(fondo, Color.alphaBlend(c2.withValues(alpha: .18), C.bg), c2.withValues(alpha: .55), 1.2);
    final cerca = Path()..moveTo(0, sy(92));
    for (final (a, b, x, y) in const [(150, 60, 300, 90), (450, 116, 600, 88), (750, 60, 900, 92), (1050, 112, 1200, 86)]) {
      cerca.quadraticBezierTo(sx(a.toDouble()), sy(b.toDouble()), sx(x.toDouble()), sy(y.toDouble()));
    }
    monte(cerca, nieve ? const Color(0xFFCBD9EA) : Color.alphaBlend(c1.withValues(alpha: .2), C.bg), nieve ? Colors.white : c1.withValues(alpha: .8), 1.6);
    if (nieve) return;
    // Lo que ya ha caído, siempre en el mismo sitio
    final r = math.Random(7);
    for (var i = 0; i < z.width / 16; i++) {
      k.save();
      k.translate(r.nextDouble() * z.width, z.height - 2 - r.nextDouble() * 15);
      k.rotate(r.nextDouble() * math.pi * 2);
      _dibuja(k, f, 4 + r.nextDouble() * 5, colores[r.nextInt(colores.length)].withValues(alpha: .85));
      k.restore();
    }
  }

  @override
  bool shouldRepaint(_Paisaje o) => o.f != f || o.c1 != c1 || o.c2 != c2;
}
