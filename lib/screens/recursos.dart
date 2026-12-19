import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:open_filex/open_filex.dart';

import '../api.dart';
import '../ui.dart';
import '../i18n.dart';

/// recursos.cinammon.net dentro de la app (2026-12-17): colores, letras, logos, banners, vistas previas, insignias,
/// emojis del bot y del Discord, dibujos de la economía, iconos de la web y la tienda de Minecraft, con pantallas
/// propias. Datos: /api/app/v1/recursos (AppRecursosController en el panel, que lee App\Support\Recursos).
/// Tocar un color copia su código; tocar un icono copia su nombre; tocar una imagen la abre en grande para guardarla.

List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};

Color _hex(dynamic s) {
  final h = '$s'.replaceFirst('#', '');
  final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
  return v == null ? C.muted : Color(v);
}

const _apartados = <String, (String, IconData)>{
  'colores': ('Colores', LucideIcons.palette),
  'letras': ('Letras', LucideIcons.type),
  'logos': ('Logos', LucideIcons.image),
  'banners': ('Banners', LucideIcons.panelsTopLeft),
  'vistas': ('Vistas previas', LucideIcons.share2),
  'insignias': ('Insignias', LucideIcons.award),
  'emojis': ('Emojis del bot', LucideIcons.smile),
  'servidor': ('Emojis del Discord', LucideIcons.messageCircle),
  'economia': ('Dibujos de la economía', LucideIcons.gem),
  'iconos': ('Iconos de la web', LucideIcons.shapes),
  'minecraft': ('Tienda de Minecraft', LucideIcons.layers),
};

Future<void> _copiar(BuildContext context, String texto, String aviso) async {
  await Clipboard.setData(ClipboardData(text: texto));
  if (context.mounted) toast(context, aviso);
}

/// Margen lateral para que en pantallas anchas el contenido no pase de 1200 px.
double _lado(BuildContext context) => math.max(16, (MediaQuery.sizeOf(context).width - 1200) / 2);

/* ================================================================ pantalla pública */

/// Recursos de Cinammon. Sin [seccion] (o 'inicio') sale la portada; con una de
/// colores|letras|logos|banners|vistas|insignias|emojis|servidor|economia|iconos|minecraft, ese apartado.
class RecursosScreen extends StatelessWidget {
  const RecursosScreen({super.key, this.seccion});
  final String? seccion;

  @override
  Widget build(BuildContext context) {
    final k = seccion;
    if (k == null || !_apartados.containsKey(k)) return const _Portada();
    final (titulo, _) = _apartados[k]!;
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: Loader<Map<String, dynamic>>(
        load: () => Api.i.get('/recursos/$k'),
        builder: (context, d, _) => switch (k) {
          'colores' => _Colores(d),
          'letras' => _Letras(d),
          'banners' => _Banners(d),
          'insignias' => _Galeria(d, grupos: _l(d['grupos'])),
          'logos' || 'vistas' || 'minecraft' => _Galeria(d, grupos: [{'titulo': null, 'imagenes': d['imagenes']}], pequenas: k == 'minecraft'),
          'emojis' => _EmojisBot(d),
          'servidor' || 'economia' => _Emojis(d, pixel: k == 'economia'),
          'iconos' => _Iconos(d),
          _ => const SizedBox(),
        },
      ),
    );
  }
}

/* ================================================================ portada */

class _Portada extends StatelessWidget {
  const _Portada();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Recursos')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/recursos'),
      builder: (context, d, _) {
        final ahora = _m(d['ahora']);
        final tonos = (ahora['tonos'] as List? ?? []).map(_hex).toList();
        final aps = _l(d['apartados']);
        final grupos = <String, List<Map<String, dynamic>>>{};
        for (final a in aps) {
          grupos.putIfAbsent('${a['grupo']}', () => []).add(a);
        }
        final lado = _lado(context);
        return ListView(
          padding: EdgeInsets.fromLTRB(lado, 10, lado, 28),
          children: [
            PageHead(
              kicker: 'Ahora: ${ahora['texto'] ?? ''}',
              icon: LucideIcons.sparkles,
              title: 'Recursos de Cinammon',
              sub: 'Los colores, letras, logos, banners, emojis e iconos que usan las webs y el bot. Todo cambia de color con la temporada.',
            ),
            if (tonos.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(height: 12, child: Row(children: [for (final c in tonos) Expanded(child: ColoredBox(color: c))])),
                ),
              ),
            for (final g in grupos.entries) ...[
              SectionTitle(g.key),
              LayoutBuilder(
                builder: (context, c) {
                  final cols = c.maxWidth > 900 ? 3 : (c.maxWidth > 560 ? 2 : 1);
                  final w = (c.maxWidth - (cols - 1) * 10) / cols;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [for (final a in g.value) SizedBox(width: w, child: _Apartado(a))],
                  );
                },
              ),
            ],
            const SizedBox(height: 18),
            Box(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(LucideIcons.info, size: 18, color: C.pink),
                  const SizedBox(width: 10),
                  Expanded(child: Text('${d['nota'] ?? ''}', style: const TextStyle(color: C.muted, fontSize: 13.5, height: 1.45))),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _Apartado extends StatelessWidget {
  const _Apartado(this.a);
  final Map<String, dynamic> a;

  @override
  Widget build(BuildContext context) {
    final k = '${a['k']}';
    final n = (a['n'] as num?)?.toInt() ?? 0;
    return Box(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecursosScreen(seccion: k))),
      child: Row(
        children: [
          IconTile(_apartados[k]?.$2 ?? LucideIcons.folder, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${a['titulo']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 2),
                Text('${a['frase']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 12.5)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(_num(n), style: const TextStyle(color: C.muted, fontWeight: FontWeight.w700, fontSize: 12.5)),
          const SizedBox(width: 4),
          const Icon(LucideIcons.chevronRight, size: 18, color: C.muted),
        ],
      ),
    );
  }
}

String _num(int n) {
  final s = '$n';
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// Frase de arriba de cada apartado.
class _Lead extends StatelessWidget {
  const _Lead(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 6, 2, 4),
    child: Text(text, style: const TextStyle(color: C.muted, fontSize: 14, height: 1.45)),
  );
}

/* ================================================================ colores */

class _Colores extends StatelessWidget {
  const _Colores(this.d);
  final Map<String, dynamic> d;

  @override
  Widget build(BuildContext context) {
    final pals = _l(d['paletas']);
    final normales = pals.where((p) => p['pais'] != true).toList();
    final pais = pals.where((p) => p['pais'] == true).toList();
    final lado = _lado(context);
    SliverGrid rejilla(List<Map<String, dynamic>> l) => SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 420, mainAxisExtent: 250, crossAxisSpacing: 12, mainAxisSpacing: 12),
      itemCount: l.length,
      itemBuilder: (_, i) => _Paleta(l[i]),
    );
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(lado, 8, lado, 0),
          sliver: SliverList.list(children: [_Lead('${d['texto'] ?? ''}'), const SizedBox(height: 12)]),
        ),
        SliverPadding(padding: EdgeInsets.symmetric(horizontal: lado), sliver: rejilla(normales)),
        if (pais.isNotEmpty) ...[
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: lado),
            sliver: SliverList.list(children: const [SectionTitle('Fiestas de tu país'), _Lead('En las fiestas de tu país, los colores de su bandera.'), SizedBox(height: 10)]),
          ),
          SliverPadding(padding: EdgeInsets.symmetric(horizontal: lado), sliver: rejilla(pais)),
        ],
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: lado),
          sliver: SliverList.list(children: const [
            SectionTitle('Colores que no cambian'),
            _Lead('Tienen un significado, así que son iguales en todas las temporadas.'),
            SizedBox(height: 10),
          ]),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(lado, 0, lado, 28),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisExtent: 64, crossAxisSpacing: 10, mainAxisSpacing: 10),
            itemCount: _l(d['fijos']).length,
            itemBuilder: (context, i) {
              final f = _l(d['fijos'])[i];
              return Box(
                padding: const EdgeInsets.all(10),
                onTap: () => _copiar(context, '${f['hex']}', 'Copiado ${f['hex']}'),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), gradient: LinearGradient(colors: [_hex(f['claro']), _hex(f['hex'])], begin: Alignment.topLeft, end: Alignment.bottomRight)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${f['nombre']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                          Text('${f['hex']}', style: const TextStyle(color: C.muted, fontSize: 12, fontFamily: 'monospace')),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Paleta extends StatelessWidget {
  const _Paleta(this.p);
  final Map<String, dynamic> p;

  @override
  Widget build(BuildContext context) {
    final grad = (p['degradado'] as List? ?? []).map(_hex).toList();
    final tonos = _l(p['tonos']);
    final ahora = p['ahora'] == true;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: ahora ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: C.pink, width: 1.4)) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 62,
            decoration: BoxDecoration(gradient: grad.length >= 2 ? LinearGradient(colors: grad, begin: Alignment.centerLeft, end: Alignment.centerRight) : null),
            alignment: Alignment.topRight,
            padding: const EdgeInsets.all(8),
            child: ahora
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: BorderRadius.circular(99)),
                    child: const Text('AHORA', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1, color: Colors.white)),
                  )
                : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Row(
              children: [
                Expanded(child: Text('${p['nombre']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                if (p['fechas'] != null) Flexible(child: Text('${p['fechas']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 12))),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisExtent: 64, mainAxisSpacing: 4, crossAxisSpacing: 4),
              itemCount: tonos.length,
              itemBuilder: (_, i) => _Tono(tonos[i]),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tono extends StatelessWidget {
  const _Tono(this.t);
  final Map<String, dynamic> t;
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(8),
    onTap: () => _copiar(context, '${t['hex']}', 'Copiado ${t['hex']}'),
    child: Tooltip(
      message: '${t['nombre']} · ${t['hex']}',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(width: 26, height: 26, decoration: BoxDecoration(color: _hex(t['hex']), borderRadius: BorderRadius.circular(8))),
          const SizedBox(height: 3),
          Text('${t['nombre']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600)),
          Text('${t['hex']}', style: const TextStyle(fontSize: 9.5, color: C.muted, fontFamily: 'monospace')),
        ],
      ),
    ),
  );
}

/* ================================================================ letras */

class _Letras extends StatelessWidget {
  const _Letras(this.d);
  final Map<String, dynamic> d;

  @override
  Widget build(BuildContext context) {
    final lado = _lado(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(lado, 8, lado, 28),
      children: [
        _Lead('${d['texto'] ?? ''}'),
        const SizedBox(height: 8),
        for (final f in _l(d['letras'])) ...[
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${f['uso']}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                const SizedBox(height: 8),
                Text(
                  '${f['nombre']}',
                  style: f['familia'] == 'Orbitron' ? orbitron(size: 34, weight: 800) : const TextStyle(fontFamily: 'Inter', fontSize: 34, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  '${d['muestra'] ?? ''}',
                  style: f['familia'] == 'Orbitron' ? orbitron(size: 15, weight: 600, color: C.muted) : const TextStyle(fontFamily: 'Inter', fontSize: 15, color: C.muted),
                ),
                const SizedBox(height: 10),
                Text('${f['texto']}', style: const TextStyle(fontSize: 13.5, height: 1.4)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _copiar(context, '${f['nombre']}', 'Copiado «${f['nombre']}»'),
                      icon: const Icon(LucideIcons.copy, size: 17),
                      label: const Text('Copiar el nombre'),
                    ),
                    // Descargar una letra solo se puede desde su página oficial (fuera de la app)
                    if (f['url'] != null)
                      OutlinedButton.icon(
                        onPressed: () => openUrl(context, '${f['url']}', external: true),
                        icon: const Icon(LucideIcons.download, size: 17),
                        label: const Text('Descargar la letra'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Box(
          color: C.tint,
          child: Row(
            children: [
              Icon(LucideIcons.type, color: C.pink, size: 18),
              const SizedBox(width: 10),
              Expanded(child: Text('${d['nota'] ?? ''}', style: const TextStyle(fontSize: 13.5))),
            ],
          ),
        ),
      ],
    );
  }
}

/* ================================================================ imágenes */

/// Logos, vistas previas, insignias y tienda de Minecraft: rejilla perezosa con buscador; tocar abre el visor.
class _Galeria extends StatefulWidget {
  const _Galeria(this.d, {required this.grupos, this.pequenas = false});
  final Map<String, dynamic> d;
  final List<Map<String, dynamic>> grupos;
  final bool pequenas;
  @override
  State<_Galeria> createState() => _GaleriaState();
}

class _GaleriaState extends State<_Galeria> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final lado = _lado(context);
    final k = '${widget.d['k']}';
    final ancha = k == 'vistas' || k == 'logos';
    final cuadrada = k == 'insignias' || k == 'minecraft';
    final max = cuadrada ? 150.0 : (ancha ? 360.0 : 260.0);
    final alto = cuadrada ? 150.0 : (k == 'vistas' ? 230.0 : 170.0);
    final norm = q.trim().toLowerCase();
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(lado, 8, lado, 0),
          sliver: SliverList.list(children: [
            _Lead('${widget.d['texto'] ?? ''}'),
            const SizedBox(height: 10),
            _Buscador(hint: 'Buscar', onChanged: (v) => setState(() => q = v)),
          ]),
        ),
        for (final g in widget.grupos) ...[
          if (g['titulo'] != null)
            SliverPadding(padding: EdgeInsets.symmetric(horizontal: lado), sliver: SliverToBoxAdapter(child: SectionTitle('${g['titulo']}'))),
          () {
            final l = _l(g['imagenes']).where((i) => norm.isEmpty || '${i['nombre']} ${i['host'] ?? ''}'.toLowerCase().contains(norm)).toList();
            return SliverPadding(
              padding: EdgeInsets.fromLTRB(lado, 12, lado, 8),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: max, mainAxisExtent: alto, crossAxisSpacing: 10, mainAxisSpacing: 10),
                itemCount: l.length,
                itemBuilder: (context, i) => _ImagenTile(l[i], fondoClaro: false, pixel: widget.pequenas),
              ),
            );
          }(),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

class _ImagenTile extends StatelessWidget {
  const _ImagenTile(this.i, {this.fondoClaro = false, this.pixel = false});
  final Map<String, dynamic> i;
  final bool fondoClaro, pixel;

  @override
  Widget build(BuildContext context) {
    final w = (i['w'] as num?)?.toDouble(), h = (i['h'] as num?)?.toDouble();
    final sub = i['host'] ?? (w != null && h != null ? '${w.toInt()}×${h.toInt()}' : null);
    return Box(
      padding: EdgeInsets.zero,
      onTap: () => _verImagen(context, '${i['url']}', '${i['nombre']}', pixel: pixel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              color: const Color(0xFF0F0D0C),
              padding: const EdgeInsets.all(10),
              child: _Red('${i['url']}', pixel: pixel),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
            child: Row(
              children: [
                Expanded(child: Text('${i['nombre']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
                if (sub != null) ...[const SizedBox(width: 6), Flexible(child: Text('$sub', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 11.5)))],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Imagen de internet sin deformar, con su hueco mientras carga.
class _Red extends StatelessWidget {
  const _Red(this.url, {this.pixel = false, this.fit = BoxFit.contain});
  final String url;
  final bool pixel;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) => Image.network(
    url,
    fit: fit,
    filterQuality: pixel ? FilterQuality.none : FilterQuality.medium,
    gaplessPlayback: true,
    loadingBuilder: (_, child, p) => p == null ? child : const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
    errorBuilder: (_, _, _) => const Center(child: Icon(LucideIcons.imageOff, color: C.muted)),
  );
}

/* ================================================================ banners */

class _Banners extends StatelessWidget {
  const _Banners(this.d);
  final Map<String, dynamic> d;

  @override
  Widget build(BuildContext context) {
    final temas = _l(d['temas']);
    final normales = temas.where((t) => t['pais'] != true).toList();
    final pais = temas.where((t) => t['pais'] == true).toList();
    final lado = _lado(context);
    // Alto de cada tarjeta según su ancho: portada 1200×630 y los dos banners, sin deformar ni dejar huecos
    Widget rejilla(List<Map<String, dynamic>> l) => SliverLayoutBuilder(
      builder: (context, c) {
        final w = c.crossAxisExtent;
        final cols = math.max(1, ((w + 12) / (560 + 12)).ceil());
        final tw = (w - (cols - 1) * 12) / cols;
        final dentro = tw - 20;
        final alto = tw * 630 / 1200 + dentro * 120 / 936 + dentro / 2 * 60 / 468 + 12 + 10 + 48;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisExtent: alto, crossAxisSpacing: 12, mainAxisSpacing: 12),
          itemCount: l.length,
          itemBuilder: (_, i) => _Tema(l[i]),
        );
      },
    );
    return CustomScrollView(
      slivers: [
        SliverPadding(padding: EdgeInsets.fromLTRB(lado, 8, lado, 12), sliver: SliverToBoxAdapter(child: _Lead('${d['texto'] ?? ''}'))),
        SliverPadding(padding: EdgeInsets.symmetric(horizontal: lado), sliver: rejilla(normales)),
        if (pais.isNotEmpty) ...[
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: lado),
            sliver: SliverList.list(children: const [SectionTitle('Fiestas de tu país'), _Lead('La portada y los banners de las fiestas de tu país, con los colores de su bandera.'), SizedBox(height: 10)]),
          ),
          SliverPadding(padding: EdgeInsets.symmetric(horizontal: lado), sliver: rejilla(pais)),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 28)),
      ],
    );
  }
}

class _Tema extends StatelessWidget {
  const _Tema(this.t);
  final Map<String, dynamic> t;

  @override
  Widget build(BuildContext context) {
    final imgs = _l(t['imagenes']);
    final portada = imgs.where((i) => i['tipo'] == 'portada').firstOrNull;
    final bans = imgs.where((i) => i['tipo'] != 'portada').toList();
    Widget pieza(Map<String, dynamic> i, {BoxFit fit = BoxFit.contain}) {
      final w = (i['w'] as num?)?.toDouble() ?? 936, h = (i['h'] as num?)?.toDouble() ?? 120;
      return InkWell(
        onTap: () => _verImagen(context, '${i['url']}', '${t['nombre']} · ${i['nombre']}'),
        child: AspectRatio(aspectRatio: w / h, child: _Red('${i['url']}', fit: fit)),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: t['ahora'] == true ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: C.pink, width: 1.4)) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (portada != null) Expanded(child: InkWell(onTap: () => _verImagen(context, '${portada['url']}', '${t['nombre']} · Portada'), child: _Red('${portada['url']}', fit: BoxFit.cover))),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
            child: Column(children: [for (final b in bans) Padding(padding: const EdgeInsets.only(bottom: 6), child: b['tipo'] == '468x60' ? FractionallySizedBox(widthFactor: .5, alignment: Alignment.centerLeft, child: pieza(b)) : pieza(b))]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
            child: Row(
              children: [
                Expanded(child: Text('${t['nombre']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5))),
                if (t['ahora'] == true) const Kicker('Ahora'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ================================================================ emojis */

class _Buscador extends StatelessWidget {
  const _Buscador({required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => TextField(
    onChanged: onChanged,
    decoration: InputDecoration(hintText: hint, prefixIcon: const Icon(LucideIcons.search, size: 18), isDense: true),
  );
}

String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), ' ').trim();

/// Rejilla perezosa de emojis (miles): cada uno con su imagen y su nombre.
SliverGrid _rejillaEmojis(List<Widget Function(BuildContext)> items) => SliverGrid.builder(
  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 92, mainAxisExtent: 92, crossAxisSpacing: 6, mainAxisSpacing: 6),
  itemCount: items.length,
  itemBuilder: (context, i) => items[i](context),
);

class _EmojiTile extends StatelessWidget {
  const _EmojiTile({required this.imagen, required this.nombre, required this.onTap});
  final Widget imagen;
  final String nombre;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: C.card,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: C.line)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Tooltip(
        message: nombre,
        waitDuration: const Duration(milliseconds: 600),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
          child: Column(
            children: [
              SizedBox(width: 44, height: 44, child: imagen),
              const Spacer(),
              Text(nombre, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: C.muted)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Emojis del Discord y dibujos de la economía.
class _Emojis extends StatefulWidget {
  const _Emojis(this.d, {this.pixel = false});
  final Map<String, dynamic> d;
  final bool pixel;
  @override
  State<_Emojis> createState() => _EmojisState();
}

class _EmojisState extends State<_Emojis> {
  String q = '';
  late final todos = _l(widget.d['emojis']);

  @override
  Widget build(BuildContext context) {
    final lado = _lado(context);
    final n = _norm(q);
    final l = n.isEmpty ? todos : todos.where((e) => _norm('${e['nombre']}').contains(n)).toList();
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(lado, 8, lado, 12),
          sliver: SliverList.list(children: [
            _Lead('${widget.d['texto'] ?? ''}'),
            const SizedBox(height: 10),
            _Buscador(hint: 'Buscar entre ${_num(todos.length)}', onChanged: (v) => setState(() => q = v)),
          ]),
        ),
        if (todos.isEmpty)
          const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(28), child: Text('Ahora mismo no se pueden cargar. Prueba en un rato.', textAlign: TextAlign.center, style: TextStyle(color: C.muted))))
        else if (l.isEmpty)
          const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(28), child: Text('No hay ninguno con ese nombre.', textAlign: TextAlign.center, style: TextStyle(color: C.muted))))
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(lado, 0, lado, 28),
            sliver: _rejillaEmojis([for (final e in l) (ctx) => _tileDiscord(ctx, e, pixel: widget.pixel)]),
          ),
      ],
    );
  }
}

Widget _tileDiscord(BuildContext context, Map<String, dynamic> e, {bool pixel = false}) => _EmojiTile(
  imagen: _Red('${e['url']}', pixel: pixel),
  nombre: '${e['nombre']}',
  onTap: () => _verImagen(context, '${e['grande'] ?? e['url']}', '${e['nombre']}', pixel: pixel, nombreCopiar: '${e['n']}'),
);

/// Emojis del bot: un juego por temporada (los que no están en Discord se dibujan aquí), con color fijo y otros.
class _EmojisBot extends StatefulWidget {
  const _EmojisBot(this.d);
  final Map<String, dynamic> d;
  @override
  State<_EmojisBot> createState() => _EmojisBotState();
}

class _EmojisBotState extends State<_EmojisBot> {
  String q = '';
  late final sets = _l(widget.d['sets']);
  late final sprite = _m(widget.d['sprite']).map((k, v) => MapEntry(k, '$v'));
  late final nombresSprite = sprite.keys.toList()..sort();
  late int elegido = math.max(0, sets.indexWhere((s) => s['ahora'] == true));

  @override
  Widget build(BuildContext context) {
    final lado = _lado(context);
    final n = _norm(q);
    final set = sets.isEmpty ? <String, dynamic>{} : sets[elegido];
    final cols = (set['colores'] as List? ?? []).map(_hex).toList();
    final items = <Widget Function(BuildContext)>[];
    if (set['dibujo'] == true) {
      for (final i in nombresSprite) {
        if (n.isNotEmpty && !_norm(i).contains(n)) continue;
        items.add((ctx) => _EmojiTile(
          imagen: CustomPaint(painter: _EmojiPintor(sprite[i]!, cols, '${set['k']}')),
          nombre: i.replaceAll('_', ' '),
          onTap: () => _verDibujo(ctx, sprite[i]!, cols, '${set['k']}', 'ci_${i}_${set['k']}'),
        ));
      }
    } else {
      for (final e in _l(set['emojis'])) {
        if (n.isNotEmpty && !_norm('${e['nombre']}').contains(n)) continue;
        items.add((ctx) => _tileDiscord(ctx, e));
      }
    }
    final fijos = _l(widget.d['fijos']).where((e) => n.isEmpty || _norm('${e['nombre']}').contains(n)).toList();
    final otros = _l(widget.d['otros']).where((e) => n.isEmpty || _norm('${e['nombre']}').contains(n)).toList();
    final normales = [for (var i = 0; i < sets.length; i++) if (sets[i]['pais'] != true) i];
    final pais = [for (var i = 0; i < sets.length; i++) if (sets[i]['pais'] == true) i];

    Widget punto(int i) {
      final s = sets[i];
      final c = (s['colores'] as List? ?? []).map(_hex).toList();
      final sel = i == elegido;
      return Tooltip(
        message: '${s['nombre']}',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => setState(() => elegido = i),
          child: Container(
            width: 34,
            height: 34,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: sel ? C.text : Colors.transparent, width: 2)),
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: c.length >= 2 ? LinearGradient(colors: c, begin: Alignment.topLeft, end: Alignment.bottomRight) : null),
            ),
          ),
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(lado, 8, lado, 12),
          sliver: SliverList.list(children: [
            _Lead('${widget.d['texto'] ?? ''}'),
            const SizedBox(height: 12),
            if (sets.isNotEmpty) ...[
              Row(
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(shape: BoxShape.circle, gradient: cols.length >= 2 ? LinearGradient(colors: cols) : null),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text('${set['nombre']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                  if (set['ahora'] == true) const Kicker('Ahora'),
                ],
              ),
              const SizedBox(height: 10),
              const Text('Temporadas y fiestas', style: TextStyle(color: C.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(spacing: 4, runSpacing: 4, children: [for (final i in normales) punto(i)]),
              if (pais.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text('Fiestas de tu país', style: TextStyle(color: C.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(spacing: 4, runSpacing: 4, children: [for (final i in pais) punto(i)]),
              ],
              const SizedBox(height: 12),
            ],
            _Buscador(hint: 'Buscar un icono', onChanged: (v) => setState(() => q = v)),
          ]),
        ),
        if (sets.isEmpty)
          const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(28), child: Text('Ahora mismo no se pueden cargar los emojis. Prueba en un rato.', textAlign: TextAlign.center, style: TextStyle(color: C.muted))))
        else
          SliverPadding(padding: EdgeInsets.symmetric(horizontal: lado), sliver: _rejillaEmojis(items)),
        if (fijos.isNotEmpty) ...[
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: lado),
            sliver: SliverList.list(children: const [
              SectionTitle('Con color fijo'),
              _Lead('Correcto, error, aviso y medallas: el color dice lo que significan, así que no cambian.'),
              SizedBox(height: 10),
            ]),
          ),
          SliverPadding(padding: EdgeInsets.symmetric(horizontal: lado), sliver: _rejillaEmojis([for (final e in fijos) (ctx) => _tileDiscord(ctx, e)])),
        ],
        if (otros.isNotEmpty) ...[
          SliverPadding(padding: EdgeInsets.symmetric(horizontal: lado), sliver: const SliverToBoxAdapter(child: SectionTitle('Otros'))),
          SliverPadding(padding: EdgeInsets.symmetric(horizontal: lado), sliver: _rejillaEmojis([for (final e in otros) (ctx) => _tileDiscord(ctx, e)])),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 28)),
      ],
    );
  }
}

/* ================================================================ iconos de la web */

class _Iconos extends StatefulWidget {
  const _Iconos(this.d);
  final Map<String, dynamic> d;
  @override
  State<_Iconos> createState() => _IconosState();
}

class _IconosState extends State<_Iconos> {
  String q = '';
  bool temporada = false;
  late final todos = _l(widget.d['iconos']);

  @override
  Widget build(BuildContext context) {
    final lado = _lado(context);
    final n = _norm(q);
    final l = n.isEmpty ? todos : todos.where((e) => _norm('${e['n']}').contains(n)).toList();
    final color = temporada ? C.pink : C.text;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(lado, 8, lado, 12),
          sliver: SliverList.list(children: [
            _Lead('${widget.d['texto'] ?? ''}'),
            const SizedBox(height: 10),
            _Buscador(hint: 'Buscar entre ${todos.length} iconos', onChanged: (v) => setState(() => q = v)),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [ButtonSegment(value: false, label: Text('Blanco')), ButtonSegment(value: true, label: Text('Temporada'))],
                selected: {temporada},
                onSelectionChanged: (s) => setState(() => temporada = s.first),
              ),
            ),
          ]),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(lado, 0, lado, 28),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 110, mainAxisExtent: 92, crossAxisSpacing: 6, mainAxisSpacing: 6),
            itemCount: l.length,
            itemBuilder: (context, i) {
              final ic = l[i];
              final nombre = '${ic['n']}';
              return Material(
                color: C.card,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: C.line)),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _copiar(context, nombre, 'Copiado el nombre «$nombre»'),
                  onLongPress: () => _copiar(
                    context,
                    '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${ic['svg']}</svg>',
                    'Copiado el dibujo de «$nombre» en SVG',
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                    child: Column(
                      children: [
                        SizedBox(width: 28, height: 28, child: CustomPaint(painter: _IconoPintor('${ic['svg']}', color))),
                        const Spacer(),
                        Text(nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: C.muted)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/* ================================================================ visor y guardar */

void _verImagen(BuildContext context, String url, String nombre, {bool pixel = false, String? nombreCopiar}) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => _Visor(nombre: nombre, url: url, pixel: pixel, nombreCopiar: nombreCopiar)),
);

void _verDibujo(BuildContext context, String icono, List<Color> cols, String set, String nombre) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => _Visor(nombre: nombre, dibujo: _EmojiPintor(icono, cols, set), nombreCopiar: nombre)),
);

class _Visor extends StatefulWidget {
  const _Visor({required this.nombre, this.url, this.dibujo, this.pixel = false, this.nombreCopiar});
  final String nombre;
  final String? url;
  final _EmojiPintor? dibujo;
  final bool pixel;
  final String? nombreCopiar;
  @override
  State<_Visor> createState() => _VisorState();
}

class _VisorState extends State<_Visor> {
  bool guardando = false;
  bool get movil => Platform.isAndroid || Platform.isIOS;

  Future<void> guardar() async {
    setState(() => guardando = true);
    try {
      Uint8List bytes;
      String archivo;
      if (widget.dibujo != null) {
        bytes = await widget.dibujo!.png(128);
        archivo = '${widget.nombre}.png';
      } else {
        final u = Uri.parse(widget.url!);
        final r = await http.get(u).timeout(const Duration(seconds: 30));
        if (r.statusCode != 200) throw Exception();
        bytes = r.bodyBytes;
        archivo = u.pathSegments.isEmpty ? 'imagen.png' : u.pathSegments.last;
        // Emojis de Discord: el archivo es el número; mejor con su nombre
        if (u.host.contains('discordapp') && widget.nombreCopiar != null) archivo = '${widget.nombreCopiar}.${archivo.split('.').last}';
      }
      archivo = archivo.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      if (movil) {
        // En el móvil se abre con el visor del sistema, que deja guardarla en la galería o compartirla
        final dir = await Directory.systemTemp.createTemp('cinammon-recursos');
        final f = File('${dir.path}/$archivo');
        await f.writeAsBytes(bytes);
        final r = await OpenFilex.open(f.path);
        if (r.type != ResultType.done && mounted) toast(context, 'No hay ninguna app para abrir la imagen. Copia el enlace.');
      } else {
        final home = Platform.environment[Platform.isWindows ? 'USERPROFILE' : 'HOME'] ?? '';
        var dir = Directory('$home${Platform.pathSeparator}Downloads');
        if (!await dir.exists()) dir = await Directory.systemTemp.createTemp('cinammon-recursos');
        var f = File('${dir.path}${Platform.pathSeparator}$archivo');
        var n = 1;
        final punto = archivo.lastIndexOf('.');
        while (await f.exists()) {
          final base = punto > 0 ? archivo.substring(0, punto) : archivo;
          final ext = punto > 0 ? archivo.substring(punto) : '';
          f = File('${dir.path}${Platform.pathSeparator}$base (${n++})$ext');
        }
        await f.writeAsBytes(bytes);
        if (mounted) toast(context, 'Guardada en ${dir.path.endsWith('Downloads') ? 'Descargas' : dir.path}');
      }
    } catch (_) {
      if (mounted) toast(context, 'No se ha podido guardar. Prueba otra vez.');
    } finally {
      if (mounted) setState(() => guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(backgroundColor: Colors.black, title: Text(widget.nombre, maxLines: 1, overflow: TextOverflow.ellipsis)),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 8,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: widget.dibujo != null
                      ? AspectRatio(aspectRatio: 1, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 360), child: CustomPaint(painter: widget.dibujo)))
                      : widget.pixel
                      // Dibujos en píxel y emojis pequeños: más grandes y sin suavizar
                      ? ConstrainedBox(constraints: const BoxConstraints(maxWidth: 360, maxHeight: 360), child: SizedBox.expand(child: _Red(widget.url!, pixel: true)))
                      : _Red(widget.url!),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: guardando ? null : guardar,
                  icon: guardando ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Icon(movil ? LucideIcons.share : LucideIcons.download, size: 18),
                  label: Text(movil ? 'Guardar o compartir' : 'Guardar'),
                ),
                if (widget.nombreCopiar != null)
                  OutlinedButton.icon(
                    onPressed: () => _copiar(context, widget.nombreCopiar!, 'Copiado «${widget.nombreCopiar}»'),
                    icon: const Icon(LucideIcons.copy, size: 18),
                    label: const Text('Copiar el nombre'),
                  ),
                if (widget.url != null)
                  OutlinedButton.icon(
                    onPressed: () => _copiar(context, widget.url!, 'Enlace copiado'),
                    icon: const Icon(LucideIcons.link, size: 18),
                    label: const Text('Copiar el enlace'),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/* ================================================================ dibujo de iconos (SVG de línea) */

/// Lee los trazos de un icono de línea de 24×24 (path, circle, rect, line, polyline, polygon, ellipse) y
/// los convierte en un Path. Sin paquetes: los iconos de la web y los de los emojis son así de sencillos.
class _Svg {
  static final _cache = <String, List<(Path, bool)>>{};
  static final _el = RegExp(r'<(path|circle|rect|line|polyline|polygon|ellipse)\b([^>]*)>');
  static final _at = RegExp(r'([a-zA-Z][a-zA-Z0-9-]*)="([^"]*)"');

  /// Lista de (trazo, relleno) — relleno solo si el elemento lleva fill que no sea none.
  static List<(Path, bool)> parse(String svg) => _cache.putIfAbsent(svg, () {
    final out = <(Path, bool)>[];
    for (final m in _el.allMatches(svg)) {
      final a = <String, String>{for (final x in _at.allMatches(m.group(2)!)) x.group(1)!: x.group(2)!};
      double n(String k, [double d = 0]) => double.tryParse(a[k] ?? '') ?? d;
      final p = Path();
      switch (m.group(1)) {
        case 'path':
          _pathData(p, a['d'] ?? '');
        case 'circle':
          p.addOval(Rect.fromCircle(center: Offset(n('cx'), n('cy')), radius: n('r')));
        case 'ellipse':
          p.addOval(Rect.fromCenter(center: Offset(n('cx'), n('cy')), width: n('rx') * 2, height: n('ry') * 2));
        case 'rect':
          final rx = a.containsKey('rx') ? n('rx') : n('ry');
          final ry = a.containsKey('ry') ? n('ry') : rx;
          p.addRRect(RRect.fromRectXY(Rect.fromLTWH(n('x'), n('y'), n('width'), n('height')), rx, ry));
        case 'line':
          p
            ..moveTo(n('x1'), n('y1'))
            ..lineTo(n('x2'), n('y2'));
        case 'polyline' || 'polygon':
          final v = RegExp(r'-?(?:\d*\.\d+|\d+)(?:[eE][-+]?\d+)?').allMatches(a['points'] ?? '').map((x) => double.parse(x.group(0)!)).toList();
          for (var i = 0; i + 1 < v.length; i += 2) {
            i == 0 ? p.moveTo(v[i], v[i + 1]) : p.lineTo(v[i], v[i + 1]);
          }
          if (m.group(1) == 'polygon') p.close();
      }
      final fill = a['fill'];
      out.add((p, fill != null && fill != 'none'));
    }
    return out;
  });

  /// Datos de un `<path d="…">` con todas sus órdenes (también relativas y arcos).
  static void _pathData(Path p, String d) {
    var i = 0;
    String? cmd;
    var cx = 0.0, cy = 0.0, sx = 0.0, sy = 0.0;
    double? qx, qy; // último punto de control (para S y T)
    String prev = '';

    void sep() {
      while (i < d.length && (d[i] == ' ' || d[i] == ',' || d[i] == '\n' || d[i] == '\t' || d[i] == '\r')) {
        i++;
      }
    }

    bool hayNum() {
      sep();
      if (i >= d.length) return false;
      final c = d.codeUnitAt(i);
      return (c >= 48 && c <= 57) || c == 45 || c == 43 || c == 46;
    }

    double num() {
      sep();
      final s = i;
      if (i < d.length && (d[i] == '-' || d[i] == '+')) i++;
      var punto = false;
      while (i < d.length) {
        final c = d[i];
        if (c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57) {
          i++;
        } else if (c == '.' && !punto) {
          punto = true;
          i++;
        } else if ((c == 'e' || c == 'E') && i + 1 < d.length) {
          i++;
          if (d[i] == '-' || d[i] == '+') i++;
        } else {
          break;
        }
      }
      return double.tryParse(d.substring(s, i)) ?? 0;
    }

    bool flag() {
      sep();
      final c = i < d.length ? d[i] : '0';
      i++;
      return c == '1';
    }

    while (true) {
      sep();
      if (i >= d.length) break;
      final c = d[i];
      if (RegExp(r'[MmLlHhVvCcSsQqTtAaZz]').hasMatch(c)) {
        cmd = c;
        i++;
      } else if (cmd == null) {
        i++;
        continue;
      }
      final rel = cmd.toLowerCase() == cmd && cmd != 'z';
      final up = cmd.toUpperCase();
      double ox() => rel ? cx : 0;
      double oy() => rel ? cy : 0;
      switch (up) {
        case 'Z':
          p.close();
          cx = sx;
          cy = sy;
          qx = qy = null;
          prev = 'Z';
          continue;
        case 'M':
          if (!hayNum()) continue;
          cx = ox() + num();
          cy = oy() + num();
          p.moveTo(cx, cy);
          sx = cx;
          sy = cy;
          cmd = rel ? 'l' : 'L'; // los números que siguen son líneas
          qx = qy = null;
        case 'L':
          if (!hayNum()) continue;
          cx = ox() + num();
          cy = oy() + num();
          p.lineTo(cx, cy);
          qx = qy = null;
        case 'H':
          if (!hayNum()) continue;
          cx = (rel ? cx : 0) + num();
          p.lineTo(cx, cy);
          qx = qy = null;
        case 'V':
          if (!hayNum()) continue;
          cy = (rel ? cy : 0) + num();
          p.lineTo(cx, cy);
          qx = qy = null;
        case 'C':
          if (!hayNum()) continue;
          final x1 = ox() + num(), y1 = oy() + num(), x2 = ox() + num(), y2 = oy() + num(), x = ox() + num(), y = oy() + num();
          p.cubicTo(x1, y1, x2, y2, x, y);
          qx = x2;
          qy = y2;
          cx = x;
          cy = y;
        case 'S':
          if (!hayNum()) continue;
          final x1 = (prev == 'C' || prev == 'S') && qx != null ? 2 * cx - qx : cx;
          final y1 = (prev == 'C' || prev == 'S') && qy != null ? 2 * cy - qy : cy;
          final x2 = ox() + num(), y2 = oy() + num(), x = ox() + num(), y = oy() + num();
          p.cubicTo(x1, y1, x2, y2, x, y);
          qx = x2;
          qy = y2;
          cx = x;
          cy = y;
        case 'Q':
          if (!hayNum()) continue;
          final x1 = ox() + num(), y1 = oy() + num(), x = ox() + num(), y = oy() + num();
          p.quadraticBezierTo(x1, y1, x, y);
          qx = x1;
          qy = y1;
          cx = x;
          cy = y;
        case 'T':
          if (!hayNum()) continue;
          final x1 = (prev == 'Q' || prev == 'T') && qx != null ? 2 * cx - qx : cx;
          final y1 = (prev == 'Q' || prev == 'T') && qy != null ? 2 * cy - qy : cy;
          final x = ox() + num(), y = oy() + num();
          p.quadraticBezierTo(x1, y1, x, y);
          qx = x1;
          qy = y1;
          cx = x;
          cy = y;
        case 'A':
          if (!hayNum()) continue;
          final rx = num(), ry = num(), rot = num();
          final large = flag(), sweep = flag();
          final x = ox() + num(), y = oy() + num();
          if (rx == 0 || ry == 0) {
            p.lineTo(x, y);
          } else {
            p.arcToPoint(Offset(x, y), radius: Radius.elliptical(rx.abs(), ry.abs()), rotation: rot, largeArc: large, clockwise: sweep);
          }
          cx = x;
          cy = y;
          qx = qy = null;
      }
      prev = up;
    }
  }
}

/// Icono de línea de 24×24 pintado al tamaño del hueco.
class _IconoPintor extends CustomPainter {
  _IconoPintor(this.svg, this.color);
  final String svg;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) / 24;
    canvas.save();
    canvas.translate((size.width - 24 * s) / 2, (size.height - 24 * s) / 2);
    canvas.scale(s);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    for (final (p, _) in _Svg.parse(svg)) {
      canvas.drawPath(p, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IconoPintor old) => old.svg != svg || old.color != color;
}

/// Emoji del bot como lo dibuja emoji.js (y la web): cuadrado redondeado con el degradado de la temporada, brillo
/// arriba e icono blanco; en Invierno y Navidad, nieve encima y en Navidad además un gorro.
class _EmojiPintor extends CustomPainter {
  _EmojiPintor(this.icono, this.cols, this.set);
  final String icono;
  final List<Color> cols;
  final String set;

  static final _nieve = () {
    final p = Path();
    _Svg._pathData(p, 'M4.6 26 A30 30 0 0 1 34 3 H94 A30 30 0 0 1 123.4 26 C121 31 113 31 110 26 C106 21 99 30 92 27 C86 24 82 22 76 26 C70 30 64 32 60 26 C56 20 50 22 46 27 C41 33 33 31 30 25 C27 20 20 23 16 27 C12 31 6 30 4.6 26 Z');
    p
      ..addOval(Rect.fromCircle(center: const Offset(30.5, 31), radius: 3.4))
      ..addOval(Rect.fromCircle(center: const Offset(76, 31.5), radius: 2.8))
      ..addOval(Rect.fromCircle(center: const Offset(110.5, 31), radius: 3));
    return p;
  }();

  static Path _d(String d) {
    final p = Path();
    _Svg._pathData(p, d);
    return p;
  }

  static final _gorro1 = _d('M-17 0 C-14 -16 -4 -30 12 -30 C22 -30 28 -24 30 -12 C24 -18 18 -20 12 -18 C16 -12 17 -6 17 0 Z');
  static final _gorro2 = _d('M2 0 C4 -10 8 -18 12 -18 C16 -12 17 -6 17 0 Z');
  static final _brillo = _d('M4 70V34A30 30 0 0 1 34 4H94A30 30 0 0 1 124 34V70Z');

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) / 128;
    canvas.save();
    canvas.translate((size.width - 128 * s) / 2, (size.height - 128 * s) / 2);
    canvas.scale(s);
    final a = cols.isNotEmpty ? cols[0] : C.pink, b = cols.length > 1 ? cols[1] : C.purple;
    canvas.drawRRect(
      RRect.fromRectXY(const Rect.fromLTWH(4, 4, 120, 120), 30, 30),
      Paint()..shader = ui.Gradient.linear(const Offset(4, 4), const Offset(124, 124), [a, b]),
    );
    canvas.drawPath(_brillo, Paint()..shader = ui.Gradient.linear(const Offset(0, 4), const Offset(0, 70), [Colors.white.withValues(alpha: .22), Colors.white.withValues(alpha: 0)]));
    canvas.save();
    canvas.translate(24, 24);
    canvas.scale(10 / 3);
    final linea = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final (p, _) in _Svg.parse(icono)) {
      canvas.drawPath(p, linea);
    }
    canvas.restore();
    if (set == 'winter' || set == 'christmas') {
      canvas.save();
      canvas.translate(0, 2.2);
      canvas.drawPath(_nieve, Paint()..color = const Color(0xFFCFE3FF));
      canvas.restore();
      canvas.drawPath(_nieve, Paint()..color = Colors.white);
      if (set == 'christmas') {
        canvas.save();
        canvas.translate(24, 30);
        canvas.rotate(-22 * math.pi / 180);
        canvas.scale(.8);
        final borde = Paint()
          ..color = const Color(0xFF5A0610)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeJoin = StrokeJoin.round;
        final cinta = RRect.fromRectXY(const Rect.fromLTWH(-21, -4, 42, 11), 5.5, 5.5);
        final pompon = Rect.fromCircle(center: const Offset(31, -11), radius: 6.5);
        // paint-order: stroke → primero el borde y luego el relleno
        canvas.drawPath(_gorro1, borde);
        canvas.drawPath(_gorro1, Paint()..color = const Color(0xFFE4202F));
        canvas.drawPath(_gorro2, Paint()..color = const Color(0xFFB3121F));
        canvas.drawRRect(cinta, borde);
        canvas.drawRRect(cinta, Paint()..color = Colors.white);
        canvas.drawOval(pompon, borde);
        canvas.drawOval(pompon, Paint()..color = Colors.white);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  /// PNG del emoji al tamaño pedido (para guardarlo como los de Discord).
  Future<Uint8List> png(int px) async {
    final rec = ui.PictureRecorder();
    paint(Canvas(rec), Size(px.toDouble(), px.toDouble()));
    final img = await rec.endRecording().toImage(px, px);
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    return b!.buffer.asUint8List();
  }

  @override
  bool shouldRepaint(_EmojiPintor old) => old.icono != icono || old.set != set || old.cols != cols;
}
