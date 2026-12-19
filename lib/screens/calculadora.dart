import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../i18n.dart';
import '../ui.dart';
import 'estadisticas.dart' show cifra;
import 'tienda.dart';

/// Lo que hace falta para una cantidad de uso. Las mismas cuentas que ResourceCalculator.tsx y cin-calc.js en la web.
class Servicio {
  const Servicio(this.id, this.icon, this.name, this.sub, this.min, this.max, this.def, this.unidad, this.ram, this.cpu, this.disco, this.cats, this.egg, {this.paso = 1});
  final String id, name, sub, unidad;
  final IconData icon;
  final int min, max, def, paso;
  final int Function(int) ram, cpu, disco; // GB, hilos y GB
  final List<String> cats;
  final String egg;
}

final servicios = [
  Servicio('minecraft', LucideIcons.pickaxe, 'Minecraft Paper', 'Juegos', 5, 100, 20, 'jugadores a la vez', (n) => math.max(2, (2 + (n - 5) * .1).ceil()), (n) => n > 50 ? 4 : (n > 25 ? 3 : 2), (n) => (15 + n * .35).ceil(), const ['minecraft'], r'^paper$'),
  Servicio('mta', LucideIcons.car, 'Multi Theft Auto', 'Juegos', 10, 250, 50, 'jugadores a la vez', (n) => math.max(1, (1 + n * .015).ceil()), (n) => n > 120 ? 3 : 2, (n) => (10 + n * .1).ceil(), const [], r'^multi theft auto$'),
  Servicio('nodejs', LucideIcons.bot, 'Node.js', 'Webs y bots', 1000, 100000, 15000, 'peticiones al mes', (n) => n > 50000 ? 3 : (n > 20000 ? 2 : 1), (n) => n > 40000 ? 2 : 1, (n) => n > 40000 ? 20 : 10, const ['bots', 'web'], r'^node\.js generic$', paso: 1000),
  Servicio('mariadb', LucideIcons.database, 'MariaDB', 'Bases de datos', 1, 20, 3, 'bases de datos a la vez', (n) => math.max(1, (n * .5).ceil()), (n) => n > 10 ? 2 : 1, (n) => n * 5, const ['databases'], r'^mariadb'),
];

typedef Pide = ({int ram, int cpu, int disco}); // MB, % y GB

/// El plan más barato que cubre todo; si ninguno llega, el más grande que haya.
({Map<String, dynamic> plan, bool llega})? planPara(Servicio s, Pide n, List<Map<String, dynamic>> cats) {
  final egg = RegExp(s.egg, caseSensitive: false);
  num v(Map<String, dynamic> p, String k) => p[k] as num? ?? 0;
  final l = [
    for (final c in cats)
      for (final p in (c['plans'] as List? ?? []).cast<Map<String, dynamic>>())
        if (p['role'] == null && v(p, 'ram_mb') > 0 && ('${p['egg'] ?? ''}'.isNotEmpty ? egg.hasMatch('${p['egg']}') : s.cats.contains(c['key']))) p,
  ];
  if (l.isEmpty) return null;
  int precio(Map<String, dynamic> a, Map<String, dynamic> b) => v(a, 'price').compareTo(v(b, 'price'));
  final ok = l.where((p) => v(p, 'ram_mb') >= n.ram && v(p, 'cpu_pct') >= n.cpu && v(p, 'storage_gb') >= n.disco).toList()..sort(precio);
  if (ok.isNotEmpty) return (plan: ok.first, llega: true);
  l.sort((a, b) => v(b, 'ram_mb') != v(a, 'ram_mb') ? v(b, 'ram_mb').compareTo(v(a, 'ram_mb')) : precio(a, b));
  return (plan: l.first, llega: false);
}

/// Cinetas al día, como FreeTier::dailyCost en la tienda.
int cinetasAlDia(Map<String, dynamic> c, Pide n) {
  num v(String k) => c[k] as num? ?? 0;
  return (v('base') + n.ram / 1024 * v('ram_gb') + n.cpu / 100 * v('cpu') + n.disco * v('disk_gb')).ceil();
}

/// Calculadora (1.8.9): cuánto servidor hace falta y cuánto cuesta, en euros o en cinetas.
class CalculadoraScreen extends StatefulWidget {
  const CalculadoraScreen({super.key});
  @override
  State<CalculadoraScreen> createState() => _CalculadoraScreenState();
}

class _CalculadoraScreenState extends State<CalculadoraScreen> {
  Servicio s = servicios.first;
  late int n = s.def;
  bool cinetas = false;
  String ciclo = 'monthly';
  int? dias;

  static const _ciclos = [('monthly', '1 mes', 1), ('quarterly', '3 meses', 3), ('semiannual', '6 meses', 6), ('yearly', '1 año', 12)];

  static String _ram(num mb) => mb < 1024 ? '$mb MB' : '${(mb / 1024).toStringAsFixed(mb % 1024 == 0 ? 0 : 1)} GB';
  static String _specs(num ram, num cpu, num disco) => '${_ram(ram)} de RAM · $cpu % de CPU · $disco GB de disco';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Calculadora')),
    body: SafeArea(
      child: Loader<Map<String, dynamic>>(
        load: () => Api.i.get('/plans'),
        builder: (context, d, _) {
          final cats = ((d['plans'] is Map ? d['plans']['categories'] : null) as List? ?? []).cast<Map<String, dynamic>>();
          final Pide pide = (ram: s.ram(n) * 1024, cpu: s.cpu(n) * 100, disco: s.disco(n));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              const Text('Elige qué quieres montar y cuánta gente lo va a usar. Te decimos qué servidor necesitas y cuánto cuesta.', style: TextStyle(color: C.muted)),
              const SizedBox(height: 14),
              _servicios(),
              const SizedBox(height: 10),
              _cantidad(),
              const SizedBox(height: 10),
              Row(children: [
                _dato(LucideIcons.memoryStick, '${s.ram(n)} GB', 'RAM'),
                const SizedBox(width: 8),
                _dato(LucideIcons.cpu, '${s.cpu(n)}', s.cpu(n) == 1 ? 'hilo de CPU' : 'hilos de CPU'),
                const SizedBox(width: 8),
                _dato(LucideIcons.hardDrive, '${s.disco(n)} GB', 'disco'),
              ]),
              const SectionTitle('Cuánto cuesta'),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [ButtonSegment(value: false, label: Text('Dinero real')), ButtonSegment(value: true, label: Text('Cinetas'))],
                selected: {cinetas},
                onSelectionChanged: (v) => setState(() => cinetas = v.first),
              ),
              const SizedBox(height: 10),
              if (cinetas) _enCinetas((d['calc'] as Map?)?.cast<String, dynamic>(), pide, planPara(s, pide, cats)?.llega == true) else _enEuros(planPara(s, pide, cats), pide),
            ],
          );
        },
      ),
    ),
  );

  Widget _servicios() => LayoutBuilder(
    builder: (context, k) {
      final cols = k.maxWidth >= 640 ? 4 : 2;
      return Wrap(spacing: 8, runSpacing: 8, children: [
        for (final x in servicios)
          SizedBox(
            width: (k.maxWidth - 8 * (cols - 1)) / cols - .01,
            child: Semantics(
              selected: x.id == s.id,
              button: true,
              child: Box(
                padding: const EdgeInsets.all(14),
                color: x.id == s.id ? C.tintStrong : null,
                onTap: () => setState(() {
                  s = x;
                  n = x.def;
                }),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(x.icon, color: x.id == s.id ? C.pink : C.muted, size: 22),
                  const SizedBox(height: 8),
                  Text(x.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(x.sub, maxLines: 1, style: const TextStyle(color: C.muted, fontSize: 12.5)),
                ]),
              ),
            ),
          ),
      ]);
    },
  );

  Widget _cantidad() => Box(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(cifra(n), style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: C.pink)),
      Text(s.unidad, style: const TextStyle(color: C.muted)),
      Slider(
        value: n.toDouble(),
        min: s.min.toDouble(),
        max: s.max.toDouble(),
        divisions: (s.max - s.min) ~/ s.paso,
        label: cifra(n),
        semanticFormatterCallback: (v) => '${v.round()} ${s.unidad}',
        onChanged: (v) => setState(() => n = v.round()),
      ),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (final x in [s.min, s.max]) Text(cifra(x), style: const TextStyle(color: C.muted, fontSize: 12))]),
    ]),
  );

  Widget _dato(IconData i, String v, String t) => Expanded(
    child: Box(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: Column(children: [
        Icon(i, color: C.pink, size: 20),
        const SizedBox(height: 6),
        Text(v, maxLines: 1, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 12)),
      ]),
    ),
  );

  Widget _aviso(String t) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(LucideIcons.info, size: 18, color: C.pink),
      const SizedBox(width: 8),
      Expanded(child: Text(t, style: const TextStyle(fontSize: 13.5, height: 1.45))),
    ]),
  );

  Widget _precio(String label, String name, String specs, Widget precio, String per, Widget opciones, List<Widget> pie) => Box(
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(label, style: const TextStyle(color: C.muted, fontSize: 13)),
      Text(name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
      Text(specs, style: const TextStyle(color: C.muted, fontSize: 13)),
      const SizedBox(height: 12),
      precio,
      Text(per, style: const TextStyle(color: C.muted, fontSize: 13)),
      const SizedBox(height: 12),
      opciones,
      ...pie,
    ]),
  );

  static const _grande = TextStyle(fontSize: 30, fontWeight: FontWeight.w900);

  Widget _enEuros(({Map<String, dynamic> plan, bool llega})? r, Pide n) {
    if (r == null) {
      return Box(child: Column(children: [
        const Text('Ahora mismo no se pueden cargar los precios. Los tienes todos en la tienda.'),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TiendaScreen())), child: const Text('Ir a la tienda')),
      ]));
    }
    final p = r.plan;
    final pr = (p['prices'] as Map?)?.cast<String, dynamic>() ?? {'monthly': p['price']};
    final l = _ciclos.where((c) => pr[c.$1] != null).toList();
    final c = l.firstWhere((x) => x.$1 == ciclo, orElse: () => l.isEmpty ? _ciclos.first : l.first);
    final total = (pr[c.$1] ?? p['price'] ?? 0) as num;
    return _precio(
      r.llega ? 'Plan recomendado' : 'El plan más grande que hay',
      '${p['name']}',
      _specs(p['ram_mb'] as num, p['cpu_pct'] as num? ?? 0, p['storage_gb'] as num? ?? 0),
      Text(money(total), style: _grande),
      c.$3 == 1 ? 'al mes' : 'por ${c.$2}, sale a ${money(total / c.$3)} al mes',
      Wrap(spacing: 8, runSpacing: 8, children: [for (final x in l) ChoiceChip(label: Text(x.$2), selected: x.$1 == c.$1, onSelected: (_) => setState(() => ciclo = x.$1))]),
      [
        if (!r.llega) _aviso('Este plan no llega a lo que has calculado. Baja la cantidad o pregúntanos por un servidor a medida.'),
        const SizedBox(height: 14),
        FilledButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlanScreen(plan: p))), child: const Text('Ver el plan')),
        const SizedBox(height: 8),
        const Text('Precio sin descuentos. Si te toca alguno, se aplica al comprar.', style: TextStyle(color: C.muted, fontSize: 12.5)),
      ],
    );
  }

  Widget _enCinetas(Map<String, dynamic>? c, Pide n, bool hayPlan) {
    if (c == null) return const Box(child: Text('Ahora mismo no se puede cargar la tarifa en cinetas. Prueba otra vez en un rato.'));
    final max = (c['max'] as Map?)?[s.id] as Map?;
    final dur = (c['durations'] as List? ?? []).map((x) => (x as num).toInt()).toList();
    if (c['enabled'] != true || max == null || dur.isEmpty) return const Box(child: Text('Este servicio no se puede pedir con cinetas ahora mismo. Mira el precio en dinero real.'));
    int tope(int v, String k) => math.min(v, (max[k] as num).toInt());
    final Pide da = (ram: tope(n.ram, 'ram_mb'), cpu: tope(n.cpu, 'cpu_pct'), disco: tope(n.disco, 'disk_gb'));
    final llega = da == n;
    final dia = cinetasAlDia(c, da);
    final d = dur.contains(dias) ? dias! : dur[math.min(1, dur.length - 1)];
    final total = dia * d;
    return _precio(
      llega ? 'Servidor con cinetas' : 'Lo máximo con cinetas',
      s.name,
      _specs(da.ram, da.cpu, da.disco),
      Row(children: [const Cineta(size: 30), const SizedBox(width: 8), Flexible(child: Text(cifra(total), style: _grande))]),
      'cinetas por $d días, ${cifra(dia)} al día. Valen ${money(total / ((c['rate'] as num?) ?? 300))}',
      Wrap(spacing: 8, runSpacing: 8, children: [for (final x in dur) ChoiceChip(label: Text('$x días'), selected: x == d, onSelected: (_) => setState(() => dias = x))]),
      [
        if (!llega) _aviso(hayPlan ? 'Con cinetas no se llega a lo que has calculado. Sirve para empezar o probar; para esa cantidad, mejor un plan con dinero real.' : 'Con cinetas no se llega a lo que has calculado. Sirve para empezar o probar.'),
        if (c['full'] == true) _aviso('Ahora mismo no quedan plazas para servidores con cinetas.'),
        const SizedBox(height: 14),
        FilledButton(onPressed: () => openUrl(context, 'https://gratis.cinammon.net/', title: 'Servidor con cinetas'), child: const Text('Conseguirlo con cinetas')),
        const SizedBox(height: 8),
        TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TiendaScreen(tab: 1))), child: const Text('Conseguir cinetas')),
      ],
    );
  }
}
