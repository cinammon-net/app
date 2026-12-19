part of 'economia.dart';

/// Tienda de la economía (1.8.1, «no permite comprar rangos… y debería estar todas las opciones más visibles»):
/// roles del Discord, objetos, títulos, marcos, colores y lo que venden otras personas, y se compra todo aquí.

/* ------------------------------------------------------------------ menús donde se ve todo */

/// Cuadros con icono, todos a la vista: [cols] por fila en el móvil y una sola fila si caben.
class _Opciones extends StatelessWidget {
  const _Opciones({required this.items, required this.sel, required this.onSel, this.cols = 3});
  final List<(IconData, String)> items;
  final int sel, cols;
  final void Function(int) onSel;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, b) {
      const gap = 6.0;
      final n = b.maxWidth >= items.length * 104 ? items.length : cols;
      final w = ((b.maxWidth - gap * (n - 1)) / n).floorToDouble();
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (i, (ico, t)) in items.indexed)
            Semantics(
              button: true,
              selected: i == sel,
              child: Material(
                color: i == sel ? C.tintStrong : C.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                  side: BorderSide(color: i == sel ? C.pink : C.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onSel(i),
                  child: SizedBox(
                    width: w,
                    height: 54,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(ico, size: 18, color: i == sel ? C.pink : C.muted),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              t,
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: i == sel ? C.text : C.muted),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Lo mismo, como pestañas de la pantalla.
class _MenuPestanas extends StatelessWidget {
  const _MenuPestanas(this.items, {this.cols = 3});
  final List<(IconData, String)> items;
  final int cols;
  @override
  Widget build(BuildContext context) {
    final c = DefaultTabController.of(context);
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: C.line)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 868),
        child: ListenableBuilder(
          listenable: c,
          builder: (_, _) => _Opciones(items: items, sel: c.index, cols: cols, onSel: c.animateTo),
        ),
      ),
    );
  }
}

/* ------------------------------------------------------------------ tienda */

/// La tienda en su propia pantalla, abierta en una sección (0 roles, 1 objetos…).
class TiendaEcoScreen extends StatelessWidget {
  const TiendaEcoScreen({super.key, this.cat = 0});
  final int cat;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Tienda de la economía', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: _Tienda(cat: cat),
      ),
    ),
  );
}

class _Tienda extends StatefulWidget {
  const _Tienda({this.cat = 0});
  final int cat;
  @override
  State<_Tienda> createState() => _TiendaState();
}

class _TiendaState extends State<_Tienda> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  late int _cat = widget.cat;
  static const _cats = [
    (LucideIcons.crown, 'Roles'),
    (LucideIcons.flaskConical, 'Objetos'),
    (LucideIcons.award, 'Títulos'),
    (LucideIcons.frame, 'Marcos'),
    (LucideIcons.palette, 'Colores'),
    (LucideIcons.users, 'De otras personas'),
  ];

  static Widget _texto(String s) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(s, style: const TextStyle(color: C.muted, fontSize: 13, height: 1.4)),
  );

  Future<bool> _confirma(String que, int precio, String detalle) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('¿Comprar $que?'),
          content: Text('Cuesta ${fmtN(precio)} cinabrios. $detalle'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Ahora no')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Comprar')),
          ],
        ),
      ) ==
      true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/eco/tienda'),
      builder: (context, d, reload) {
        final fondos = _i(d['cartera']) + _i(d['camara']);
        Future<Map<String, dynamic>?> pide(String accion, dynamic item, {int? precio, int? qty}) async {
          final r = await _run(context, '/eco/tienda', {'accion': accion, 'item': '$item', 'precio': ?precio, 'qty': ?qty});
          await reload();
          return r;
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            if (d['discord'] == false) ...[_sinDiscord(context), const SizedBox(height: 12)],
            if (d['cartera'] != null)
              Box(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                color: C.tint,
                child: Row(
                  children: [
                    const Cinabrio(size: 30),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${fmtN(fondos)} para gastar', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                          Text('${fmtN(_i(d['cartera']))} en la cartera y ${fmtN(_i(d['camara']))} en la cámara', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            _Opciones(items: _cats, sel: _cat, onSel: (i) => setState(() => _cat = i)),
            const SizedBox(height: 14),
            ...switch (_cat) {
              0 => _roles(d, fondos, pide),
              1 => _objetos(d, fondos, pide),
              2 => _adornos(_l(d['titulos']), d, fondos, pide, 'Sale junto a tu nombre en la economía. Es para siempre y te lo pones al comprarlo.'),
              3 => _adornos(_l(d['marcos']), d, fondos, pide, 'Es el borde de tu tarjeta de la economía. Es para siempre y te lo pones al comprarlo.'),
              4 => _adornos(_l(d['colores']), d, fondos, pide, 'Tu nombre sale de este color en el Discord de Cinammon durante 7 días. Si vuelves a comprar el mismo, se suman.'),
              _ => _personas(d, fondos, pide),
            },
          ],
        );
      },
    );
  }

  /// Precio y botón; si no llega, dice cuánto falta en vez de dejar pulsar.
  Widget _pagar(int precio, int fondos, Widget? otro, Future<void> Function() compra, {String? bloqueo}) => Row(
    children: [
      _Precio(precio),
      const Spacer(),
      if (otro != null) ...[otro, const SizedBox(width: 8)],
      if (bloqueo != null || fondos < precio)
        Flexible(
          child: Text(
            bloqueo ?? 'Te faltan ${fmtN(precio - fondos)}',
            textAlign: TextAlign.right,
            style: const TextStyle(color: C.muted, fontSize: 13, fontWeight: FontWeight.w700),
          ),
        )
      else
        EsperaBoton(label: 'Comprar', icon: LucideIcons.shoppingBag, onPressed: compra),
    ],
  );

  List<Widget> _roles(Map<String, dynamic> d, int fondos, Future<Map<String, dynamic>?> Function(String, dynamic, {int? precio, int? qty}) pide) {
    final l = _l(d['roles']);
    return [
      _texto('Roles del Discord de Cinammon que se pagan con cinabrios. Te lo ponemos al momento y tienes que estar en el servidor.'),
      if (l.isEmpty)
        const Box(
          child: Text('Ahora no hay roles a la venta.', style: TextStyle(color: C.muted)),
        ),
      _Columnas(
        min: 250,
        gap: 10,
        children: [
          for (final x in l)
            Box(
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
                            Text(x['dias'] == null ? 'Para siempre' : '${x['dias']} días', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                          ],
                        ),
                        if ('${x['desc'] ?? ''}'.isNotEmpty) ...[const SizedBox(height: 4), Text('${x['desc']}', style: const TextStyle(color: C.muted, fontSize: 13.5))],
                        const SizedBox(height: 12),
                        _pagar(
                          _i(x['precio']),
                          fondos,
                          null,
                          () async {
                            final dias = x['dias'];
                            if (!await _confirma('el rol ${x['nombre']}', _i(x['precio']), dias == null ? 'Es para siempre.' : 'Dura $dias días.')) return;
                            final r = await pide('rol', x['id'], precio: _i(x['precio']));
                            if (r == null || !mounted) return;
                            final puesto = _m(r['venta'])['estado'] == 'activo';
                            toast(
                              context,
                              puesto
                                  ? 'Ya llevas el rol ${x['nombre']} en Discord.'
                                  : (x['tipo'] == 'rol' ? 'Comprado. El rol te llega a Discord en unos minutos.' : 'Comprado. Te lo entrega el equipo.'),
                            );
                          },
                          bloqueo: x['entregando'] == true
                              ? 'Te llega en unos minutos'
                              : (x['tengo'] == true && (x['dias'] == null || x['caduca'] == null) ? 'Ya lo tienes' : (x['stock'] == 0 ? 'Agotado' : null)),
                        ),
                        if (x['caduca'] != null) ...[
                          const SizedBox(height: 6),
                          Text('Lo tienes hasta ${cuandoEs(_i(x['caduca']))}. Si lo compras otra vez, se suma.', style: const TextStyle(color: C.green, fontSize: 12.5)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ];
  }

  List<Widget> _objetos(Map<String, dynamic> d, int fondos, Future<Map<String, dynamic>?> Function(String, dynamic, {int? precio, int? qty}) pide) {
    final mios = _m(d['mios'] is Map ? d['mios'] : null);
    return [
      _texto('Los precios suben un poco con cada compra y bajan solos con el tiempo.'),
      for (final it in _l(d['items']))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Box(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              children: [
                _Fila(icon: EcoIcon('i-${it['k']}', size: 42), title: '${it['nombre']}${mios[it['k']] != null ? '  · tienes ${mios[it['k']]}' : ''}', sub: limpio('${it['desc']}')),
                const SizedBox(height: 6),
                _pagar(
                  _i(it['precio']),
                  fondos,
                  mios[it['k']] == null
                      ? null
                      : EsperaBoton(
                          label: 'Usar',
                          icon: LucideIcons.sparkles,
                          filled: false,
                          onPressed: () async {
                            final r = await pide('usar', it['k']);
                            if (r != null && mounted) toast(context, limpio('${r['mensaje'] ?? 'Usado.'}'));
                          },
                        ),
                  () async {
                    final r = await pide('comprar', it['k'], qty: 1);
                    if (r != null && mounted) toast(context, 'Comprado: ${r['nombre']} por ${fmtN(_i(r['pagado']))}.');
                  },
                ),
              ],
            ),
          ),
        ),
    ];
  }

  List<Widget> _adornos(List<Map<String, dynamic>> l, Map<String, dynamic> d, int fondos, Future<Map<String, dynamic>?> Function(String, dynamic, {int? precio, int? qty}) pide, String texto) => [
    _texto(texto),
    for (final x in l)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Box(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          color: x['puesto'] == true ? C.tint : null,
          child: Row(
            children: [
              SizedBox(width: 48, child: _EcoBloques._muestra({'muestra': _cat == 2 ? 'titulos' : (_cat == 3 ? 'marcos' : 'colores'), 'color': x['color']}, 42)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${x['nombre']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    if (x['puesto'] == true)
                      Text(
                        x['tipo'] == 'color' && d['color_hasta'] != null ? 'Puesto hasta ${cuandoEs(_i(d['color_hasta']))}' : 'Lo llevas puesto',
                        style: const TextStyle(color: C.green, fontSize: 12.5),
                      )
                    else if (x['tengo'] == true)
                      const Text('Es tuyo', style: TextStyle(color: C.muted, fontSize: 12.5))
                    else
                      _Precio(_i(x['precio'])),
                    if (x['puesto'] == true && x['tipo'] == 'color') _Precio(_i(x['precio'])),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _boton(x, d, fondos, pide),
            ],
          ),
        ),
      ),
    if (_cat == 2 || _cat == 3)
      OutlinedButton.icon(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const EcoSeccionScreen(k: 'titulos', nombre: 'Títulos y marcos'),
          ),
        ),
        icon: const Icon(LucideIcons.map, size: 18),
        label: const Text('Ver los de las 25 regiones'),
      ),
  ];

  Widget _boton(Map<String, dynamic> x, Map<String, dynamic> d, int fondos, Future<Map<String, dynamic>?> Function(String, dynamic, {int? precio, int? qty}) pide) {
    final color = x['tipo'] == 'color';
    Widget nota(String s) => Text(
      s,
      style: const TextStyle(color: C.muted, fontSize: 12.5, fontWeight: FontWeight.w700),
    );
    if (!color && x['tengo'] == true) {
      final quitar = x['puesto'] == true;
      return EsperaBoton(
        label: quitar ? 'Quitar' : 'Ponérmelo',
        icon: quitar ? LucideIcons.x : LucideIcons.check,
        filled: false,
        onPressed: () async {
          final r = await pide('equipar', quitar ? 'sin_${x['tipo']}' : x['k']);
          if (r != null && mounted) toast(context, quitar ? 'Quitado.' : 'Puesto: ${x['nombre']}.');
        },
      );
    }
    if (_i(d['nivel']) < _i(x['nivel'])) return nota('Desde el nivel ${x['nivel']}');
    if (fondos < _i(x['precio'])) return nota('Te faltan ${fmtN(_i(x['precio']) - fondos)}');
    return EsperaBoton(
      label: 'Comprar',
      icon: LucideIcons.shoppingBag,
      onPressed: () async {
        if (!await _confirma('${x['nombre']}', _i(x['precio']), color ? 'Dura 7 días.' : 'Es para siempre.')) return;
        final r = await pide('objeto', x['k']);
        if (r != null && mounted) toast(context, color ? 'Comprado. Tu nombre cambia de color en Discord en unos minutos.' : 'Comprado: ${r['nombre']}. Ya lo llevas puesto.');
      },
    );
  }

  List<Widget> _personas(Map<String, dynamic> d, int fondos, Future<Map<String, dynamic>?> Function(String, dynamic, {int? precio, int? qty}) pide) {
    final l = _l(d['anuncios']);
    return [
      _texto('Lo que venden otras personas. Para poner algo a la venta, escribe en Discord !mercado vender.'),
      if (l.isEmpty)
        const Box(
          child: Text('Ahora mismo nadie vende nada.', style: TextStyle(color: C.muted)),
        ),
      for (final a in l)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Box(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              children: [
                _Fila(
                  icon: EcoIcon('i-${a['item']}', size: 42),
                  title: '${a['nombre']}  ×${a['qty']}',
                  sub: 'De ${a['vendedor'] ?? 'alguien'}${_i(a['qty']) > 1 ? ' · ${fmtN(_i(a['precio']))} cada uno' : ''}',
                ),
                const SizedBox(height: 6),
                _pagar(_i(a['precio']) * _i(a['qty']), fondos, null, () async {
                  if (!await _confirma('${a['qty']} × ${a['nombre']}', _i(a['precio']) * _i(a['qty']), 'Lo vende ${a['vendedor'] ?? 'alguien'}.')) return;
                  final r = await pide('anuncio', a['id']);
                  if (r != null && mounted) toast(context, 'Comprado: ${r['qty']} × ${r['item']}.');
                }),
              ],
            ),
          ),
        ),
    ];
  }
}

/* ------------------------------------------------------------------ fin de la tienda */
