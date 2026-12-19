part of 'economia.dart';

/// economia.cinammon.net y lo que faltaba de babel.cinammon.net con pantallas propias (1.8.0). El panel manda cada apartado en
/// bloques (Api/AppEcoGuiaController, /eco/guia/*) con los mismos datos que la web; aquí solo se dibujan.

/* ------------------------------------------------------------------ piezas */

/// Dibujo de la economía con su archivo entero (png o gif), sin suavizar los píxeles.
class _Dib extends StatelessWidget {
  const _Dib(this.file, {this.w, this.h, this.fit = BoxFit.contain});
  final String file;
  final double? w, h;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) => Image.network(
    '$_ico$file',
    width: w,
    height: h,
    fit: fit,
    filterQuality: FilterQuality.none,
    errorBuilder: (_, _, _) => SizedBox(
      width: w,
      height: h,
      child: const Icon(LucideIcons.package, color: C.muted),
    ),
  );
}

/// Los dibujos grandes (576×352) ocupan todo el ancho sin deformarse.
class _Escena extends StatelessWidget {
  const _Escena(this.file);
  final String file;
  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: file == 'portada.gif' ? 1120 / 352 : 576 / 352,
    child: _Dib(file, w: double.infinity, fit: BoxFit.cover),
  );
}

class _Precio extends StatelessWidget {
  const _Precio(this.n);
  final int n;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Cinabrio(size: 16),
      const SizedBox(width: 4),
      Text(
        fmtN(n),
        style: const TextStyle(fontWeight: FontWeight.w800, color: C.amber, fontSize: 13.5),
      ),
    ],
  );
}

Color _colorHex(dynamic h, [Color def = C.amber]) {
  final v = int.tryParse('${h ?? ''}'.replaceAll('#', ''), radix: 16);
  return v == null ? def : Color(0xFF000000 | v);
}

/// «hoy, 18:30», «mañana, 20:00» o «viernes, 18:00», en la hora del móvil.
String cuandoEs(int ts) {
  final d = DateTime.fromMillisecondsSinceEpoch(ts * 1000), n = DateTime.now();
  final dias = DateTime(d.year, d.month, d.day).difference(DateTime(n.year, n.month, n.day)).inHours / 24;
  const sem = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
  final dia = dias.round() == 0 ? 'hoy' : (dias.round() == 1 ? 'mañana' : (dias > 1 && dias < 7 ? sem[d.weekday - 1] : '${d.day}/${d.month}'));
  return '$dia, ${_hora(ts)}';
}

String _hora(int ts) {
  final d = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

Future<void> _copia(BuildContext context, String s) async {
  await Clipboard.setData(ClipboardData(text: s));
  if (context.mounted) toast(context, 'Copiado: $s');
}

class _Ordenes extends StatelessWidget {
  const _Ordenes(this.items);
  final List<String> items;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final o in items)
        ActionChip(
          avatar: const Icon(LucideIcons.copy, size: 14, color: C.muted),
          label: Text(o),
          onPressed: () => _copia(context, o),
        ),
    ],
  );
}

List<String> _textos(dynamic v) => v is List ? v.map((e) => '$e').toList() : const [];

/* ------------------------------------------------------------------ explorar (portada) */

class _Explorar extends StatefulWidget {
  const _Explorar();
  @override
  State<_Explorar> createState() => _ExplorarState();
}

class _ExplorarState extends State<_Explorar> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/eco/guia'),
      builder: (context, d, reload) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(14), child: const _Escena('portada.gif')),
          const SizedBox(height: 12),
          const Text('Todo lo que hay en la economía: precios, misiones, mascotas, regiones y cómo se juega a cada cosa.', style: TextStyle(color: C.muted)),
          for (final g in _l(d['grupos'])) ...[
            SectionTitle('${g['nombre']}'),
            _Columnas(
              min: 150,
              children: [
                for (final a in _l(g['apartados']))
                  Box(
                    padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
                    onTap: () {
                      final cat = const {'roles': 0, 'mercado': 1}[a['k']]; // lo que se compra, directo a la tienda
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => cat != null ? TiendaEcoScreen(cat: cat) : EcoSeccionScreen(k: '${a['k']}', nombre: '${a['nombre']}'),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        _Dib('${a['img']}', w: 40, h: 40),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${a['nombre']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, height: 1.2)),
                              Text(
                                '${a['desc']}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: C.muted, fontSize: 11.5, height: 1.25),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Columnas de ancho igual que caben (una en el móvil, dos o más en el ordenador).
class _Columnas extends StatelessWidget {
  const _Columnas({required this.children, required this.min, this.gap = 8});
  final List<Widget> children;
  final double min, gap;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, b) {
      final n = ((b.maxWidth + gap) / (min + gap)).floor().clamp(1, 8);
      final w = ((b.maxWidth - gap * (n - 1)) / n).floorToDouble();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i += n) ...[
            if (i > 0) SizedBox(height: gap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = i; j < i + n && j < children.length; j++) ...[if (j > i) SizedBox(width: gap), SizedBox(width: w, child: children[j])],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

/* ------------------------------------------------------------------ un apartado */

class EcoSeccionScreen extends StatelessWidget {
  const EcoSeccionScreen({super.key, required this.k, this.nombre});
  final String k;
  final String? nombre;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(nombre ?? 'Economía', style: const TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Loader<Map<String, dynamic>>(
          load: () => Api.i.get('/eco/guia/$k'),
          builder: (context, d, reload) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              if (d['img'] != null) ...[ClipRRect(borderRadius: BorderRadius.circular(14), child: _Escena('${d['img']}')), const SizedBox(height: 14)],
              Text('${d['titulo']}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              if ('${d['desc']}'.isNotEmpty) ...[const SizedBox(height: 6), Text('${d['desc']}', style: const TextStyle(color: C.muted, height: 1.45))],
              const SizedBox(height: 14),
              _EcoBloques(_l(d['bloques'])),
            ],
          ),
        ),
      ),
    ),
  );
}

class _EcoBloques extends StatelessWidget {
  const _EcoBloques(this.bloques);
  final List<Map<String, dynamic>> bloques;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final b in bloques) Padding(padding: const EdgeInsets.only(bottom: 10), child: _bloque(context, b))],
  );

  Widget _bloque(BuildContext context, Map<String, dynamic> b) {
    final items = _l(b['items']);
    return switch (b['t']) {
      'texto' => Text('${b['s']}', style: const TextStyle(color: C.muted, height: 1.45)),
      'titulo' => Transform.translate(offset: const Offset(0, 4), child: SectionTitle('${b['s']}')),
      'sub' => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text('${b['s']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
      ),
      'ordenes' => _Ordenes(_textos(b['items'])),
      'boton' => Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(onPressed: () => openUrl(context, '${b['url']}', external: true), icon: const Icon(LucideIcons.externalLink, size: 18), label: Text('${b['s']}')),
      ),
      'tarjetas' => _Columnas(min: 250, gap: 10, children: [for (final x in items) _tarjeta(context, x)]),
      'lista' => Box(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(children: [for (final x in items) _linea(context, x)]),
      ),
      'rejilla' => _Columnas(min: 104, children: [for (final x in items) _casilla(context, x)]),
      'etiquetas' => Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final x in items)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: C.card,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: C.line),
              ),
              child: Text.rich(
                TextSpan(
                  text: '${x['nombre']}',
                  children: [
                    if (x['nota'] != null)
                      TextSpan(
                        text: '  ${x['nota']}',
                        style: const TextStyle(color: C.muted, fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                  ],
                ),
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
        ],
      ),
      'tabla' => _tabla(b),
      'bolsa' => Box(child: Column(children: [for (final x in items) _empresa(x)])),
      'pliegues' => Column(children: [for (final x in items) _Pliegue(x, key: ValueKey('${x['trozo']}'))]),
      'pestanas' => _Pestanas(items),
      _ => const SizedBox.shrink(),
    };
  }

  String? _pie(Map<String, dynamic> x) => x['at'] != null ? '${x['cuando']}: ${cuandoEs(_i(x['at']))}' : (x['pie'] == null ? null : '${x['pie']}');

  Widget _tarjeta(BuildContext context, Map<String, dynamic> x) {
    final pie = _pie(x);
    return Box(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (x['img'] != null) _Escena('${x['img']}'),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (x['mini'] != null) ...[_Dib('${x['mini']}', w: 26, h: 26), const SizedBox(width: 8)],
                    Expanded(
                      child: Text('${x['nombre']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    ),
                  ],
                ),
                if (x['desc'] != null) ...[const SizedBox(height: 4), Text('${x['desc']}', style: const TextStyle(color: C.muted, fontSize: 13.5, height: 1.4))],
                if (x['pro'] != null) ...[const SizedBox(height: 6), Text('A favor: ${x['pro']}', style: const TextStyle(color: C.green, fontSize: 13.5))],
                if (x['contra'] != null) ...[const SizedBox(height: 4), Text('En contra: ${x['contra']}', style: const TextStyle(color: Color(0xFFFF9A9F), fontSize: 13.5))],
                if (pie != null || x['precio'] != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(pie ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                      ),
                      if (x['precio'] != null) _Precio(_i(x['precio'])),
                    ],
                  ),
                ],
                if (x['ordenes'] != null) ...[const SizedBox(height: 10), _Ordenes(_textos(x['ordenes']))],
                if (x['url'] != null) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(onPressed: () => openUrl(context, '${x['url']}', external: true), icon: const Icon(LucideIcons.externalLink, size: 16), label: Text('${x['boton'] ?? 'Abrir'}')),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _linea(BuildContext context, Map<String, dynamic> x) {
    final pie = _pie(x);
    final fila = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Dib('${x['img']}', w: 42, h: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${x['nombre']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                if (x['desc'] != null) Text(limpio('${x['desc']}'), style: const TextStyle(color: C.muted, fontSize: 13, height: 1.35)),
                if (x['nota'] != null) Text('${x['nota']}', style: TextStyle(color: x['bien'] == false ? C.muted : (x['bien'] == true ? C.green : C.amber), fontSize: 12.5)),
                if (pie != null) Text(pie, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                if (_l(x['imgs']).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [for (final m in _l(x['imgs'])) Tooltip(message: '${m['nombre']}', child: _Dib('${m['img']}', w: 34, h: 34))],
                    ),
                  ),
              ],
            ),
          ),
          if (x['precio'] != null) ...[const SizedBox(width: 8), _Precio(_i(x['precio']))],
          if (x['copia'] != null)
            const Padding(
              padding: EdgeInsets.only(left: 8, top: 10),
              child: Icon(LucideIcons.copy, size: 16, color: C.muted),
            ),
        ],
      ),
    );
    return x['copia'] == null ? fila : InkWell(onTap: () => _copia(context, '${x['copia']}'), child: fila);
  }

  /// Dibujo de la casilla: normal, un pelaje (una casilla de 5×5) o la muestra de un título, marco o color.
  static Widget _muestra(Map<String, dynamic> x, double s) {
    final c = _colorHex(x['color']);
    if (x['sprite'] != null) {
      final i = _i(x['sprite']);
      return ClipRect(
        child: SizedBox(
          width: s,
          height: s,
          child: OverflowBox(
            alignment: Alignment.topLeft,
            maxWidth: s * 5,
            maxHeight: s * 5,
            child: Transform.translate(
              offset: Offset(-s * (i % 5), -s * (i ~/ 5)),
              child: _Dib('${x['img']}', w: s * 5, h: s * 5, fit: BoxFit.fill),
            ),
          ),
        ),
      );
    }
    if (x['muestra'] == 'marcos') {
      return Container(
        width: s,
        height: s,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(s * .2),
          border: Border.all(color: c, width: s * .08),
        ),
        child: Cinabrio(size: s * .5),
      );
    }
    if (x['muestra'] == 'colores') {
      return SizedBox(
        height: s,
        child: Center(
          child: FittedBox(
            child: Text(
              'Tu nombre',
              style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ),
        ),
      );
    }
    if (x['img'] == null)
      return SizedBox(
        height: s,
        child: Icon(LucideIcons.award, size: s * .6, color: C.amber),
      );
    return _Dib('${x['img']}', w: s, h: s);
  }

  Widget _casilla(BuildContext context, Map<String, dynamic> x) {
    final mas = x['desc'] != null || x['receta'] != null || x['comprar'] != null;
    return Box(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
      onTap: mas ? () => _ficha(context, x) : null,
      child: Column(
        children: [
          _muestra(x, 56),
          const SizedBox(height: 6),
          Text(
            '${x['nombre']}',
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, height: 1.25),
          ),
          if (x['nota'] != null)
            Text(
              '${x['nota']}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: C.muted, fontSize: 11.5),
            ),
          if (x['precio'] != null) ...[const SizedBox(height: 4), FittedBox(fit: BoxFit.scaleDown, child: _Precio(_i(x['precio'])))],
        ],
      ),
    );
  }

  void _ficha(BuildContext context, Map<String, dynamic> x) => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          children: [
            _muestra(x, 112),
            const SizedBox(height: 12),
            Text(
              '${x['nombre']}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 19),
            ),
            if (x['nota'] != null) Text('${x['nota']}', style: const TextStyle(color: C.muted)),
            if (x['desc'] != null) ...[const SizedBox(height: 8), Text(limpio('${x['desc']}'), textAlign: TextAlign.center, style: const TextStyle(height: 1.45))],
            if (x['precio'] != null) ...[const SizedBox(height: 10), _Precio(_i(x['precio']))],
            if (x['receta'] != null) ...[
              const SizedBox(height: 14),
              const Text('Para fabricarlo', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              for (final r in _textos(x['receta'])) Text(r, style: const TextStyle(color: C.muted, height: 1.5)),
            ],
            if (x['comprar'] != null) ...[
              const SizedBox(height: 16),
              EsperaBoton(
                label: 'Comprar y ponérmelo',
                icon: LucideIcons.shoppingBag,
                onPressed: () async {
                  final r = await _run(context, '/eco/tienda', {'accion': 'objeto', 'item': x['comprar']});
                  if (r == null || !context.mounted) return;
                  Navigator.pop(context);
                  toast(context, 'Comprado: ${r['nombre']} por ${fmtN(_i(r['pagado']))}. Ya lo llevas puesto.');
                },
              ),
            ],
          ],
        ),
      ),
    ),
  );

  Widget _tabla(Map<String, dynamic> b) {
    Widget celda(String s, bool cab) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
      child: Text(
        s,
        style: TextStyle(fontSize: cab ? 12 : 13.5, color: cab ? C.muted : C.text, fontWeight: cab ? FontWeight.w600 : FontWeight.w700),
      ),
    );
    return Box(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Table(
        border: const TableBorder(horizontalInside: BorderSide(color: C.line)),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(children: [for (final c in _textos(b['cab'])) celda(c, true)]),
          for (final f in (b['filas'] as List? ?? [])) TableRow(children: [for (final c in _textos(f)) celda(c, false)]),
        ],
      ),
    );
  }

  Widget _empresa(Map<String, dynamic> x) {
    final cam = _d(x['cambio']), sube = cam >= 0, col = sube ? C.green : const Color(0xFFFF8A92);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          _Dib('${x['img']}', w: 38, h: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${x['nombre']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${x['desc']}', style: const TextStyle(color: C.muted, fontSize: 12)),
              ],
            ),
          ),
          SizedBox(width: 76, height: 32, child: CustomPaint(painter: _Linea([for (final v in (x['h'] as List? ?? [])) _d(v)], col))),
          const SizedBox(width: 10),
          SizedBox(
            width: 62,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(_dec(_d(x['p']), 2), style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                Text(
                  '${sube ? '+' : ''}${_dec(cam, 1)} %',
                  style: TextStyle(color: col, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _dec(double n, int d) => n.toStringAsFixed(d).replaceAll('.', ',');

class _Linea extends CustomPainter {
  _Linea(this.h, this.color);
  final List<double> h;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (h.length < 2) return;
    final a = h.reduce((x, y) => x < y ? x : y), b = h.reduce((x, y) => x > y ? x : y) - a;
    final p = Path();
    for (final (i, v) in h.indexed) {
      final x = size.width * i / (h.length - 1), y = size.height - 2 - (size.height - 4) * (b == 0 ? .5 : (v - a) / b);
      i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
    }
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Linea o) => o.h != h || o.color != color;
}

class _Pestanas extends StatefulWidget {
  const _Pestanas(this.items);
  final List<Map<String, dynamic>> items;
  @override
  State<_Pestanas> createState() => _PestanasState();
}

class _PestanasState extends State<_Pestanas> {
  int _n = 0;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Chips(nombres: [for (final x in widget.items) '${x['nombre']}'], sel: _n, onSel: (i) => setState(() => _n = i)),
      const SizedBox(height: 12),
      if (widget.items.isNotEmpty) _EcoBloques(_l(widget.items[_n.clamp(0, widget.items.length - 1)]['bloques'])),
    ],
  );
}

/// Opciones en las líneas que hagan falta: se ven todas, sin deslizar.
class _Chips extends StatelessWidget {
  const _Chips({required this.nombres, required this.sel, required this.onSel});
  final List<String> nombres;
  final int sel;
  final void Function(int) onSel;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [for (final (i, n) in nombres.indexed) ChoiceChip(label: Text(n), selected: i == sel, showCheckmark: false, selectedColor: C.tintStrong, onSelected: (_) => onSel(i))],
  );
}

/// Región, familia o especie: se abre al tocarla y entonces pide su lista.
class _Pliegue extends StatefulWidget {
  const _Pliegue(this.x, {super.key});
  final Map<String, dynamic> x;
  @override
  State<_Pliegue> createState() => _PliegueState();
}

class _PliegueState extends State<_Pliegue> {
  bool _abierto = false;
  String? _error;
  List<Map<String, dynamic>>? _b;

  Future<void> _pide() async {
    setState(() => _error = null);
    try {
      final j = await Api.i.get('/eco/guia/trozo/${widget.x['trozo']}');
      if (mounted) setState(() => _b = _l(j['bloques']));
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiError ? e.message : 'Sin conexión.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final x = widget.x;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Box(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () {
                setState(() => _abierto = !_abierto);
                if (_abierto && _b == null && x['trozo'] != null) _pide();
              },
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: _Dib('${x['img']}', w: x['ancha'] == true ? 78 : 48, h: 48, fit: x['ancha'] == true ? BoxFit.cover : BoxFit.contain),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${x['nombre']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          if (x['nota'] != null) Text('${x['nota']}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    Icon(_abierto ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 20, color: C.muted),
                  ],
                ),
              ),
            ),
            if (_abierto)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (x['bloques'] != null) _EcoBloques(_l(x['bloques'])),
                    if (_b != null)
                      _EcoBloques(_b!)
                    else if (_error != null)
                      TextButton.icon(onPressed: _pide, icon: const Icon(LucideIcons.refreshCw, size: 16), label: Text('$_error Tocar para reintentar.'))
                    else if (x['trozo'] != null)
                      const Padding(
                        padding: EdgeInsets.all(18),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/* ------------------------------------------------------------------ recibo de un tradeo */

class TradeoScreen extends StatelessWidget {
  const TradeoScreen({super.key, required this.code});
  final String code;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Recibo de un tradeo')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: Loader<Map<String, dynamic>>(
          load: () => Api.i.get('/eco/tradeo/${Uri.encodeComponent(code)}'),
          builder: (context, d, reload) {
            final f = DateTime.fromMillisecondsSinceEpoch(_i(d['at']) * 1000);
            Widget lado(Map<String, dynamic> x) => Box(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${x['nombre']} dio', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 8),
                  for (final l in _ladoTradeo(x)) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('· $l')),
                  if (_i(x['c']) > 0) ...[
                    const SizedBox(height: 6),
                    Text('Llegaron ${fmtN(_i(x['neto']))} cinabrios: el resto fue la comisión de los pagos (8 %).', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                  ],
                ],
              ),
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    avatar: const Icon(LucideIcons.copy, size: 14, color: C.muted),
                    label: Text('${d['code']}'),
                    onPressed: () => _copia(context, '${d['code']}'),
                  ),
                ),
                const SizedBox(height: 6),
                Text('Hecho el ${f.day}/${f.month}/${f.year} a las ${_hora(_i(d['at']))}.', style: const TextStyle(color: C.muted)),
                const SizedBox(height: 14),
                lado(_m(d['a'])),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Icon(LucideIcons.arrowUpDown, color: C.muted),
                ),
                lado(_m(d['b'])),
                const SizedBox(height: 14),
                const Box(
                  color: Color(0xFF0F2A1B),
                  child: Text(
                    'Este recibo lo guarda Cinammon en el momento del tradeo y no se puede cambiar. Si alguien dice que fue distinto, este es el que vale.',
                    style: TextStyle(color: Color(0xFFB7F0CC), height: 1.45),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

List<String> _ladoTradeo(Map<String, dynamic> x, {bool neto = false}) {
  final c = _i(neto ? x['neto'] : x['c']);
  final l = [if (c > 0) '${fmtN(c)} cinabrios', ..._textos(x['cosas'])];
  return l.isEmpty ? ['nada'] : l;
}

/* ------------------------------------------------------------------ lo demás de la torre */

/// babel.cinammon.net más allá de la obra: zonas y guardianes, quién vive en cada planta, el ascenso de prueba, la economía y las reglas.
class BabelMasScreen extends StatelessWidget {
  const BabelMasScreen({super.key, this.tab = 0});
  final int tab;

  static const reglas = {
    'Levantar la torre': [
      'Cada piso pide cinabrios, madera, piedra, víveres y planos. Si falta algo, no se termina.',
      'Los materiales salen de talar, minar y pescar, y vale cualquiera.',
      'Un plano es un acertijo resuelto. Hay hasta 20 al día por persona; tras fallar se espera más.',
      'El último piso de cada zona lo defiende un guardián. Cada acierto le quita vida y cada fallo le devuelve un poco.',
      'En los pisos 5, 15, 25… se vota una sala. Su ventaja es para todos mientras el piso siga en pie.',
      'A veces hay una avería. Si no se arregla entre varios a tiempo, se pierde parte de la obra.',
      'Si el desgaste puede con la obra, se cae el último piso. Para rehacerlo solo hacen falta cinabrios.',
    ],
    'Ganar, guardar y cambiar': [
      'La cartera tiene un tope según tu nivel. Lo que no cabe se pierde.',
      'Crimen y robos tienen un tope diario: por encima solo llega el 10 %.',
      'La Cámara no se puede robar y da un 0,4 % al día. Sacar cuesta un 2 %.',
      'Pagar a alguien cuesta un 8 %; vender en el mercado, un 10 %.',
      'Cada lunes, el diezmo: un 3 % de lo que pase de 8.000 va a la torre.',
      'En Discord, con /cambiar, los conviertes en cinetas de la tienda: desde el nivel 5 y hasta 70 por semana.',
    ],
    'Sin trampas': [
      'Una cartera por persona: las multicuentas unidas a la web lo comparten todo.',
      'Sin la web vinculada no se puede pagar, robar, vender ni cambiar a cinetas.',
      'Las cuentas de Discord de menos de 14 días no ganan nada.',
      'Todo se decide en el servidor de Cinammon: nadie puede trucar un botón.',
      'Las respuestas imposibles de rápidas avisan al staff, que puede congelar una cartera.',
      'Las cuentas que parecen de la misma persona no pueden pagarse, robarse ni jugar juntas.',
    ],
  };

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 5,
    initialIndex: tab,
    child: Scaffold(
      appBar: AppBar(title: const Text('La Torre de Babel')),
      body: Column(
        children: [
          const _MenuPestanas([
            (LucideIcons.shield, 'Zonas'),
            (LucideIcons.users, 'Plantas'),
            (LucideIcons.arrowUpFromLine, 'Ascenso'),
            (LucideIcons.chartLine, 'Economía'),
            (LucideIcons.scale, 'Reglas'),
          ], cols: 5),
          Expanded(
            child: Loader<Map<String, dynamic>>(
              load: () => Api.i.get('/eco/babel'),
              builder: (context, d, reload) => TabBarView(
                children: [
                  _pagina('Diez zonas, diez guardianes', 'El último piso de cada zona lo defiende alguien. Los acertijos se complican cuanto más alto estamos.', _zonas(d)),
                  _pagina(
                    'Quién vive en cada planta',
                    'Es la torre de rangos, de 300 pisos. Subes con lo que tienes, tu experiencia y lo que aportas a la obra. En el 300 solo cabe quien va primero.',
                    _plantas(context, d),
                  ),
                  _pagina(
                    'Prueba el ascenso',
                    'Son 30 pisos. En cada uno hay una piedra agrietada: si la pisas, lo pierdes todo. Cada cinco pisos, una puerta con un acertijo. Puedes plantarte antes de abrirla, pero no después.',
                    [AscensoPrueba(_m(d['ascenso']))],
                  ),
                  _pagina('Cómo va la economía', 'Cuantos más cinabrios hay por persona, más sube el índice: la tienda se encarece y cambiar a cinetas cuesta más.', _economia(_m(d['economia']))),
                  _pagina('Las reglas', null, [
                    for (final e in reglas.entries) ...[
                      SectionTitle(e.key),
                      Box(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final r in e.value)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 5),
                                child: Text('· $r', style: const TextStyle(height: 1.4)),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _pagina(String t, String? s, List<Widget> l) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 900),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Text(t, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
          if (s != null) ...[const SizedBox(height: 6), Text(s, style: const TextStyle(color: C.muted, height: 1.45))],
          const SizedBox(height: 14),
          ...l,
        ],
      ),
    ),
  );

  List<Widget> _zonas(Map<String, dynamic> d) => [
    _Columnas(
      min: 300,
      children: [
        for (final z in _l(d['zonas']))
          Box(
            color: z['aqui'] == true ? Color.alphaBlend(_colorHex(z['color']).withValues(alpha: .2), C.card) : null,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _Dib('${z['img']}', w: 60, h: 60),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${z['nombre']}',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: _colorHex(z['color'])),
                      ),
                      Text('${z['guardian']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                      if (z['sala'] != null) Text('${z['sala']}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                      Text(
                        z['vencido'] == true ? 'Vencido' : (z['aqui'] == true ? 'Estamos aquí' : 'Pisos ${z['desde']} a ${z['hasta']}'),
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: z['vencido'] == true ? C.green : (z['aqui'] == true ? C.text : C.muted)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  ];

  List<Widget> _plantas(BuildContext context, Map<String, dynamic> d) => [
    for (final p in _l(d['plantas']))
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Box(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('${p['nombre']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                  ),
                  Text(p['desde'] == p['hasta'] ? 'Piso ${p['desde']}' : 'Pisos ${p['desde']} a ${p['hasta']}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                ],
              ),
              const SizedBox(height: 6),
              if (_l(p['gente']).isEmpty)
                const Text('Nadie todavía', style: TextStyle(color: C.muted, fontSize: 13))
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final g in _l(p['gente']))
                      ActionChip(
                        label: Text('${g['piso']} · ${g['name']}'),
                        onPressed: '${g['name']}'.startsWith('Alguien') ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => PersonaEcoScreen(nombre: '${g['name']}'))),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
  ];

  List<Widget> _economia(Map<String, dynamic> e) {
    final h = _l(e['historial']);
    final max = h.fold<int>(1, (a, x) => _i(x['masa']) > a ? _i(x['masa']) : a);
    String dia(Map<String, dynamic> x) => '${x['d']}'.substring(5).split('-').reversed.join('/');
    Widget num(String n, String t) => Box(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(n, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
          ),
          Text(t, style: const TextStyle(color: C.muted, fontSize: 12.5)),
        ],
      ),
    );
    return [
      _Columnas(
        min: 140,
        children: [
          num(_dec(_d(e['indice']), 2), 'índice de precios'),
          num(fmtN(_i(e['cambio'])), 'cinabrios por 1 cineta'),
          num(fmtN(_i(e['masa'])), 'cinabrios en total'),
          num(fmtN(_i(e['jugadores'])), 'personas jugando'),
          num(fmtN(_i(e['presos'])), 'en la celda'),
        ],
      ),
      if (h.length > 1) ...[
        const SectionTitle('Cinabrios en total'),
        Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Lo que suman todas las carteras y cámaras, día a día. Toca una barra para ver el detalle.', style: TextStyle(color: C.muted, fontSize: 13)),
              const SizedBox(height: 12),
              SizedBox(
                height: 120,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final x in h)
                      Expanded(
                        child: Tooltip(
                          triggerMode: TooltipTriggerMode.tap,
                          message: '${dia(x)}: ${fmtN(_i(x['masa']))} cinabrios, índice ${_dec(_d(x['indice']), 2)}, ${x['jugadores']} personas',
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            height: 2 + 116 * _i(x['masa']) / max,
                            decoration: BoxDecoration(color: x == h.last ? C.amber : C.amber.withValues(alpha: .45), borderRadius: BorderRadius.circular(3)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              _extremos(dia(h.first), dia(h.last)),
            ],
          ),
        ),
        const SectionTitle('Índice de precios'),
        Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('1,00 es lo normal. Por debajo, trabajar paga más; por encima, menos.', style: TextStyle(color: C.muted, fontSize: 13)),
              const SizedBox(height: 12),
              SizedBox(
                height: 90,
                width: double.infinity,
                child: CustomPaint(painter: _Linea([for (final x in h) _d(x['indice'])], C.pink)),
              ),
              const SizedBox(height: 6),
              _extremos('${dia(h.first)} · ${_dec(_d(h.first['indice']), 2)}', '${dia(h.last)} · ${_dec(_d(h.last['indice']), 2)}'),
            ],
          ),
        ),
      ],
    ];
  }

  Widget _extremos(String a, String b) => Row(
    children: [
      Text(a, style: const TextStyle(color: C.muted, fontSize: 11.5)),
      const Spacer(),
      Text(b, style: const TextStyle(color: C.muted, fontSize: 11.5)),
    ],
  );
}

/// El ascenso de prueba de babel.cinammon.net: con 100 cinabrios de mentira, todo pasa en la app.
class AscensoPrueba extends StatefulWidget {
  const AscensoPrueba(this.d, {super.key});
  final Map<String, dynamic> d;
  @override
  State<AscensoPrueba> createState() => _AscensoPruebaState();
}

class _AscensoPruebaState extends State<AscensoPrueba> {
  late final _filas = _l(widget.d['tabla']);
  late final _puertas = _m(widget.d['puertas']);
  final _azar = Random();
  int _piso = 0, _partida = 0, _mala = 0;
  double _lleva = 100;
  String _texto = '';
  String? _fin;
  // 0 cerrada, 1 memorizando, 2 pregunta
  int _puerta = 0;
  int? _pisada, _elegida;

  int get _n => _i(_filas[_piso]['piedras']);
  double _mult(int p) => _d(_filas[p]['mult']);

  @override
  void initState() {
    super.initState();
    _ronda('Aquí juegas con 100 cinabrios de mentira. ${_filas.isEmpty ? '' : 'Elige una piedra.'}');
  }

  void _ronda(String t) {
    _texto = t;
    _puerta = 0;
    _pisada = _elegida = null;
    if (_piso < _filas.length && _n > 0) _mala = _azar.nextInt(_n);
  }

  void _sube() {
    _lleva = 100 * _mult(_piso);
    _piso++;
    if (_piso >= _filas.length) {
      _fin = '¡Has llegado arriba!';
      _texto = 'Treinta pisos y seis puertas sin caerte. Casi nadie lo consigue.';
      return;
    }
    _ronda('${_n > 0 ? 'Aguanta. El siguiente piso paga x' : 'Delante hay una puerta con un acertijo. Si aciertas, paga x'}${_dec(_mult(_piso), 2)}. ¿Sigues o te plantas?');
  }

  void _pisa(int i) => setState(() {
    if (i != _mala) return _sube();
    _pisada = i;
    _fin = 'Estaba agrietada';
    _texto = 'Caes desde el piso ${_piso + 1}.${_piso > 0 ? ' Si te hubieras plantado antes, te llevabas ${fmtN(_lleva)}.' : ''}';
    _lleva = 0;
  });

  void _responde(int i, int buena) => setState(() {
    if (i == buena) return _sube();
    _elegida = i;
    _lleva = 0;
    _fin = 'No era esa';
    _texto = 'La respuesta buena está en verde. La puerta se cierra y caes desde el piso ${_piso + 1}.';
  });

  void _otra() => setState(() {
    _piso = 0;
    _partida++;
    _lleva = 100;
    _fin = null;
    _ronda('Aquí juegas con 100 cinabrios de mentira. Elige una piedra.');
  });

  void _planta() => setState(() {
    _fin = 'Te plantas en el piso $_piso';
    _texto = 'Buena decisión: has multiplicado lo tuyo por ${_dec(_lleva / 100, 2)}.';
  });

  @override
  Widget build(BuildContext context) {
    if (_filas.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Box(
          color: C.tint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_fin ?? 'Piso ${_piso + 1}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(_texto, style: const TextStyle(color: C.muted, height: 1.4)),
              const SizedBox(height: 14),
              if (_piso < _filas.length) _n > 0 ? _piedras() : _laPuerta(),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _fin == null ? 'Llevas ${fmtN(_lleva)}' : (_lleva > 0 ? 'Te llevas ${fmtN(_lleva)}' : 'Te quedas sin nada'),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: C.amber),
                    ),
                  ),
                  FilledButton(onPressed: _fin != null ? _otra : (_piso == 0 || _puerta > 0 ? null : _planta), child: Text(_fin != null ? 'Jugar otra vez' : 'Plantarme')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'El de verdad se juega en Discord con /babel ascender. Las piedras se fijan antes de empezar y al acabar puedes comprobar que no han cambiado.',
          style: TextStyle(color: C.muted, fontSize: 13, height: 1.4),
        ),
        const SectionTitle('Lo que paga cada piso'),
        _Columnas(
          min: 96,
          gap: 6,
          children: [
            for (final (i, f) in _filas.indexed)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: i == _piso && _fin == null ? C.tintStrong : (i < _piso ? C.green.withValues(alpha: .12) : C.card),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: i == _piso && _fin == null ? C.pink : C.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${f['piso']} · x${_dec(_d(f['mult']), 2)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                    Text(_i(f['piedras']) > 0 ? '${f['piedras']} piedras' : 'puerta', style: TextStyle(fontSize: 11.5, color: _i(f['piedras']) > 0 ? C.muted : C.amber)),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _piedras() => Row(
    children: [
      for (var i = 0; i < _n; i++)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Semantics(
              button: true,
              label: 'Piedra ${i + 1}',
              child: Material(
                color: _pisada != null && i == _mala ? const Color(0xFF5A2530) : Color(_fin == null ? 0xFF6F7990 : 0xFF3A3F4C),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _fin != null ? null : () => _pisa(i),
                  child: SizedBox(height: 54, child: _pisada != null && i == _mala ? const Icon(LucideIcons.zap, color: Color(0xFFFF5A64)) : null),
                ),
              ),
            ),
          ),
        ),
    ],
  );

  Widget _laPuerta() {
    final ops = _l(_puertas['${_piso + 1}']);
    if (ops.isEmpty) return const SizedBox.shrink();
    final a = ops[_partida % ops.length], buena = _i(a['answer']);
    if (_puerta == 0) {
      if (_fin != null) return const SizedBox.shrink();
      return OutlinedButton.icon(
        onPressed: () => setState(() {
          _puerta = a['mem'] == null ? 2 : 1;
          _texto = a['mem'] == null ? '${a['nombre']}. Ya no puedes plantarte.' : '${a['nombre']}. Memoriza las figuras: luego no las verás.';
        }),
        icon: const Icon(LucideIcons.doorOpen, size: 18),
        label: const Text('Abrir la puerta'),
      );
    }
    if (_puerta == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Formato('${a['mem']}'),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: () => setState(() => _puerta = 2), child: const Text('Ya lo he memorizado')),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Formato('${a['q']}'),
        const SizedBox(height: 10),
        for (final (i, o) in _textos(a['opts']).indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              style: _fin == null
                  ? null
                  : OutlinedButton.styleFrom(
                      disabledForegroundColor: i == buena ? C.green : (i == _elegida ? const Color(0xFFFF8A92) : C.muted),
                      side: BorderSide(color: i == buena ? C.green : (i == _elegida ? const Color(0xFFFF8A92) : C.line)),
                    ),
              onPressed: _fin != null ? null : () => _responde(i, buena),
              child: Text(limpio(o)),
            ),
          ),
      ],
    );
  }
}

/// Texto de un acertijo: los ```bloques``` con letra de ancho fijo.
class _Formato extends StatelessWidget {
  const _Formato(this.s);
  final String s;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (i, p) in s.split('```').indexed)
        if (p.trim().isNotEmpty)
          i.isOdd
              ? Container(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(9)),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Text(p.replaceAll(RegExp(r'^\n|\n$'), ''), style: const TextStyle(fontFamily: 'monospace', height: 1.4)),
                  ),
                )
              : Text(limpio(p), style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4)),
    ],
  );
}

/* ------------------------------------------------------------------ partes nuevas de la cartera */

/// Lo que te está pasando: celda, deuda, escudo, café… (las etiquetas de babel.cinammon.net/yo).
List<(String, bool)> _estados(Map<String, dynamic> p, Map<String, dynamic> g) => [
  if (p['carcel'] != null) ('En la celda hasta las ${_hora(_i(p['carcel']))}', false),
  if (_i(p['cliente']) > 0) ('Cliente de Cinammon: +${p['cliente']} % al trabajar y en el cofre', true),
  if (p['congelada'] == true) ('Cartera congelada', false),
  if (p['deuda'] != null) ('Debes ${fmtN(_i(_m(p['deuda'])['debe']))} al banco', false),
  if (_i(p['busca']) > 0) ('Se busca, nivel ${p['busca']}', false),
  if (g['evento'] != null) ('${_m(g['evento'])['nombre']}: ${limpio('${_m(g['evento'])['desc']}')}', true),
  if (_i(p['escudo']) > 0) ('Escudo hasta las ${_hora(_i(p['escudo']))}', true),
  if (_i(p['pocion']) > 0) ('Doble de experiencia hasta las ${_hora(_i(p['pocion']))}', true),
  if (_i(p['cafe']) > 0) ('Café: ${p['cafe']} ${_i(p['cafe']) == 1 ? 'trabajo' : 'trabajos'} con un 25 % más', true),
  if (p['trebol'] != null && p['trebol'] != false && p['trebol'] != 0) ('Trébol: el próximo cofre es raro', true),
  if (p['candado'] != null && p['candado'] != false && p['candado'] != 0) ('Candado puesto', true),
];

Widget _etiquetas(List<(String, bool)> l) => Wrap(
  spacing: 6,
  runSpacing: 6,
  children: [
    for (final (t, bien) in l)
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: (bien ? C.green : const Color(0xFFEF4444)).withValues(alpha: .13), borderRadius: BorderRadius.circular(9)),
        child: Text(
          t,
          style: TextStyle(color: bien ? const Color(0xFF8FE0A0) : const Color(0xFFFF9A9F), fontWeight: FontWeight.w600, fontSize: 12.5),
        ),
      ),
  ],
);

String _foto(dynamic tipo) => 'm-${'$tipo'.replaceAll(RegExp(r'\d+$'), '')}';

Widget _progreso(Map<String, dynamic> p, Map<String, dynamic> g) {
  final st = _m(p['stats']), s = _m(p['semana']), ma = _m(p['mascota']), ba = _m(p['banda']), pa = _m(p['pacto_info']);
  return Box(
    child: Column(
      children: [
        _Fila(
          icon: const EcoIcon('o-babel', size: 40),
          title: _i(p['piso']) > 0 ? 'Piso ${p['piso']} de la torre de rangos' : 'Fuera de la torre de rangos',
          sub: '${p['puesto'] != null ? 'Puesto ${p['puesto']}. ' : ''}Has aportado ${fmtN(_i(st['aportado']))}.',
        ),
        _Fila(icon: const EcoIcon('o-monedas', size: 40), title: '${fmtN(_i(s['ganado']))} esta semana', sub: '${fmtN(_i(s['juego']))} en juegos. Cuenta para el ranking.'),
        _Fila(icon: const EcoIcon('o-trofeo', size: 40), title: '${fmtN(_i(p['logros']))} de ${fmtN(_i(p['logros_total']))} logros', sub: 'Se cobran solos al abrir la cartera.'),
        if (ma.isNotEmpty) _Fila(icon: EcoIcon(_foto(ma['tipo']), size: 40), title: '${ma['nombre']}', sub: '${ma['especie']} de nivel ${ma['nivel']}'),
        if (ba.isNotEmpty) _Fila(icon: const EcoIcon('o-bandera', size: 40), title: '${ba['nombre']}', sub: 'Tu banda, de nivel ${ba['nivel']}'),
        if (pa.isNotEmpty) _Fila(icon: const EcoIcon('i-amuleto', size: 40), title: '${pa['nombre']}', sub: '${pa['pro']}, pero ${pa['contra']}'),
        if (_i(g['cambio']) > 0) _Fila(icon: const EcoIcon('o-cambio', size: 40), title: '1 cineta por ${fmtN(_i(g['cambio']))}', sub: 'Se cambian en Discord con /cambiar.'),
      ],
    ),
  );
}

Widget _pase(Map<String, dynamic> p) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    SectionTitle('Pase de ${p['temporada']}'),
    Box(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Escena('e-pase.png'),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nivel ${p['nivel']} de ${p['max']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                const SizedBox(height: 8),
                _Barra(_i(p['xp_nivel']) / (_i(p['por_nivel']) == 0 ? 1 : _i(p['por_nivel'])), color: C.amber),
                const SizedBox(height: 6),
                Text('${fmtN(_i(p['xp_nivel']))} de ${fmtN(_i(p['por_nivel']))} xp para el siguiente', style: const TextStyle(color: C.muted, fontSize: 13)),
                const SizedBox(height: 6),
                for (final x in _l(p['proximos']))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Nivel ${x['nivel']}: ${fmtN(_i(x['n']))} cinabrios${x['objeto'] != null ? ' y ${x['objeto']}' : ''}${x['titulo'] != null ? ' y el título ${x['titulo']}' : ''}',
                      style: const TextStyle(fontSize: 13.5),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  ],
);

List<Widget> _mascotas(Map<String, dynamic> d) {
  final m = d['mascota'] == null ? null : _m(d['mascota']);
  Widget barra(String n, num v, num max, Color c, [String? t]) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(n, style: const TextStyle(fontSize: 12.5, color: C.muted)),
            ),
            Text(t ?? '$v %', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 4),
        _Barra(v / (max == 0 ? 1 : max), color: c, height: 6),
      ],
    ),
  );
  final out = <Widget>[];
  if (m == null) {
    out.add(
      Box(
        child: _Fila(
          icon: const EcoIcon('m-gato', size: 64),
          title: 'Todavía no tienes mascota',
          sub: 'Elige un huevo en Discord con /mascota: hay ${fmtN(_i(d['especies']))} especies y cada una te da una ventaja.',
        ),
      ),
    );
  } else if (m['huevo'] != null) {
    final h = _m(m['huevo']);
    out.add(
      Box(
        child: Column(
          children: [
            _Fila(
              icon: Opacity(opacity: .4, child: EcoIcon(_foto(m['clave']), size: 72)),
              title: 'Un huevo de ${m['especie']}',
              sub: h['listo'] == true ? '¡Ya puede nacer! Ábrelo en Discord con /mascota.' : 'Nace en ${falta(_i(h['nace']))}. Dale calor en Discord para que vaya más rápido.',
            ),
            barra('Hecho', _i(h['hecho']), 100, C.purple),
          ],
        ),
      ),
    );
  } else {
    final st = _m(m['stats']), v = _m(m['viaje']);
    final avisos = [
      if (m['hambre'] == true) 'Tiene hambre: dale de comer en Discord.',
      if (m['enferma'] != null && m['enferma'] != false) 'Está enferma: cúrala en Discord con /mascota.',
      if (v.isNotEmpty) v['listo'] == true ? 'Ha vuelto de ${v['nombre']}: recógela en Discord.' : 'De viaje por ${v['nombre']} (${v['region']}). Vuelve en ${falta(_i(v['vuelve']))}.',
    ];
    out.add(
      Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: EcoIcon(_foto(m['tipo']), size: 160)),
            const SizedBox(height: 10),
            Text('${m['nombre']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 21)),
            Text(
              [
                '${m['especie']}',
                if ('${m['pelaje'] ?? ''}'.isNotEmpty) '${m['pelaje']}',
                '${m['etapa']}',
                'nivel ${m['nivel']}',
                if (_i(m['estrellas']) > 0) '${m['estrellas']} de ${m['max_estrellas']} estrellas',
              ].join(' · '),
              style: const TextStyle(color: C.muted),
            ),
            Text('Elemento ${m['elemento_nombre']} (gana a ${m['gana_a']})', style: const TextStyle(color: C.muted)),
            if (avisos.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: C.amber.withValues(alpha: .14), borderRadius: BorderRadius.circular(10)),
                child: Text(avisos.join(' '), style: const TextStyle(color: C.amber, fontSize: 13.5)),
              ),
            barra('Experiencia', _i(m['xp']), _i(m['necesita']), C.amber, '${fmtN(_i(m['xp']))} de ${fmtN(_i(m['necesita']))}'),
            barra('Comida', _i(m['saciada']), 100, C.green),
            barra('Energía', _i(m['energia']), 100, C.purple),
            barra('Higiene', _i(m['higiene']), 100, C.cyan),
            barra('Cariño', _i(m['carino']), 100, C.pink),
            const SizedBox(height: 12),
            Text('Su ventaja: ${m['ventaja']}', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            _Columnas(
              min: 120,
              children: [
                for (final (n, x) in [
                  ('Ataque', st['ataque']),
                  ('Defensa', st['defensa']),
                  ('Resistencia', st['resistencia']),
                  ('Caza', st['caza']),
                  ('Combates', '${_i(m['ganados'])} ganados, ${_i(m['perdidos'])} perdidos'),
                  ('Viajes', fmtN(_i(m['viajes']))),
                ])
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(10)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n, style: const TextStyle(color: C.muted, fontSize: 12)),
                        Text('${x ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  final ref = _l(d['refugio']);
  out.addAll([
    const SectionTitle('Refugio'),
    Text('Las que no van contigo descansan aquí. Puedes tener ${_i(d['max'])} en total; se cambian en Discord con /mascota.', style: const TextStyle(color: C.muted, fontSize: 13)),
    const SizedBox(height: 8),
    Box(
      child: ref.isEmpty
          ? const Text('El refugio está vacío.', style: TextStyle(color: C.muted))
          : Column(
              children: [
                for (final r in ref)
                  _Fila(
                    icon: EcoIcon(_foto(r['tipo']), size: 48),
                    title: '${r['nombre']}',
                    sub: [
                      '${r['especie']}',
                      'nivel ${r['nivel']}',
                      if (_i(r['estrellas']) > 0) '${r['estrellas']} estrellas',
                      'energía ${r['energia']} %',
                      if (r['viaje'] != null) 'de viaje',
                    ].join(' · '),
                  ),
              ],
            ),
    ),
    const SectionTitle('Colección'),
    Box(
      child: Column(
        children: [
          barra('Especies en el álbum', _i(d['album']), _i(d['especies']), C.green, '${fmtN(_i(d['album']))} de ${fmtN(_i(d['especies']))}'),
          barra('Zonas exploradas', _i(d['zonas']), _i(d['zonas_total']), C.purple, '${fmtN(_i(d['zonas']))} de ${fmtN(_i(d['zonas_total']))}'),
        ],
      ),
    ),
  ]);
  return out;
}

List<Widget> _tradeos(BuildContext context, List<Map<String, dynamic>> l) => [
  const Text('Cada tradeo que haces en Discord queda guardado con su recibo. Si alguien dice que fue distinto, el recibo es el que vale.', style: TextStyle(color: C.muted)),
  const SizedBox(height: 10),
  if (l.isEmpty)
    const Box(
      child: Text('Todavía no has hecho ningún tradeo. En Discord: /inventario › Tradeo, o escribe tradeo @persona.', style: TextStyle(color: C.muted)),
    ),
  for (final t in l)
    Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Box(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TradeoScreen(code: '${t['code']}'))),
        child: _Fila(
          icon: const EcoIcon('o-cambio', size: 40),
          title: 'Con ${t['con']}',
          sub: '${cuandoEs(_i(t['at']))}\nDiste: ${_ladoTradeo(_m(t['di'])).join(', ')}\nRecibiste: ${_ladoTradeo(_m(t['recibi']), neto: true).join(', ')}',
          trailing: const Icon(LucideIcons.receiptText, size: 20, color: C.muted),
        ),
      ),
    ),
];

/// Buscar la cartera de otra persona por su nombre.
class _BuscaPersona extends StatefulWidget {
  const _BuscaPersona();
  @override
  State<_BuscaPersona> createState() => _BuscaPersonaState();
}

class _BuscaPersonaState extends State<_BuscaPersona> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _ve() {
    final n = _c.text.trim();
    if (n.isNotEmpty) Navigator.push(context, MaterialPageRoute(builder: (_) => PersonaEcoScreen(nombre: n)));
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _c,
    maxLength: 60,
    textInputAction: TextInputAction.search,
    onSubmitted: (_) => _ve(),
    decoration: InputDecoration(
      hintText: 'Buscar a otra persona',
      counterText: '',
      prefixIcon: const Icon(LucideIcons.search, size: 18),
      suffixIcon: IconButton(tooltip: 'Ver su cartera', onPressed: _ve, icon: const Icon(LucideIcons.arrowRight, size: 18)),
    ),
  );
}
