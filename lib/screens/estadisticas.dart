import 'dart:math' as math;

import 'package:intl/intl.dart' show NumberFormat;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/widgets.dart' as w show Text;
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../i18n.dart';
import '../ui.dart';

/// Estadísticas de Inicio (1.8.7): el servidor manda los grupos que le tocan al rol y aquí se dibujan.
class PanelEstadisticas extends StatefulWidget {
  const PanelEstadisticas({super.key, required this.go, this.mios = const [], this.cabecera});

  /// País e idioma: al lado de los botones en el ordenador, encima en el móvil.
  final Widget? cabecera;
  final void Function(String tab) go;

  /// Cuadros que ya trae /me (cinetas, cinabrios, renovación): van en el primer grupo.
  final List<Widget> mios;
  @override
  State<PanelEstadisticas> createState() => _PanelEstadisticasState();
}

class _PanelEstadisticasState extends State<PanelEstadisticas> {
  int dias = 30;
  Map<String, dynamic>? d;
  String? error;
  bool cargando = true;
  int _pedido = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final n = ++_pedido;
    setState(() => cargando = true);
    try {
      final j = await Api.i.get('/estadisticas?dias=$dias');
      if (mounted && n == _pedido) {
        setState(() {
          d = j;
          error = null;
          cargando = false;
        });
      }
    } catch (e) {
      if (mounted && n == _pedido) {
        setState(() {
          error = e is ApiError ? e.message : 'No se han podido cargar las estadísticas.';
          cargando = false;
        });
      }
    }
  }

  VoidCallback? _ir(String? a) => switch (a) {
    null => null,
    'ideas' => () => openUrl(context, 'https://sugerencias.cinammon.net'),
    _ => () => widget.go(a),
  };

  Future<void> _verComo(List<String> roles) async {
    final r = await showModalBottomSheet<String>(context: context, backgroundColor: C.card, isScrollControlled: true, showDragHandle: true, builder: (_) => _Roles(roles: roles));
    if (r != null) Api.verComo.value = r.isEmpty ? null : r;
  }

  @override
  Widget build(BuildContext context) {
    final grupos = (d?['grupos'] as List? ?? []).cast<Map<String, dynamic>>();
    final ver = d?['ver_como'] as Map<String, dynamic>?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, k) {
            final ancho = k.maxWidth >= 860;
            final botones = Wrap(
          alignment: ancho && widget.cabecera != null ? WrapAlignment.end : WrapAlignment.start,
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final n in const [7, 30, 90])
              ChoiceChip(
                label: Text('$n días'),
                selected: dias == n,
                onSelected: (_) {
                  if (dias == n) return;
                  dias = n;
                  _load();
                },
              ),
            if (ver != null)
              OutlinedButton.icon(
                onPressed: () => _verComo((ver['roles'] as List).cast<String>()),
                icon: const Icon(LucideIcons.eye, size: 17),
                label: Text(Api.verComo.value == null ? 'Ver como otro rol' : 'Cambiar de rol'),
              ),
            if (cargando && d != null) SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: C.pink)),
          ],
        );
            if (widget.cabecera == null) return botones;
            return ancho
                ? Row(children: [SizedBox(width: 400, child: widget.cabecera), const SizedBox(width: 16), Expanded(child: botones)])
                : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [widget.cabecera!, const SizedBox(height: 10), botones]);
          },
        ),
        if (error != null) ...[
          const SizedBox(height: 12),
          Box(
            child: Row(children: [
              const Icon(LucideIcons.circleAlert, color: C.amber),
              const SizedBox(width: 12),
              Expanded(child: Text(error!)),
              TextButton(onPressed: _load, child: const Text('Reintentar')),
            ]),
          ),
        ],
        if (d == null && widget.mios.isNotEmpty) ...[const SectionTitle('Lo tuyo'), _rejilla(widget.mios)],
        if (d == null && cargando) Padding(padding: const EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: C.pink))),
        for (final (i, g) in grupos.indexed) ...[
          SectionTitle('${g['titulo']}'),
          _rejilla([
            if (i == 0) ...widget.mios,
            for (final x in (g['datos'] as List).cast<Map<String, dynamic>>())
              Dato(icon: _iconos['${x['icono']}'] ?? LucideIcons.chartColumn, n: x['n'] is num ? cifra(x['n'] as num) : '${x['n']}', t: '${x['t']}', sub: x['sub'] as String?, onTap: _ir(x['ir'] as String?)),
          ]),
          const SizedBox(height: 10),
          _Graficos([for (final x in (g['graficos'] as List).cast<Map<String, dynamic>>()) if (_hay(x)) Grafico(key: ValueKey('${g['titulo']}-${x['t']}-${d!['dias']}'), g: x)]),
        ],
      ],
    );
  }

  /// Un gráfico sin nada en el periodo solo sería un hueco vacío.
  static bool _hay(Map<String, dynamic> x) => (x['x'] as List? ?? []).isNotEmpty && ((x['s'] as List).first['v'] as List).any((n) => (n as num) != 0);

  static Widget _rejilla(List<Widget> c) => _Filas(hijos: c, minimo: 185, hueco: 8, alto: 76, minCols: 2);

  static const _iconos = {
    'server': LucideIcons.server,
    'headset': LucideIcons.headset,
    'lightbulb': LucideIcons.lightbulb,
    'calendar': LucideIcons.calendarDays,
    'users': LucideIcons.users,
    'wifi': LucideIcons.wifi,
    'messages': LucideIcons.messagesSquare,
    'check': LucideIcons.circleCheck,
    'star': LucideIcons.star,
    'bug': LucideIcons.bug,
    'alert': LucideIcons.triangleAlert,
    'wallet': LucideIcons.wallet,
    'gift': LucideIcons.gift,
    'sparkles': LucideIcons.sparkles,
  };
}

String cifra(num n, [String? u]) => '${NumberFormat.decimalPatternDigits(locale: 'es', decimalDigits: n == n.roundToDouble() ? 0 : (n.abs() < 10 ? 2 : 1)).format(n)}${u == null ? '' : ' $u'}';

/// Los gráficos: uno por fila en el móvil y los que quepan en el ordenador.
class _Graficos extends StatelessWidget {
  const _Graficos(this.hijos);
  final List<Grafico> hijos;
  @override
  Widget build(BuildContext context) => _Filas(hijos: hijos, minimo: 330, hueco: 10);
}

/// Reparte los cuadros en filas que siempre llenan el ancho: nada de huecos al final.
class _Filas extends StatelessWidget {
  const _Filas({required this.hijos, required this.minimo, required this.hueco, this.alto, this.minCols = 1});
  final List<Widget> hijos;
  final double minimo, hueco;
  final double? alto;
  final int minCols;

  @override
  Widget build(BuildContext context) => hijos.isEmpty
      ? const SizedBox()
      : LayoutBuilder(
          builder: (context, k) {
            final cols = math.max(minCols, ((k.maxWidth + hueco) / (minimo + hueco)).floor());
            final filas = (hijos.length / cols).ceil();
            final cada = hijos.length ~/ filas, sobran = hijos.length % filas;
            final out = <Widget>[];
            var i = 0;
            for (var f = 0; f < filas; f++) {
              final n = cada + (f < sobran ? 1 : 0);
              final fila = hijos.sublist(i, i + n);
              i += n;
              if (f > 0) out.add(SizedBox(height: hueco));
              if (alto == null && cols == 1) {
                out.add(fila.first);
                continue;
              }
              final row = Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final (c, h) in fila.indexed) ...[if (c > 0) SizedBox(width: hueco), Expanded(child: h is Grafico ? Grafico(key: h.key, g: h.g, llena: true) : h)],
              ]);
              out.add(alto != null ? SizedBox(height: alto, child: row) : IntrinsicHeight(child: row));
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: out);
          },
        );
}

class Dato extends StatelessWidget {
  const Dato({super.key, this.icon, this.dibujo, required this.n, required this.t, this.sub, this.onTap});
  final IconData? icon;
  final Widget? dibujo;
  final String n, t;
  final String? sub;
  final VoidCallback? onTap;

  static String _sub(String s) {
    final m = RegExp(r'^(de )?(\d+)( encendidos)?$').firstMatch(s);
    if (m == null) return tr(s);
    final n = m[2]!;
    return m[3] != null ? tr('$n encendidos') : (m[1] != null ? tr('de $n') : s);
  }

  @override
  Widget build(BuildContext context) => Box(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    onTap: onTap,
    child: Row(children: [
      dibujo ?? Icon(icon, size: 20, color: C.pink),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
          // En una sola línea: si no cabe todo, se corta lo pequeño y no el número
          w.Text.rich(
            TextSpan(children: [
              TextSpan(text: n, style: TextStyle(fontSize: n.length > 8 ? 16 : 20, fontWeight: FontWeight.w900)),
              if (sub != null) TextSpan(text: '  ${_sub(sub!)}', style: const TextStyle(color: C.green, fontSize: 11.5, fontWeight: FontWeight.w700)),
            ]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 12.5)),
        ]),
      ),
    ]),
  );
}

/// Un gráfico: línea, barras, rosca o filas. En línea y barras, al tocar (o pasar el ratón) sale el valor de ese punto.
class Grafico extends StatefulWidget {
  const Grafico({super.key, required this.g, this.llena = false});

  /// En una fila con otros, el dibujo crece hasta llenar la altura del cuadro.
  final bool llena;
  final Map<String, dynamic> g;
  @override
  State<Grafico> createState() => _GraficoState();
}

class _GraficoState extends State<Grafico> {
  int? sel;

  static List<Color> get colores => [C.pink, const Color(0xFF38BDF8), const Color(0xFF34D399), const Color(0xFFA78BFA), const Color(0xFFF472B6), const Color(0xFF94A3B8)];

  @override
  Widget build(BuildContext context) {
    final g = widget.g;
    final x = (g['x'] as List).map((e) => '$e').toList();
    final v = ((g['s'] as List).first['v'] as List).map((e) => (e as num).toDouble()).toList();
    final u = g['u'] as String?;
    final tipo = '${g['tipo']}';
    final total = v.fold<double>(0, (a, b) => a + b);
    final maxV = v.fold<double>(0, math.max);
    final serie = tipo == 'linea' || tipo == 'barras';
    final resumen = sel != null && sel! < v.length
        ? '${x[sel!]} · ${cifra(v[sel!], u)}'
        : tipo == 'linea'
        ? '${tr('Ahora')} ${cifra(v.last, u)} · ${tr('máx.')} ${cifra(maxV, u)}'
        : tipo == 'barras'
        ? '${tr('Total')} ${cifra(total, u)}'
        : null;
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${g['t']}', maxLines: 2, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        if (resumen != null) Text(resumen, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: sel == null ? C.muted : C.pink, fontSize: 12.5, fontWeight: sel == null ? FontWeight.w500 : FontWeight.w800)),
        const SizedBox(height: 12),
        _crece(serie ? _serie(x, v, maxV, tipo == 'barras', '${g['t']}. $resumen') : tipo == 'rosca' ? _rosca(x, v, total) : _filas(x, v, (g['max'] as num?)?.toDouble() ?? maxV, u)),
        if (g['nota'] != null) ...[const SizedBox(height: 8), Text('${g['nota']}', style: const TextStyle(color: C.muted, fontSize: 11.5))],
      ]),
    );
  }

  Widget _crece(Widget w) => widget.llena ? Expanded(child: w) : w;

  Widget _serie(List<String> x, List<double> v, double maxV, bool barras, String lee) {
    void toca(double dx, double w) {
      final i = barras ? (dx / w * v.length).floor() : (dx / w * (v.length - 1)).round();
      final n = i.clamp(0, v.length - 1);
      if (n != sel) setState(() => sel = n);
    }

    return Column(children: [
      _crece(Builder(
        builder: (context) => Semantics(
          label: lee,
          child: MouseRegion(
            onHover: (e) => toca(e.localPosition.dx, context.size!.width),
            onExit: (_) => setState(() => sel = null),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (e) => toca(e.localPosition.dx, context.size!.width),
              onHorizontalDragUpdate: (e) => toca(e.localPosition.dx, context.size!.width),
              child: SizedBox(height: 120, width: double.infinity, child: CustomPaint(painter: _Serie(v, maxV <= 0 ? 1 : maxV * 1.08, barras, sel, C.pink))),
            ),
          ),
        ),
      )),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        for (final i in {0, x.length ~/ 2, x.length - 1}) Flexible(child: Text(x[i], maxLines: 1, style: const TextStyle(color: C.muted, fontSize: 11))),
      ]),
    ]);
  }

  Widget _rosca(List<String> x, List<double> v, double total) => Row(children: [
    SizedBox(width: 112, height: 112, child: CustomPaint(painter: _Rosca(v, colores), child: Center(child: Text(cifra(total), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900))))),
    const SizedBox(width: 18),
    Expanded(
      child: Column(children: [
        for (var i = 0; i < x.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: colores[i % colores.length], borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 8),
              Expanded(child: Text(x[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
              Text('${cifra(v[i])} · ${total == 0 ? 0 : (v[i] * 100 / total).round()} %', style: const TextStyle(color: C.muted, fontSize: 12.5)),
            ]),
          ),
      ]),
    ),
  ]);

  Widget _filas(List<String> x, List<double> v, double top, String? u) => Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
    for (var i = 0; i < x.length; i++)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(children: [
          Row(children: [
            Expanded(child: Text(x[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
            Text(cifra(v[i], u), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 4),
          ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: top <= 0 ? 0 : (v[i] / top).clamp(0, 1), minHeight: 6, color: C.pink, backgroundColor: C.line)),
        ]),
      ),
  ]);
}

class _Serie extends CustomPainter {
  _Serie(this.v, this.top, this.barras, this.sel, this.color);
  final List<double> v;
  final double top;
  final bool barras;
  final int? sel;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final raya = Paint()
      ..color = C.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      canvas.drawLine(Offset(0, s.height * i / 2), Offset(s.width, s.height * i / 2), raya);
    }
    double y(double n) => s.height - (n / top).clamp(0.0, 1.0) * s.height;
    if (barras) {
      final paso = s.width / v.length, w = math.max(1.5, paso * .68);
      for (var i = 0; i < v.length; i++) {
        if (v[i] <= 0) continue;
        final a = math.min(y(v[i]), s.height - 2);
        canvas.drawRRect(
          RRect.fromRectAndCorners(Rect.fromLTRB(paso * i + (paso - w) / 2, a, paso * i + (paso + w) / 2, s.height), topLeft: const Radius.circular(3), topRight: const Radius.circular(3)),
          Paint()..color = sel == null || sel == i ? color : color.withValues(alpha: .4),
        );
      }
      return;
    }
    final pts = [for (var i = 0; i < v.length; i++) Offset(v.length == 1 ? s.width / 2 : s.width * i / (v.length - 1), y(v[i]))];
    final p = Path()..addPolygon(pts, false);
    canvas.drawPath(
      Path.from(p)
        ..lineTo(pts.last.dx, s.height)
        ..lineTo(pts.first.dx, s.height)
        ..close(),
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: .3), color.withValues(alpha: 0)]).createShader(Offset.zero & s),
    );
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    if (sel != null && sel! < pts.length) {
      canvas.drawLine(Offset(pts[sel!].dx, 0), Offset(pts[sel!].dx, s.height), raya);
      canvas.drawCircle(pts[sel!], 4.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_Serie o) => o.v != v || o.sel != sel || o.color != color;
}

class _Rosca extends CustomPainter {
  _Rosca(this.v, this.colores);
  final List<double> v;
  final List<Color> colores;
  @override
  void paint(Canvas canvas, Size s) {
    final t = v.fold<double>(0, (a, b) => a + b);
    if (t <= 0) return;
    final r = (Offset.zero & s).deflate(9);
    final hueco = v.length > 1 ? .04 : 0.0;
    var a = -math.pi / 2;
    for (var i = 0; i < v.length; i++) {
      final g = v[i] / t * math.pi * 2;
      canvas.drawArc(
        r,
        a + hueco / 2,
        math.max(.01, g - hueco),
        false,
        Paint()
          ..color = colores[i % colores.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16,
      );
      a += g;
    }
  }

  @override
  bool shouldRepaint(_Rosca o) => o.v != v;
}

/// «Ver como» (solo el Owner): elige con qué rol ver la app. Devuelve '' para volver a la vista propia.
class _Roles extends StatelessWidget {
  const _Roles({required this.roles});
  final List<String> roles;
  @override
  Widget build(BuildContext context) {
    const equipo = ['Admin', 'Moderator', 'Helper'];
    Widget fila(String r, IconData i, {String? pon}) => ListTile(
      leading: Icon(i, color: C.pink, size: 20),
      title: Text(pon ?? r, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: (Api.verComo.value ?? '') == r ? Icon(LucideIcons.check, color: C.pink, size: 20) : null,
      onTap: () => Navigator.pop(context, r),
    );
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .7,
        child: ListView(padding: const EdgeInsets.only(bottom: 20), children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 0, 18, 10),
            child: Text('Ver la app como otro rol', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 0, 18, 10),
            child: Text('Verás las secciones y estadísticas de ese rol, con los datos de tu cuenta. Solo cambia en esta app y tus roles no se tocan.', style: TextStyle(color: C.muted, fontSize: 13)),
          ),
          fila('', LucideIcons.crown, pon: 'Mi vista de Owner'),
          const Divider(color: C.line),
          for (final r in equipo) if (roles.contains(r)) fila(r, LucideIcons.shieldCheck),
          const Divider(color: C.line),
          for (final r in roles) if (!equipo.contains(r)) fila(r, LucideIcons.user),
        ]),
      ),
    );
  }
}

/// Franja fija mientras se ve como otro rol.
class FranjaVerComo extends StatelessWidget {
  const FranjaVerComo({super.key, required this.rol});
  final String rol;
  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFFACC15),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Row(children: [
          const Icon(LucideIcons.eye, size: 18, color: Colors.black),
          const SizedBox(width: 10),
          Expanded(child: Text('Viendo como $rol', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800, fontSize: 13.5))),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.black, visualDensity: VisualDensity.compact),
            onPressed: () => Api.verComo.value = null,
            child: const Text('Volver a mi vista', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w800)),
          ),
        ]),
      ),
    ),
  );
}
