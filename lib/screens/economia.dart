import 'dart:async';
import 'dart:math' show Random;

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';

part 'economia_guia.dart';

/// Economía de Cinammon y Torre de Babel con pantallas propias (1.1.0): lo de babel.cinammon.net/yo,
/// la diaria, la torre con sus acertijos, recolectar, la tienda de objetos y el ranking.
/// Usa el mismo motor que el bot de Discord, así que todo cuenta igual en los dos sitios.
/// Pestañas: 0 Cartera, 1 Explorar (economia.cinammon.net), 2 Torre, 3 Recolectar, 4 Tienda, 5 Ranking.
class EconomiaScreen extends StatelessWidget {
  const EconomiaScreen({super.key, this.tab = 0});
  final int tab;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 6,
    initialIndex: tab,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Economía', style: TextStyle(fontWeight: FontWeight.w800)),
        bottom: TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: C.pink,
          labelColor: C.text,
          unselectedLabelColor: C.muted,
          tabs: const [
            Tab(icon: Icon(LucideIcons.wallet, size: 18), text: 'Cartera'),
            Tab(icon: Icon(LucideIcons.compass, size: 18), text: 'Explorar'),
            Tab(icon: Icon(LucideIcons.castle, size: 18), text: 'Torre de Babel'),
            Tab(icon: Icon(LucideIcons.pickaxe, size: 18), text: 'Recolectar'),
            Tab(icon: Icon(LucideIcons.store, size: 18), text: 'Tienda'),
            Tab(icon: Icon(LucideIcons.trophy, size: 18), text: 'Ranking'),
          ],
        ),
      ),
      body: TabBarView(
        children: [
          for (final w in const [_Cartera(), _Explorar(), _Torre(), _Recolectar(), _Tienda(), _Ranking()])
            Center(
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 900), child: w),
            ),
        ],
      ),
    ),
  );
}

/* ------------------------------------------------------------------ piezas */

const _ico = 'https://panel.cinammon.net/economia/';

int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
double _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};

/// 12345 → 12.345
String fmtN(num n) {
  final s = n.round().abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}$b';
}

int _now() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

/// Cuánto falta hasta un momento (segundos de época).
String falta(int ts) {
  final d = ts - _now();
  if (d <= 0) return 'ya';
  if (d < 60) return '$d s';
  if (d < 3600) return '${(d / 60).ceil()} min';
  final h = d ~/ 3600, m = (d % 3600) ~/ 60;
  return m > 0 ? '$h h $m min' : '$h h';
}

/// Los textos del motor vienen con formato de Discord.
String limpio(String s) => s.replaceAll('**', '').replaceAll('```', '').replaceAll('`', '').replaceAll('__', '').trim();

/// Dibujo de la economía (los mismos de las webs).
class EcoIcon extends StatelessWidget {
  const EcoIcon(this.name, {super.key, this.size = 34});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) => Image.network(
    '$_ico$name.png',
    width: size,
    height: size,
    filterQuality: FilterQuality.none,
    errorBuilder: (_, __, ___) => SizedBox(
      width: size,
      height: size,
      child: Icon(LucideIcons.package, size: size * .6, color: C.muted),
    ),
  );
}

/// Lanza una acción y enseña el error del motor si no se puede.
Future<Map<String, dynamic>?> _run(BuildContext context, String path, Map<String, dynamic> body) async {
  try {
    final j = await Api.i.post(path, body);
    return _m(j['res']);
  } on ApiError catch (e) {
    if (context.mounted) toast(context, e.message);
  } catch (_) {
    if (context.mounted) toast(context, 'Sin conexión. Prueba otra vez.');
  }
  return null;
}

/// Lo ganado con el aviso de si se ha perdido algo por el tope del día.
String _ganado(Map<String, dynamic> r, String que) {
  final g = _i(r['ganado']);
  final p = _i(r['perdido']);
  var s = '$que: +${fmtN(g)} cinabrios';
  if (p > 0) s += ' (${fmtN(p)} no caben hoy)';
  if (r['sube_nivel'] != null && r['sube_nivel'] != false) s += '. ¡Subes de nivel!';
  return s;
}

/// Botón con cuenta atrás: se activa solo cuando acaba la espera.
class EsperaBoton extends StatefulWidget {
  const EsperaBoton({super.key, required this.label, required this.icon, this.hasta, required this.onPressed, this.filled = true});
  final String label;
  final IconData icon;
  final int? hasta;
  final Future<void> Function() onPressed;
  final bool filled;
  @override
  State<EsperaBoton> createState() => _EsperaBotonState();
}

class _EsperaBotonState extends State<EsperaBoton> {
  Timer? _t;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && (widget.hasta ?? 0) >= _now() - 1) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.hasta ?? 0;
    final espera = h > _now();
    final label = espera ? '${widget.label} · ${falta(h)}' : widget.label;
    final on = espera || _busy
        ? null
        : () async {
            setState(() => _busy = true);
            await widget.onPressed();
            if (mounted) setState(() => _busy = false);
          };
    final icon = _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(espera ? LucideIcons.clock : widget.icon, size: 18);
    return widget.filled ? FilledButton.icon(onPressed: on, icon: icon, label: Text(label)) : OutlinedButton.icon(onPressed: on, icon: icon, label: Text(label));
  }
}

class _Barra extends StatelessWidget {
  const _Barra(this.value, {this.color, this.height = 8});
  final double value;
  final Color? color;
  final double height;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height),
    child: LinearProgressIndicator(value: value.isFinite ? value.clamp(0, 1) : 0, minHeight: height, color: color ?? C.pink, backgroundColor: C.line),
  );
}

class _Fila extends StatelessWidget {
  const _Fila({required this.icon, required this.title, this.sub, this.trailing});
  final Widget icon;
  final String title;
  final String? sub;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        icon,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (sub != null && sub!.isNotEmpty) Text(sub!, style: const TextStyle(color: C.muted, fontSize: 13)),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    ),
  );
}

class _Dato extends StatelessWidget {
  const _Dato(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: C.muted, fontSize: 12)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: color),
          ),
        ),
      ],
    ),
  );
}

Widget _sinDiscord(BuildContext context) => Box(
  color: C.tint,
  child: Row(
    children: [
      Icon(LucideIcons.messageCircle, color: C.pink),
      const SizedBox(width: 12),
      const Expanded(
        child: Text('Vincula tu Discord en Cuenta para jugar a la economía desde la app. Es la misma cartera que en el bot.', style: TextStyle(color: C.muted)),
      ),
    ],
  ),
);

Future<int?> _pideNumero(BuildContext context, {required String titulo, required String ayuda, String boton = 'Aceptar', String? todo}) async {
  final c = TextEditingController();
  return showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(ayuda, style: const TextStyle(color: C.muted)),
          const SizedBox(height: 12),
          TextField(
            controller: c,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'Cantidad'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        if (todo != null) TextButton(onPressed: () => Navigator.pop(ctx, 0), child: Text(todo)),
        FilledButton(onPressed: () => Navigator.pop(ctx, int.tryParse(c.text.replaceAll('.', '').trim())), child: Text(boton)),
      ],
    ),
  );
}

/* ------------------------------------------------------------------ cartera */

class _Cartera extends StatefulWidget {
  const _Cartera();
  @override
  State<_Cartera> createState() => _CarteraState();
}

class _CarteraState extends State<_Cartera> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  /// Los mismos apartados que babel.cinammon.net/yo (1.8.0).
  static const _apartados = ['Resumen', 'Misiones', 'Mis cosas', 'Negocios', 'Mascotas', 'Tradeos', 'Movimientos'];
  int _ap = 0;
  int _filtro = 0; // movimientos: todo, ganado, gastado

  static Widget _nada(String s) => Box(
    child: Text(s, style: const TextStyle(color: C.muted)),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/eco'),
      builder: (context, d, reload) {
        final p = d['perfil'] == null ? null : _m(d['perfil']);
        final diaria = _m(d['diaria']);
        Future<void> hacer(String accion, String que, {int? n, String? valor}) async {
          final r = await _run(context, '/eco/accion', {'accion': accion, if (n != null) 'n': n, if (valor != null) 'valor': valor});
          if (r == null) return;
          if (context.mounted) {
            toast(context, switch (accion) {
              'depositar' => 'Guardados ${fmtN(_i(r['movido']))} en la cámara${_i(r['comision']) > 0 ? ' (comisión ${fmtN(_i(r['comision']))})' : ''}.',
              'retirar' => 'Sacados ${fmtN(_i(r['movido']))} de la cámara${_i(r['comision']) > 0 ? ' (comisión ${fmtN(_i(r['comision']))})' : ''}.',
              'oficio' => 'Ahora trabajas de ${r['oficio'] ?? r['nombre'] ?? valor}.',
              'misiones' => _cobrado(r) ?? 'No había nada que cobrar.',
              _ => _ganado(r, que),
            });
          }
          await reload();
        }

        final vacia = p == null;
        final g = _m(d['global']);
        final cobrado = d['misiones'] == null ? null : _cobrado(_m(d['misiones']));
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            if (d['discord'] != true) ...[_sinDiscord(context), const SizedBox(height: 12)],
            if (vacia) ...[
              const Box(
                child: Text('Aún no tienes cartera. Cobra la recompensa diaria o escribe en el Discord de Cinammon para empezar.', style: TextStyle(color: C.muted)),
              ),
              _diaria(context, diaria, () => hacer('diaria', 'Recompensa diaria')),
            ] else ...[
              _cabecera(p, d),
              if (cobrado != null) ...[const SizedBox(height: 10), Box(color: const Color(0xFF1C3324), child: Text(cobrado, style: const TextStyle(color: Color(0xFFD4F5DF))))],
              const SizedBox(height: 12),
              _Chips(nombres: _apartados, sel: _ap, onSel: (i) => setState(() => _ap = i)),
              const SizedBox(height: 4),
              ...switch (_ap) {
                1 => _verMisiones(d, hacer),
                2 => _cosas(p),
                3 => _negocios(context, d),
                4 => [const SizedBox(height: 10), ..._mascotas(_m(d['mascotas']))],
                5 => [const SizedBox(height: 10), ..._tradeos(context, _l(d['tradeos']))],
                6 => _movimientos(_l(d['movimientos'])),
                _ => _resumen(context, p, d, g, diaria, hacer),
              },
            ],
            const SizedBox(height: 22),
            const _BuscaPersona(),
          ],
        );
      },
    );
  }

  List<Widget> _resumen(BuildContext context, Map<String, dynamic> p, Map<String, dynamic> d, Map<String, dynamic> g, Map<String, dynamic> diaria, Future<void> Function(String, String, {int? n, String? valor}) hacer) => [
              if (p['carcel'] != null) ...[
                const SizedBox(height: 10),
                Box(
                  color: const Color(0x33EF4444),
                  child: _Fila(
                    icon: const Icon(LucideIcons.lock, color: Color(0xFFEF4444)),
                    title: 'Estás en la cárcel',
                    sub: '${p['carcel_motivo'] ?? ''}. Sales en ${falta(_i(p['carcel']))}.',
                  ),
                ),
              ],
              const SectionTitle('Ganar cinabrios'),
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Fila(
                      icon: const EcoIcon('o-maletin'),
                      title: p['oficio_nombre'] != null ? 'Trabajas de ${p['oficio_nombre']}' : 'Aún no tienes oficio',
                      sub: p['oficio'] != null ? 'Experiencia en el oficio: ${p['oficio_xp']}' : 'Elige uno para poder trabajar.',
                      trailing: TextButton(
                        onPressed: () => _oficios(context, d, (k) => hacer('oficio', 'Oficio', valor: k)),
                        child: Text(p['oficio'] == null ? 'Elegir' : 'Cambiar'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        EsperaBoton(
                          label: 'Trabajar',
                          icon: LucideIcons.briefcase,
                          hasta: _m(p['cooldowns'])['trabajo'] == null ? null : _i(_m(p['cooldowns'])['trabajo']),
                          onPressed: () => hacer('trabajar', 'Trabajo'),
                        ),
                        EsperaBoton(
                          label: 'Abrir cofre',
                          icon: LucideIcons.gift,
                          hasta: _m(p['cooldowns'])['cofre'] == null ? null : _i(_m(p['cooldowns'])['cofre']),
                          onPressed: () => hacer('cofre', 'Cofre'),
                          filled: false,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SectionTitle('Cámara del banco'),
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Fila(icon: const EcoIcon('o-camara'), title: '${fmtN(_i(p['camara']))} guardados', sub: 'Caben ${fmtN(_i(p['capacidad']))}. Lo de la cámara no se puede robar.'),
                    const SizedBox(height: 6),
                    _Barra(_i(p['camara']) / (_i(p['capacidad']) == 0 ? 1 : _i(p['capacidad'])), color: C.cyan),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () async {
                            final n = await _pideNumero(context, titulo: 'Guardar en la cámara', ayuda: 'Tienes ${fmtN(_i(p['cartera']))} en la cartera.', boton: 'Guardar', todo: 'Guardar todo');
                            if (n != null) await hacer('depositar', '', n: n);
                          },
                          icon: const Icon(LucideIcons.arrowDownToLine, size: 18),
                          label: const Text('Guardar'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final n = await _pideNumero(context, titulo: 'Sacar de la cámara', ayuda: 'Tienes ${fmtN(_i(p['camara']))} guardados.', boton: 'Sacar', todo: 'Sacar todo');
                            if (n != null) await hacer('retirar', '', n: n);
                          },
                          icon: const Icon(LucideIcons.arrowUpFromLine, size: 18),
                          label: const Text('Sacar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _diaria(context, diaria, () => hacer('diaria', 'Recompensa diaria')),
              const SectionTitle('Últimos 14 días'),
              Box(child: _Grafico(_l(d['grafico']))),
              if (_m(d['fuentes']).isNotEmpty) ...[
                const SectionTitle('De dónde sale lo que ganas'),
                Box(child: Column(children: [for (final e in _m(d['fuentes']).entries) _fuente(e.key, _i(e.value), _m(d['fuentes']).values.map(_i).fold<int>(1, (a, b) => a > b ? a : b))])),
              ],
              const SectionTitle('Tu progreso'),
              _progreso(p, g),
  ];

  /// Lo que se acaba de cobrar: los logros se cobran solos al abrir; las misiones, con su botón.
  static String? _cobrado(Map<String, dynamic> m) {
    final c = [for (final x in _l(m['cobrado'])) ('${x['texto']}', _i(x['n'])), for (final x in _l(m['logros_nuevos'])) ('${x['nombre']}', _i(x['premio']))];
    if (c.isEmpty) return null;
    return 'Acabas de cobrar ${fmtN(c.fold<int>(0, (a, x) => a + x.$2))} cinabrios por ${c.take(3).map((x) => limpio(x.$1)).join(', ')}${c.length > 3 ? ' y más' : ''}.';
  }

  List<Widget> _verMisiones(Map<String, dynamic> d, Future<void> Function(String, String, {int? n, String? valor}) hacer) {
    if (d['misiones'] == null) return [const SizedBox(height: 10), _nada('Vincula tu Discord para tener misiones.')];
    final m = _m(d['misiones']), ms = _m(m['misiones']);
    final listas = [..._l(ms['dia']), ..._l(ms['semana'])].fold<int>(0, (a, x) => a + (x['cobrada'] != true && _i(x['prog']) >= _i(x['meta']) ? _i(x['premio']) : 0));
    return [
      if (listas > 0) ...[const SizedBox(height: 10), EsperaBoton(label: 'Cobrar ${fmtN(listas)} cinabrios', icon: LucideIcons.gift, onPressed: () => hacer('misiones', 'Misiones'))],
      _misiones(m),
      if (m['pase'] != null) _pase(_m(m['pase'])),
    ];
  }

  List<Widget> _cosas(Map<String, dynamic> p) {
    final items = _l(p['items']), mats = _l(p['materiales']);
    final vale = mats.fold<int>(0, (a, x) => a + _i(x['qty']) * _i(x['precio']));
    return [
      const SectionTitle('Inventario'),
      if (items.isEmpty)
        _nada('No tienes ningún objeto. Los compras en la pestaña Tienda.')
      else
        Box(
          child: Column(
            children: [for (final x in items) _Fila(icon: EcoIcon('i-${x['k']}'), title: '${x['nombre']}${_i(x['qty']) > 1 ? '  ×${x['qty']}' : ''}', sub: limpio('${x['desc']}'))],
          ),
        ),
      SectionTitle(
        'Mochila',
        trailing: Text('${mats.length} materiales', style: const TextStyle(color: C.muted, fontSize: 13)),
      ),
      if (mats.isEmpty)
        _nada('Tu mochila está vacía. Pesca, mina o tala en la pestaña Recolectar.')
      else ...[
        Text('Se vende o sirve para fabricar. Ahora vale ${fmtN(vale)} cinabrios.', style: const TextStyle(color: C.muted, fontSize: 13)),
        const SizedBox(height: 8),
        Box(
          child: Column(
            children: [
              for (final x in mats)
                _Fila(
                  icon: EcoIcon('mat-${x['k']}', size: 30),
                  title: '${x['nombre']}  ×${fmtN(_i(x['qty']))}',
                  sub: '${fmtN(_i(x['precio']))} cada uno${_i(x['qty']) > 1 ? ', ${fmtN(_i(x['qty']) * _i(x['precio']))} en total' : ''}',
                ),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _negocios(BuildContext context, Map<String, dynamic> d) {
    final props = _l(d['propiedades']), acc = _l(d['acciones']);
    Widget ver(String t, String k) => Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EcoSeccionScreen(k: k, nombre: t))),
        icon: const Icon(LucideIcons.arrowRight, size: 16),
        label: Text(t),
      ),
    );
    return [
      const SectionTitle('Propiedades'),
      if (props.isEmpty)
        _nada('Aún no tienes propiedades. Dan dinero cada hora aunque no estés. Se compran en Discord con /propiedad.')
      else
        _Columnas(
          min: 250,
          gap: 10,
          children: [
            for (final n in props)
              Box(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Escena('e-neg-${n['k']}.png'),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${n['nombre']} · nivel ${n['nivel']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(
                            n['cerrada'] != null ? 'Cerrada hasta las ${_hora(_i(n['cerrada']))}' : 'Renta base ${fmtN(_i(n['renta']))} · ${fmtN(_i(n['invertido']))} invertidos',
                            style: const TextStyle(color: C.muted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ver('Oficios y negocios', 'oficios'),
      const SectionTitle('Acciones'),
      if (acc.isEmpty)
        _nada('No tienes acciones de ninguna empresa. Se compran en Discord con /bolsa.')
      else
        Box(
          child: Column(
            children: [
              for (final a in acc)
                _Fila(
                  icon: const EcoIcon('o-grafica', size: 30),
                  title: '${a['nombre']}  ×${a['qty']}',
                  sub: 'A ${_dec(_d(a['precio']), 2)}. Valen ${fmtN(_i(a['valor']))} y te costaron ${fmtN(_i(a['coste']))}',
                  trailing: Text(
                    '${_i(a['valor']) - _i(a['coste']) >= 0 ? '+' : ''}${fmtN(_i(a['valor']) - _i(a['coste']))}',
                    style: TextStyle(fontWeight: FontWeight.w800, color: _i(a['valor']) >= _i(a['coste']) ? C.green : C.pink),
                  ),
                ),
            ],
          ),
        ),
      ver('La bolsa', 'bolsa'),
    ];
  }

  List<Widget> _movimientos(List<Map<String, dynamic>> todos) {
    final l = todos.where((m) => _filtro == 0 || (_filtro == 1 ? _i(m['n']) > 0 : _i(m['n']) < 0)).toList();
    return [
      const SizedBox(height: 8),
      _Chips(nombres: const ['Todo', 'Ganado', 'Gastado'], sel: _filtro, onSel: (i) => setState(() => _filtro = i)),
      const SizedBox(height: 10),
      if (l.isEmpty)
        _nada('No hay movimientos.')
      else
        Box(
          child: Column(
            children: [
              for (final m in l)
                _Fila(
                  icon: Icon(_i(m['n']) >= 0 ? LucideIcons.arrowDownLeft : LucideIcons.arrowUpRight, color: _i(m['n']) >= 0 ? C.green : C.pink, size: 20),
                  title: limpio('${m['detalle'] ?? _tipos[m['tipo']] ?? m['tipo']}'),
                  sub: _fecha(_i(m['at'])),
                  trailing: Text(
                    '${_i(m['n']) >= 0 ? '+' : ''}${fmtN(_i(m['n']))}',
                    style: TextStyle(fontWeight: FontWeight.w800, color: _i(m['n']) >= 0 ? C.green : C.text),
                  ),
                ),
            ],
          ),
        ),
    ];
  }

  Widget _cabecera(Map<String, dynamic> p, Map<String, dynamic> d) {
    final xp0 = _i(p['xp_nivel']), xp1 = _i(p['xp_siguiente']), xp = _i(p['xp']);
    return Box(
      color: C.tint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if ('${p['titulo'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('${p['titulo']}', style: TextStyle(color: C.pink, fontWeight: FontWeight.w800))),
          Row(
            children: [
              const Cinabrio(size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(fmtN(_i(p['cartera'])), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
                    ),
                    Text('cinabrios en la cartera · caben ${fmtN(_i(p['tope']))}', style: const TextStyle(color: C.muted, fontSize: 13)),
                  ],
                ),
              ),
              if (p['puesto'] != null)
                Column(
                  children: [
                    Text(
                      '#${p['puesto']}',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: C.amber),
                    ),
                    Text('piso ${p['piso'] ?? 0}', style: const TextStyle(color: C.muted, fontSize: 12)),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Dato('Cámara', fmtN(_i(p['camara'])), color: C.cyan),
              _Dato('Todo lo tuyo', fmtN(_i(d['total']))),
              _Dato('Racha', _i(p['racha']) == 1 ? '1 día' : '${_i(p['racha'])} días', color: C.amber),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text('Nivel ${p['nivel']}', style: const TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              Text('${fmtN(xp - xp0)} / ${fmtN(xp1 - xp0)} XP', style: const TextStyle(color: C.muted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 6),
          _Barra((xp - xp0) / ((xp1 - xp0) == 0 ? 1 : xp1 - xp0), color: C.purple),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text('Ganado hoy', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              const Spacer(),
              Text('${fmtN(_i(p['ganado_hoy']))} de ${fmtN(_i(p['tope_diario']))}', style: const TextStyle(color: C.muted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 6),
          _Barra(_i(p['ganado_hoy']) / (_i(p['tope_diario']) == 0 ? 1 : _i(p['tope_diario'])), color: C.green),
          const SizedBox(height: 4),
          const Text('El tope de hoy cuenta crimen, robos y mascotas. Trabajar, los cofres y la diaria no tienen tope.', style: TextStyle(color: C.muted, fontSize: 11.5)),
          if (_estados(p, _m(d['global'])).isNotEmpty) ...[const SizedBox(height: 12), _etiquetas(_estados(p, _m(d['global'])))],
        ],
      ),
    );
  }

  void _oficios(BuildContext context, Map<String, dynamic> d, Future<void> Function(String) elegir) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          children: [
            const Text('Elige un oficio', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Cambiar de oficio tiene una espera y puede costar cinabrios.', style: TextStyle(color: C.muted, fontSize: 13)),
            const SizedBox(height: 10),
            for (final o in _l(d['oficios']))
              Box(
                onTap: () {
                  Navigator.pop(ctx);
                  elegir('${o['k']}');
                },
                child: _Fila(
                  icon: const Icon(LucideIcons.briefcase, color: C.amber),
                  title: '${o['nombre']}',
                  sub: '${o['desc']} Sueldo base ${o['base']}.',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _diaria(BuildContext context, Map<String, dynamic> dia, Future<void> Function() cobrar) {
    if (dia['logged'] != true) return const SizedBox.shrink();
    final dias = _l(dia['dias']);
    final hoy = dia['hoy'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Recompensa diaria',
          trailing: Text(
            'racha de ${_i(dia['racha'])} ${_i(dia['racha']) == 1 ? 'día' : 'días'}',
            style: const TextStyle(color: C.amber, fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
        Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (final x in dias)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: x['ok'] == true ? C.pink.withValues(alpha: .22) : C.bg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: x['ok'] == true ? C.pink : C.line),
                        ),
                        child: Column(
                          children: [
                            Text('Día ${x['d']}', style: const TextStyle(fontSize: 10, color: C.muted)),
                            const SizedBox(height: 2),
                            Icon(x['ok'] == true ? LucideIcons.check : LucideIcons.gift, size: 18, color: x['ok'] == true ? C.pink : C.muted),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(fmtN(_i(x['n'])), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (dia['salva'] == true)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text('Ayer no cobraste, pero tu pergamino de racha la salvará.', style: TextStyle(color: C.amber, fontSize: 13)),
                ),
              EsperaBoton(label: hoy ? 'Ya cobrada hoy' : 'Cobrar la de hoy', icon: LucideIcons.gift, hasta: hoy ? _i(dia['abre']) : null, onPressed: cobrar),
            ],
          ),
        ),
      ],
    );
  }

  Widget _misiones(Map<String, dynamic> m) {
    final ms = _m(m['misiones']);
    Widget lista(String titulo, List<Map<String, dynamic>> l) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(color: C.muted, fontWeight: FontWeight.w700, fontSize: 13),
        ),
        for (final x in l)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                EcoIcon('${x['dib'] ?? 'e-misiones'}', size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        limpio('${x['texto']}'),
                        style: TextStyle(fontWeight: FontWeight.w600, decoration: x['cobrada'] == true ? TextDecoration.lineThrough : null),
                      ),
                      const SizedBox(height: 4),
                      _Barra(_i(x['prog']) / (_i(x['meta']) == 0 ? 1 : _i(x['meta'])), color: x['cobrada'] == true ? C.green : C.amber, height: 6),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${_i(x['prog']).clamp(0, _i(x['meta']))}/${x['meta']}', style: const TextStyle(fontSize: 12, color: C.muted)),
                    Text(
                      '+${fmtN(_i(x['premio']))}',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: C.amber, fontSize: 13),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Misiones'),
        Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_l(ms['dia']).isNotEmpty) lista('De hoy', _l(ms['dia'])),
              if (_l(ms['semana']).isNotEmpty) ...[const SizedBox(height: 10), lista('De la semana', _l(ms['semana']))],
              const SizedBox(height: 6),
              Text(
                'Las del día cambian en ${falta(_i(ms['reinicio_dia']))} y las de la semana, el lunes.${_m(ms['bonus']).isEmpty ? '' : (_m(ms['bonus'])['cobrado'] == true ? ' Ya has cobrado el extra por hacer las tres.' : ' Si haces las tres de hoy, +${fmtN(_i(_m(ms['bonus'])['premio']))} y una caja sorpresa.')}',
                style: const TextStyle(color: C.muted, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static const _tipos = {
    'logro': 'Logros',
    'chat': 'Hablar en el chat',
    'mascota': 'Mascotas',
    'premio': 'Premios',
    'cofre': 'Cofres',
    'trabajo': 'Trabajo',
    'pase': 'Pase de temporada',
    'diaria': 'Recompensa diaria',
    'tributo': 'Tributo',
    'acertijo': 'Acertijos de la torre',
    'voz': 'Hablar por voz',
    'juego': 'Juegos',
    'recolecta': 'Recolectar',
    'venta': 'Ventas',
    'mision': 'Misiones',
    'torre': 'Torre de Babel',
    'renta': 'Negocios',
    'bolsa': 'Bolsa',
    'banda': 'Banda',
    'subasta': 'Subastas',
    'mercado': 'Mercado',
    'sala_privada': 'Rincones',
    'material': 'Materiales',
    'jefe': 'Jefe',
    'interes': 'Intereses',
    'grupo': 'Partidas',
    'reto': 'Retos',
    'crimen': 'Crimen',
    'robo': 'Robos',
    'pago': 'Pagos',
    'ascenso': 'Ascenso',
    'dados': 'Dados',
    'carta': 'Carta baja',
    'lluvia': 'Lluvia',
    'sorteo': 'Sorteo',
    'torneo': 'Torneo',
    'atraco': 'Atracos',
  };

  Widget _fuente(String k, int n, int max) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(_tipos[k] ?? '${k[0].toUpperCase()}${k.substring(1)}', style: const TextStyle(fontSize: 13))),
            Text(fmtN(n), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 4),
        _Barra(n / max, color: C.purple, height: 6),
      ],
    ),
  );

  static String _fecha(int ts) {
    final d = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'ahora';
    if (diff.inMinutes < 60) return 'hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'hace ${diff.inHours} h';
    return '${d.day}/${d.month} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}

/// Barras de lo ganado (verde) y gastado (rosa) cada día.
class _Grafico extends StatelessWidget {
  const _Grafico(this.dias);
  final List<Map<String, dynamic>> dias;
  @override
  Widget build(BuildContext context) {
    final max = dias.fold<int>(1, (a, x) => [a, _i(x['mas']), _i(x['menos'])].reduce((p, q) => p > q ? p : q));
    final ganado = dias.fold<int>(0, (a, x) => a + _i(x['mas']));
    final gastado = dias.fold<int>(0, (a, x) => a + _i(x['menos']));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _Dato('Ganado', '+${fmtN(ganado)}', color: C.green),
            _Dato('Gastado', '-${fmtN(gastado)}', color: C.pink),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 110,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final x in dias)
                Expanded(
                  child: Tooltip(
                    message: '${x['d']}: +${fmtN(_i(x['mas']))} / -${fmtN(_i(x['menos']))}',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Container(
                              height: 2 + 100 * _i(x['mas']) / max,
                              decoration: BoxDecoration(color: C.green, borderRadius: BorderRadius.circular(3)),
                            ),
                          ),
                          const SizedBox(width: 1),
                          Expanded(
                            child: Container(
                              height: 2 + 100 * _i(x['menos']) / max,
                              decoration: BoxDecoration(color: C.pink.withValues(alpha: .8), borderRadius: BorderRadius.circular(3)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(dias.isEmpty ? '' : '${dias.first['d']}'.substring(5).split('-').reversed.join('/'), style: const TextStyle(color: C.muted, fontSize: 11)),
            const Spacer(),
            const Text('hoy', style: TextStyle(color: C.muted, fontSize: 11)),
          ],
        ),
      ],
    );
  }
}

/* ------------------------------------------------------------------ torre de babel */

class _Torre extends StatefulWidget {
  const _Torre();
  @override
  State<_Torre> createState() => _TorreState();
}

class _TorreState extends State<_Torre> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Color _hex(String? h) {
    final v = int.tryParse((h ?? '').replaceAll('#', ''), radix: 16);
    return v == null ? C.amber : Color(0xFF000000 | v);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/eco/torre'),
      builder: (context, d, reload) {
        final g = _m(d['global']);
        final t = _m(g['torre']);
        final z = _m(t['zona']);
        final zc = _hex(z['color'] as String?);
        final ev = g['evento'] == null ? null : _m(g['evento']);
        final ac = d['acertijos'] == null ? null : _m(d['acertijos']);
        final piso = _i(t['piso']);
        Future<void> accion(Map<String, dynamic> body, String Function(Map<String, dynamic>) msg) async {
          final r = await _run(context, '/eco/torre', body);
          if (r == null) return;
          final subio = r['pisos'] is List && (r['pisos'] as List).isNotEmpty;
          if (context.mounted) toast(context, msg(r) + (subio ? ' ¡La torre sube de piso!' : ''));
          await reload();
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Box(
              color: Color.alphaBlend(zc.withValues(alpha: .16), C.card),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const EcoIcon('o-babel', size: 54),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t['acabada'] == true ? 'La torre está terminada' : 'Piso $piso de ${t['total']}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                            Text(
                              '${z['nombre']} · guardián en el piso ${z['piso_guardian']}',
                              style: TextStyle(color: zc, fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _Barra(piso / (_i(t['total']) == 0 ? 100 : _i(t['total'])), color: zc, height: 10),
                  const SizedBox(height: 10),
                  Text(
                    'Cada piso da a todos un ${(_d(t['bonus']) * 100).round()} % más en lo que ganan. La construimos entre todos, en Discord y en la app.',
                    style: const TextStyle(color: C.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            if (ev != null && ev['nombre'] != null) ...[
              const SizedBox(height: 10),
              Box(
                color: C.tint,
                child: _Fila(
                  icon: Icon(LucideIcons.sparkles, color: C.pink),
                  title: 'Evento: ${ev['nombre']}',
                  sub: limpio('${ev['desc'] ?? ''}'),
                ),
              ),
            ],
            if (d['discord'] != true) ...[const SizedBox(height: 10), _sinDiscord(context)],
            if (t['guardian'] != null) ..._guardian(_m(t['guardian'])),
            if (t['averia'] != null) ..._averia(_m(t['averia'])),
            if (t['acabada'] != true) ...[
              SectionTitle('Para el piso ${piso + 1}'),
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _req('Cinabrios', _i(t['progreso']), _i(t['req']), C.amber, 'o-cinabrio'),
                    for (final m in _l(t['materiales']))
                      _req('${m['nombre']}', _i(m['hay']), _i(m['req']), C.cyan, switch ('${m['k']}') {
                        't' => 'o-hacha',
                        'm' => 'o-pico',
                        _ => 'o-cana',
                      }),
                    _req('Planos', _i(_m(t['planos'])['hay']), _i(_m(t['planos'])['req']), C.purple, 'e-misiones'),
                    const SizedBox(height: 6),
                    const Text('Los planos salen de los acertijos y los materiales, de recolectar.', style: TextStyle(color: C.muted, fontSize: 12)),
                  ],
                ),
              ),
            ],
            if (t['voto'] != null) ..._voto(_m(t['voto']), (k) => accion({'accion': 'votar', 'valor': k}, (r) => 'Has votado ${r['votado']}.')),
            if (d['discord'] == true && ac != null) ...[
              const SectionTitle('Acertijos'),
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Fila(
                      icon: const EcoIcon('e-juegos'),
                      title: 'Hoy llevas ${ac['hoy']} de ${ac['max']}',
                      sub: t['guardian'] != null ? 'Cada acierto le quita vida al guardián.' : 'Cada acierto da cinabrios y un plano para la torre.',
                    ),
                    const SizedBox(height: 8),
                    EsperaBoton(
                      label: d['abierto'] != null ? 'Seguir con el acertijo' : 'Resolver un acertijo',
                      icon: LucideIcons.puzzle,
                      hasta: d['abierto'] != null || ac['espera'] == null ? null : _i(ac['espera']),
                      onPressed: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => const AcertijoScreen()));
                        await reload();
                      },
                    ),
                  ],
                ),
              ),
              const SectionTitle('Ayudar con cinabrios'),
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Fila(icon: const EcoIcon('o-ladrillo'), title: 'Has aportado ${fmtN(_i(ac['aportado']))}', sub: 'Tienes ${fmtN(_i(ac['cartera']))} en la cartera. Mínimo 50.'),
                    const SizedBox(height: 8),
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final n = await _pideNumero(context, titulo: 'Aportar a la torre', ayuda: 'Los cinabrios aportados hacen subir la torre y te dan experiencia.', boton: 'Aportar');
                        if (n != null && n > 0) await accion({'accion': 'aportar', 'n': n}, (r) => 'Has aportado ${fmtN(_i(r['aportado']))} cinabrios.');
                      },
                      icon: const Icon(LucideIcons.heartHandshake, size: 18),
                      label: const Text('Aportar cinabrios'),
                    ),
                  ],
                ),
              ),
              if (_l(d['mios']).isNotEmpty) ...[
                const SectionTitle('Tus materiales que hacen falta'),
                Box(
                  child: Column(
                    children: [
                      for (final m in _l(d['mios']))
                        _Fila(
                          icon: EcoIcon('mat-${m['k']}', size: 30),
                          title: '${m['nombre']}  ×${fmtN(_i(m['tiene']))}',
                          sub: '${m['familia']} · cada uno vale ${m['vale']} puntos',
                          trailing: FilledButton.tonal(
                            onPressed: () => accion({'accion': 'material', 'valor': m['k'], 'n': 0}, (r) => 'Has dado ${r['n']} de ${r['nombre']} (${r['puntos']} puntos).'),
                            child: Text('Dar ${m['max']}'),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
            const SectionTitle('Más de la torre'),
            Box(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  for (final (i, ico, n, s) in const [
                    (0, 'g-1', 'Zonas y guardianes', 'Las diez zonas y quién las defiende.'),
                    (1, 'o-casa', 'Quién vive en cada planta', 'La torre de rangos, de 300 pisos.'),
                    (2, 'o-ladrillo', 'Prueba el ascenso', 'Con 100 cinabrios de mentira.'),
                    (3, 'o-grafica', 'Cómo va la economía', 'Índice de precios, cambio y gráficas.'),
                    (4, 'i-pergamino', 'Las reglas', 'De la torre, del dinero y contra las trampas.'),
                  ])
                    InkWell(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BabelMasScreen(tab: i))),
                      child: _Fila(icon: EcoIcon(ico, size: 38), title: n, sub: s, trailing: const Icon(LucideIcons.chevronRight, size: 18, color: C.muted)),
                    ),
                ],
              ),
            ),
            if (_l(t['salas']).isNotEmpty) ...[
              const SectionTitle('Salas de la torre'),
              Box(
                child: Column(
                  children: [
                    for (final s in _l(t['salas']))
                      _Fila(
                        icon: Icon(s['activa'] == true ? LucideIcons.doorOpen : LucideIcons.doorClosed, color: s['activa'] == true ? C.green : C.muted),
                        title: '${s['nombre']} · piso ${s['piso']}',
                        sub: limpio('${s['desc']}'),
                      ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _req(String nombre, int hay, int req, Color c, String ico) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        EcoIcon(ico, size: 28),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(nombre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                  if (hay >= req) const Icon(LucideIcons.check, size: 15, color: C.green),
                  const SizedBox(width: 4),
                  Text('${fmtN(hay > req ? req : hay)} / ${fmtN(req)}', style: const TextStyle(color: C.muted, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 4),
              _Barra(req == 0 ? 1 : hay / req, color: hay >= req ? C.green : c, height: 6),
            ],
          ),
        ),
      ],
    ),
  );

  List<Widget> _guardian(Map<String, dynamic> g) => [
    const SectionTitle('Guardián'),
    Box(
      color: const Color(0x22EF4444),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Fila(icon: const EcoIcon('e-jefe-1', size: 44), title: '${g['nombre']}', sub: 'Bloquea el piso ${g['piso']}. ${g['gente']} personas luchando.'),
          const SizedBox(height: 8),
          _Barra(_i(g['hp']) / (_i(g['max']) == 0 ? 1 : _i(g['max'])), color: const Color(0xFFEF4444), height: 10),
          const SizedBox(height: 4),
          Text('${fmtN(_i(g['hp']))} de ${fmtN(_i(g['max']))} de vida · resuelve acertijos para hacerle daño', style: const TextStyle(color: C.muted, fontSize: 12)),
        ],
      ),
    ),
  ];

  List<Widget> _averia(Map<String, dynamic> a) => [
    const SectionTitle('Avería'),
    Box(
      color: Color.alphaBlend(C.amber.withValues(alpha: .12), C.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Fila(
            icon: const Icon(LucideIcons.wrench, color: C.amber),
            title: '${a['nombre']}',
            sub: '${limpio('${a['desc']}')} Quedan ${falta(_i(a['hasta']))}.',
          ),
          const SizedBox(height: 6),
          _Barra(_i(a['hechos']) / (_i(a['req']) == 0 ? 1 : _i(a['req'])), color: C.amber),
          const SizedBox(height: 4),
          Text('${a['hechos']} de ${a['req']} acertijos para arreglarla', style: const TextStyle(color: C.muted, fontSize: 12)),
        ],
      ),
    ),
  ];

  List<Widget> _voto(Map<String, dynamic> v, Future<void> Function(String) votar) {
    final ops = _l(v['ops']);
    final total = ops.fold<int>(0, (a, o) => a + _i(o['votos']));
    return [
      SectionTitle(
        'Votación: sala del piso ${v['piso']}',
        trailing: Text('acaba en ${falta(_i(v['hasta']))}', style: const TextStyle(color: C.muted, fontSize: 12)),
      ),
      Box(
        child: Column(
          children: [
            for (final o in ops)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${o['nombre']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(limpio('${o['desc']}'), style: const TextStyle(color: C.muted, fontSize: 12)),
                          const SizedBox(height: 4),
                          _Barra(total == 0 ? 0 : _i(o['votos']) / total, color: C.purple, height: 6),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('${o['votos']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(width: 8),
                    OutlinedButton(onPressed: () => votar('${o['k']}'), child: const Text('Votar')),
                  ],
                ),
              ),
          ],
        ),
      ),
    ];
  }
}

/// Un acertijo de la torre: a veces primero hay que memorizar algo, después se elige la respuesta contra reloj.
class AcertijoScreen extends StatefulWidget {
  const AcertijoScreen({super.key});
  @override
  State<AcertijoScreen> createState() => _AcertijoScreenState();
}

class _AcertijoScreenState extends State<AcertijoScreen> {
  Map<String, dynamic>? _a; // game, nonce, acertijo, destino
  Map<String, dynamic>? _fin;
  String? _error;
  bool _busy = false;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _pide({'accion': 'acertijo'});
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _fin == null) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _pide(Map<String, dynamic> body) async {
    setState(() => _busy = true);
    try {
      final j = await Api.i.post('/eco/torre', body);
      final r = _m(j['res']);
      setState(() => r['fin'] == true ? _fin = r : _a = r);
    } on ApiError catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Sin conexión. Prueba otra vez.');
    }
    if (mounted) setState(() => _busy = false);
  }

  static const _destinos = {
    'guardian': 'Contra el guardián: si aciertas, le haces daño.',
    'averia': 'Para arreglar la avería de la torre.',
    'plano': 'Si aciertas, ganas un plano para el siguiente piso.',
    'practica': 'De práctica: la torre ya tiene todos los planos.',
  };

  @override
  Widget build(BuildContext context) {
    final a = _a == null ? null : _m(_a!['acertijo']);
    final hasta = _i(a?['hasta']);
    return Scaffold(
      appBar: AppBar(
        title: Text(a?['nombre'] != null ? '${a!['nombre']}' : 'Acertijo', style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                if (_error != null)
                  Box(
                    child: _Fila(
                      icon: const Icon(LucideIcons.clock, color: C.amber),
                      title: 'Ahora no',
                      sub: limpio(_error!),
                    ),
                  )
                else if (_fin != null)
                  _resultado(_fin!)
                else if (a == null)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  Row(
                    children: [
                      Chip(label: Text('Dificultad ${a['dif']}'), avatar: const Icon(LucideIcons.gauge, size: 16)),
                      const Spacer(),
                      Icon(LucideIcons.timer, color: hasta - _now() < 15 ? C.pink : C.muted, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        hasta > _now() ? '${hasta - _now()} s' : 'Se acabó el tiempo',
                        style: TextStyle(fontWeight: FontWeight.w800, color: hasta - _now() < 15 ? C.pink : C.text),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(_destinos['${_a!['destino']}'] ?? '', style: const TextStyle(color: C.muted, fontSize: 13)),
                  const SizedBox(height: 14),
                  if (a['mem'] != null) ...[
                    const Text('Fíjate bien y recuérdalo:', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Box(
                      color: C.tint,
                      child: SelectableText(
                        limpio('${a['mem']}'),
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'monospace'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _pide({'accion': 'lista', 'game': _a!['game'], 'nonce': _a!['nonce']}),
                      icon: const Icon(LucideIcons.eyeOff),
                      label: const Text('Ya lo tengo, enséñame la pregunta'),
                    ),
                  ] else ...[
                    Box(
                      child: Text(limpio('${a['q']}'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.35)),
                    ),
                    const SizedBox(height: 14),
                    for (final (i, o) in (a['opts'] as List? ?? []).indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14), alignment: Alignment.centerLeft),
                          onPressed: _busy ? null : () => _pide({'accion': 'responder', 'game': _a!['game'], 'nonce': _a!['nonce'], 'n': i}),
                          child: Text(limpio('$o'), style: const TextStyle(fontSize: 16)),
                        ),
                      ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _resultado(Map<String, dynamic> r) {
    final bien = r['bien'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Box(
          color: bien ? const Color(0x2222C55E) : const Color(0x22EF4444),
          child: Column(
            children: [
              Icon(bien ? LucideIcons.partyPopper : (r['tarde'] == true ? LucideIcons.timerOff : LucideIcons.x), size: 46, color: bien ? C.green : const Color(0xFFEF4444)),
              const SizedBox(height: 10),
              Text(bien ? '¡Correcto!' : (r['tarde'] == true ? 'Se acabó el tiempo' : 'No era esa'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              if (!bien)
                Text(
                  'La buena era: ${limpio('${r['buena']}')}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: C.muted),
                ),
              if (bien) ...[
                Text(
                  '+${fmtN(_i(r['ganado']))} cinabrios',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: C.amber, fontSize: 18),
                ),
                if (r['dano'] != null) Text('Le has quitado ${fmtN(_i(r['dano']))} de vida al guardián.', style: const TextStyle(color: C.muted)),
                if (r['vencido'] != null)
                  Text(
                    '¡${r['vencido']} ha caído!',
                    style: const TextStyle(color: C.green, fontWeight: FontWeight.w800),
                  ),
                if (r['arreglada'] == true)
                  const Text(
                    '¡La avería está arreglada!',
                    style: TextStyle(color: C.green, fontWeight: FontWeight.w800),
                  ),
                if (r['destino'] == 'plano') const Text('Has conseguido un plano para la torre.', style: TextStyle(color: C.muted)),
              ],
              if (r['cura'] != null) Text('El guardián se ha curado ${fmtN(_i(r['cura']))}.', style: const TextStyle(color: C.muted)),
              const SizedBox(height: 8),
              Text('El siguiente, en ${falta(_i(r['siguiente']))}.', style: const TextStyle(color: C.muted, fontSize: 13)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Volver a la torre')),
      ],
    );
  }
}

/* ------------------------------------------------------------------ recolectar */

class _Recolectar extends StatefulWidget {
  const _Recolectar();
  @override
  State<_Recolectar> createState() => _RecolectarState();
}

class _RecolectarState extends State<_Recolectar> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static const _ico = {'pescar': 'o-cana', 'minar': 'o-pico', 'talar': 'o-hacha'};
  static const _verbo = {'pescar': 'Pescar', 'minar': 'Minar', 'talar': 'Talar'};

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Loader<Map<String, dynamic>>(
      load: () async => _m((await Api.i.post('/eco/recolectar', {'accion': 'ver'}))['res']),
      builder: (context, d, reload) {
        final tareas = _m(d['tareas']);
        final mats = _l(d['materiales']);
        final venta = d['venta'] == null ? null : _m(d['venta']);
        Future<void> hacer(String accion) async {
          final r = await _run(context, '/eco/recolectar', {'accion': accion});
          if (r == null) return;
          if (context.mounted) {
            if (accion == 'vender') {
              toast(context, 'Vendido por ${fmtN(_i(r['ganado'] ?? r['total']))} cinabrios.');
            } else {
              final x = <String>['+${r['qty']} ${r['nombre']}'];
              if (r['ademas'] != null) x.add('y ${r['ademas']}');
              if (r['nuevo'] != null) x.add('¡nuevo: ${_m(r['nuevo'])['nombre']}!');
              toast(context, x.join(' '));
            }
          }
          await reload();
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            for (final e in tareas.entries) _tarea(e.key, _m(e.value), () => hacer(e.key)),
            SectionTitle(
              'Mochila',
              trailing: Text('${mats.length} materiales', style: const TextStyle(color: C.muted, fontSize: 13)),
            ),
            if (mats.isEmpty)
              const Box(
                child: Text('Tu mochila está vacía. Pesca, mina o tala para llenarla.', style: TextStyle(color: C.muted)),
              )
            else
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (venta != null) ...[
                      Text('Hoy la tienda te puede comprar ${fmtN((_i(venta['tope']) - _i(venta['hoy'])).clamp(0, 1 << 40))} más en materiales.', style: const TextStyle(color: C.muted, fontSize: 13)),
                      const SizedBox(height: 8),
                    ],
                    EsperaBoton(label: 'Vender todo (menos los raros)', icon: LucideIcons.coins, onPressed: () => hacer('vender'), filled: false),
                    const SizedBox(height: 8),
                    for (final m in mats.take(40))
                      _Fila(
                        icon: EcoIcon('mat-${m['k']}', size: 30),
                        title: '${m['nombre']}  ×${fmtN(_i(m['qty']))}',
                        sub: [
                          if (m['rareza'] != null) '${m['rareza']}',
                          '${fmtN(_i(m['precio']))} cada uno',
                          if (m['sirve'] is List && (m['sirve'] as List).isNotEmpty) 'para ${(m['sirve'] as List).join(', ')}',
                        ].join(' · '),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _tarea(String k, Map<String, dynamic> t, Future<void> Function() hacer) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EcoIcon(_ico[k] ?? 'o-mochila', size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${t['nombre']} · nivel ${t['nivel']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    Text('${t['region_nombre']} · sale ${t['da']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text('Experiencia', style: TextStyle(fontSize: 12, color: C.muted)),
              const Spacer(),
              Text('${t['xp']} / ${t['necesita']}', style: const TextStyle(fontSize: 12, color: C.muted)),
            ],
          ),
          const SizedBox(height: 4),
          _Barra(_i(t['xp']) / (_i(t['necesita']) == 0 ? 1 : _i(t['necesita'])), color: C.purple, height: 6),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text('${t['herramienta']}', style: const TextStyle(fontSize: 12, color: C.muted)),
              ),
              Text('${t['usos']} / ${t['usos_max']} usos', style: TextStyle(fontSize: 12, color: _i(t['usos']) < 10 ? C.pink : C.muted)),
            ],
          ),
          const SizedBox(height: 4),
          _Barra(_i(t['usos']) / (_i(t['usos_max']) == 0 ? 1 : _i(t['usos_max'])), color: C.cyan, height: 6),
          const SizedBox(height: 12),
          EsperaBoton(label: _verbo[k] ?? k, icon: LucideIcons.hand, hasta: t['espera'] == null ? null : _i(t['espera']), onPressed: hacer),
        ],
      ),
    ),
  );
}

/* ------------------------------------------------------------------ tienda */

class _Tienda extends StatefulWidget {
  const _Tienda();
  @override
  State<_Tienda> createState() => _TiendaState();
}

class _TiendaState extends State<_Tienda> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/eco/tienda'),
      builder: (context, d, reload) {
        final mios = _m(d['mios']);
        Future<void> hacer(String accion, Map<String, dynamic> it) async {
          final r = await _run(context, '/eco/tienda', {'accion': accion, 'item': it['k'], 'qty': 1});
          if (r == null) return;
          if (context.mounted) {
            toast(context, accion == 'comprar' ? 'Comprado: ${r['nombre']} por ${fmtN(_i(r['pagado']))}. Te quedan ${fmtN(_i(r['cartera']))}.' : limpio('${r['mensaje'] ?? 'Usado.'}'));
          }
          await reload();
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            const Text('Los precios suben un poco con cada compra y bajan solos con el tiempo.', style: TextStyle(color: C.muted, fontSize: 13)),
            const SizedBox(height: 10),
            for (final it in _l(d['items']))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          EcoIcon('i-${it['k']}', size: 42),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${it['nombre']}${mios[it['k']] != null ? '  · tienes ${mios[it['k']]}' : ''}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                const SizedBox(height: 2),
                                Text(limpio('${it['desc']}'), style: const TextStyle(color: C.muted, fontSize: 13)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Cinabrio(size: 20),
                          const SizedBox(width: 6),
                          Text(
                            fmtN(_i(it['precio'])),
                            style: const TextStyle(fontWeight: FontWeight.w800, color: C.amber),
                          ),
                          const Spacer(),
                          if (mios[it['k']] != null) ...[EsperaBoton(label: 'Usar', icon: LucideIcons.sparkles, onPressed: () => hacer('usar', it), filled: false), const SizedBox(width: 8)],
                          EsperaBoton(label: 'Comprar', icon: LucideIcons.shoppingBag, onPressed: () => hacer('comprar', it)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (_l(d['anuncios']).isNotEmpty) ...[
              const SectionTitle('Mercado entre personas'),
              Box(
                child: Column(
                  children: [
                    for (final a in _l(d['anuncios']))
                      _Fila(
                        icon: EcoIcon('i-${a['item']}', size: 30),
                        title: '${a['nombre']}  ×${a['qty']}',
                        sub: 'De ${a['vendedor'] ?? 'alguien'} · se compra en Discord',
                        trailing: Text(
                          fmtN(_i(a['precio'])),
                          style: const TextStyle(fontWeight: FontWeight.w800, color: C.amber),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/* ------------------------------------------------------------------ ranking */

class _Ranking extends StatefulWidget {
  const _Ranking();
  @override
  State<_Ranking> createState() => _RankingState();
}

class _RankingState extends State<_Ranking> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/eco/ranking'),
      builder: (context, d, reload) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Box(
            color: C.tint,
            child: Row(
              children: [
                _Dato('Jugando (14 días)', fmtN(_i(d['jugadores']))),
                _Dato('Cinabrios en total', fmtN(_i(d['masa'])), color: C.amber),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const _BuscaPersona(),
          const SectionTitle('Los que más alto han subido'),
          for (final r in _l(d['rangos']))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Box(
                color: r['yo'] == true ? C.tintStrong : null,
                onTap: r['yo'] == true ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => PersonaEcoScreen(nombre: '${r['name']}'))),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 34,
                      child: Text(
                        '${r['puesto']}',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: switch (_i(r['puesto'])) {
                            1 => C.amber,
                            2 => const Color(0xFFCBD5E1),
                            3 => const Color(0xFFD97706),
                            _ => C.muted,
                          },
                        ),
                      ),
                    ),
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: C.line,
                      foregroundImage: r['avatar'] != null ? NetworkImage('${r['avatar']}') : null,
                      child: const Icon(LucideIcons.user, size: 16, color: C.muted),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${r['name']}${r['yo'] == true ? '  (tú)' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text('piso ${r['piso']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/* ================================================================ cartera de otra persona (1.6.0) */

/// babel.cinammon.net/yo/{nombre}: lo mismo que su página, si su perfil es público. Datos: /eco/persona/{nombre}.
class PersonaEcoScreen extends StatelessWidget {
  const PersonaEcoScreen({super.key, required this.nombre});
  final String nombre;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(nombre)),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/eco/persona/${Uri.encodeComponent(nombre)}'),
      builder: (context, d, reload) {
        if (d['privado'] == true) {
          return const Padding(
            padding: EdgeInsets.all(28),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(LucideIcons.lock, size: 44, color: C.muted),
              SizedBox(height: 12),
              Text('Su cartera es privada', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
              SizedBox(height: 6),
              Text('Esta persona ha decidido no enseñar su perfil.', textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
            ]),
          );
        }
        final p = _m(d['perfil']);
        final st = _m(p['stats']);
        final masc = _m(p['mascota']);
        final xp0 = _i(p['xp_nivel']), xp1 = _i(p['xp_siguiente']), xp = _i(p['xp']);
        final estados = [
          if (p['carcel'] == true) ('En la cárcel', C.amber),
          if (p['congelada'] == true) ('Cartera congelada', C.cyan),
          if (p['candado'] == true) ('Con candado', C.green),
        ];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            Box(
              color: C.tint,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${p['name']}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                if (p['titulo'] != null) Text('${p['titulo']}', style: TextStyle(color: C.pink, fontWeight: FontWeight.w700)),
                if (d['yo'] == true) const Text('Es tu cartera', style: TextStyle(color: C.muted, fontSize: 12.5)),
                const SizedBox(height: 12),
                Row(children: [
                  const Cinabrio(size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      FittedBox(fit: BoxFit.scaleDown, child: Text(fmtN(_i(p['cartera'])), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900))),
                      const Text('cinabrios en la cartera', style: TextStyle(color: C.muted, fontSize: 13)),
                    ]),
                  ),
                  if (p['puesto'] != null)
                    Column(children: [
                      Text('#${p['puesto']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: C.amber)),
                      Text('piso ${p['piso'] ?? 0}', style: const TextStyle(color: C.muted, fontSize: 12)),
                    ]),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  _Dato('Cámara', fmtN(_i(p['camara'])), color: C.cyan),
                  _Dato('Racha', _i(p['racha']) == 1 ? '1 día' : '${_i(p['racha'])} días', color: C.amber),
                  _Dato('Nivel', '${p['nivel']}', color: C.purple),
                ]),
                const SizedBox(height: 12),
                _Barra((xp - xp0) / ((xp1 - xp0) == 0 ? 1 : xp1 - xp0), color: C.purple),
                const SizedBox(height: 4),
                Text('${fmtN(xp - xp0)} / ${fmtN(xp1 - xp0)} XP para el nivel ${_i(p['nivel']) + 1}', style: const TextStyle(color: C.muted, fontSize: 12)),
                if (estados.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final (t, c) in estados)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(color: c.withValues(alpha: .13), borderRadius: BorderRadius.circular(99)),
                        child: Text(t, style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12)),
                      ),
                  ]),
                ],
              ]),
            ),
            const SizedBox(height: 10),
            Box(
              child: Column(children: [
                _Fila(icon: const EcoIcon('o-maletin'), title: p['oficio_nombre'] != null ? 'Trabaja de ${p['oficio_nombre']}' : 'Aún no tiene oficio'),
                if (masc.isNotEmpty) _Fila(icon: Icon(LucideIcons.pawPrint, color: C.pink, size: 30), title: '${masc['nombre']}', sub: '${masc['especie'] ?? ''} · nivel ${masc['nivel'] ?? 1}'),
                if (p['banda'] != null) _Fila(icon: const Icon(LucideIcons.users, color: C.cyan, size: 30), title: 'Banda ${_m(p['banda'])['nombre']}'),
              ]),
            ),
            const SectionTitle('Lo que ha hecho'),
            Box(
              child: Column(children: [
                for (final (k, t) in [
                  ('trabajos', 'Trabajos'),
                  ('aportado', 'Cinabrios aportados a la torre'),
                  ('piso_max', 'Piso más alto'),
                  ('ascensos', 'Ascensos'),
                  ('robos_ok', 'Robos con éxito'),
                  ('robos_mal', 'Robos fallidos'),
                  ('crimen_ok', 'Crímenes con éxito'),
                  ('crimen_mal', 'Crímenes fallidos'),
                  ('carcel', 'Veces en la cárcel'),
                ])
                  if (st[k] != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(children: [
                        Expanded(child: Text(t, style: const TextStyle(color: C.muted))),
                        Text(fmtN(_i(st[k])), style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]),
                    ),
              ]),
            ),
          ],
        );
      },
    ),
  );
}
