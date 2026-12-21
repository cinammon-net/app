import 'dart:async';

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../ui.dart';
import 'ajustes.dart';
import 'tiendas_extra.dart';
import '../i18n.dart';
import '../nieve.dart';

/// minecraft.cinammon.net en la app (2026-12-17): portada (estado, dirección, novedades, Crónicas, minijuegos,
/// parejas, cómo entrar, rangos), Mi cuenta (código, portal del amanecer, panel del jugador) y La Obra.
/// Datos: /api/app/v1/minecraft (AppMinecraftController en el panel). Mientras la web esté oculta solo la ve el Owner.

List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};
int _n(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

Color _hex(dynamic s, [Color fallback = C.muted]) {
  final h = '$s'.replaceFirst('#', '');
  final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
  return v == null ? fallback : Color(v);
}

String _num(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}$b';
}

const _meses = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];

String _fecha(String? iso, {bool hora = true}) {
  final t = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  if (t == null) return '';
  return '${t.day} de ${_meses[t.month - 1]}${hora ? ', ${t.hour}:${t.minute.toString().padLeft(2, '0')}' : ' de ${t.year}'}';
}

IconData _icon(String? n) => switch (n) {
  'shield' => LucideIcons.shield,
  'swords' => LucideIcons.swords,
  'flame' => LucideIcons.flame,
  'trending-up' => LucideIcons.trendingUp,
  'box' => LucideIcons.box,
  'users' => LucideIcons.users,
  'music' => LucideIcons.music,
  'clock' => LucideIcons.clock,
  'flag' => LucideIcons.flag,
  'search' => LucideIcons.search,
  'eye-off' => LucideIcons.eyeOff,
  'palette' => LucideIcons.palette,
  'sparkles' => LucideIcons.sparkles,
  'sprout' => LucideIcons.sprout,
  'leaf' => LucideIcons.leaf,
  'hourglass' => LucideIcons.hourglass,
  'heart' => LucideIcons.heart,
  'megaphone' => LucideIcons.megaphone,
  'calendar' => LucideIcons.calendar,
  'map' => LucideIcons.map,
  'lock' => LucideIcons.lock,
  'gem' => LucideIcons.gem,
  'trophy' => LucideIcons.trophy,
  'server' => LucideIcons.server,
  'layers' => LucideIcons.layers,
  _ => LucideIcons.gamepad2,
};

void _ir(BuildContext context, Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

void _copiar(BuildContext context, String text, [String? msg]) {
  Clipboard.setData(ClipboardData(text: text));
  toast(context, msg ?? 'Copiado: $text');
}

/// Abre la app de Minecraft (no es una web): enlace minecraft://
Future<void> _abrirMinecraft(BuildContext context, String url) async {
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication).catchError((_) => false);
  if (!ok && context.mounted) toast(context, 'No se ha podido abrir Minecraft. Añádelo a mano con la dirección y el puerto.');
}

/// Foto con su proporción (las capturas son 1600×1000); al tocarla se ve en grande.
class _Foto extends StatelessWidget {
  const _Foto(this.url, {this.ratio = 1.6, this.radius = 12});
  final String url;
  final double ratio, radius;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: AspectRatio(
      aspectRatio: ratio,
      child: InkWell(
        onTap: () => showDialog(
          context: context,
          builder: (c) => Dialog(
            backgroundColor: Colors.black,
            insetPadding: const EdgeInsets.all(12),
            child: Stack(children: [
              InteractiveViewer(child: Image.network(url, fit: BoxFit.contain)),
              Positioned(right: 4, top: 4, child: IconButton(onPressed: () => Navigator.pop(c), icon: const Icon(LucideIcons.x))),
            ]),
          ),
        ),
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(color: C.card, child: const Icon(LucideIcons.imageOff, color: C.muted)),
        ),
      ),
    ),
  );
}

class _Punto extends StatelessWidget {
  const _Punto(this.on);
  final bool on;
  static const double size = 10;
  @override
  Widget build(BuildContext context) {
    final c = on ? C.green : C.muted;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle, boxShadow: on ? [BoxShadow(color: c.withValues(alpha: .55), blurRadius: size)] : null),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.color);
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: BorderRadius.circular(999), border: Border.all(color: color.withValues(alpha: .5))),
    child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12.5)),
  );
}

class _Barra extends StatelessWidget {
  const _Barra(this.value, {this.color, this.height = 8});
  final double value;
  final Color? color;
  final double height;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(99),
    child: LinearProgressIndicator(value: value.clamp(0, 1).toDouble(), minHeight: height, color: color ?? C.pink, backgroundColor: C.line),
  );
}

/// Rejilla que se adapta: una columna en el móvil y varias en pantallas anchas.
class _Rejilla extends StatelessWidget {
  const _Rejilla({required this.children, this.min = 300, this.gap = 10});
  final List<Widget> children;
  final double min, gap;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
    final cols = (c.maxWidth / min).floor().clamp(1, 4);
    final w = (c.maxWidth - gap * (cols - 1)) / cols;
    return Wrap(spacing: gap, runSpacing: gap, children: [for (final ch in children) SizedBox(width: w, child: ch)]);
  });
}

/// Ancho máximo cómodo en ordenador.
Widget _ancho(Widget child) => Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100), child: child));

class _Oculto extends StatelessWidget {
  const _Oculto(this.d);
  final Map<String, dynamic> d;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const SizedBox(height: 40),
      const Center(child: IconTile(LucideIcons.pickaxe, size: 64)),
      const SizedBox(height: 18),
      Text('${d['title'] ?? 'Muy pronto'}'.toUpperCase(), textAlign: TextAlign.center, style: orbitron(size: 24, weight: 800)),
      const SizedBox(height: 10),
      Text('${d['text'] ?? ''}', textAlign: TextAlign.center, style: const TextStyle(color: C.muted, height: 1.5)),
    ],
  );
}

/* ================================================================ portada */

class MinecraftScreen extends StatelessWidget {
  const MinecraftScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Minecraft'),
      actions: [
        IconButton(tooltip: tr('Mi cuenta'), onPressed: () => _ir(context, const MinecraftCuentaScreen()), icon: const Icon(LucideIcons.circleUser)),
      ],
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/minecraft'),
      builder: (context, d, reload) {
        if (d['hidden'] == true) return _Oculto(d);
        final st = _m(d['status']);
        final cr = _m(d['cronicas']);
        final games = _m(d['games']);
        final par = _m(d['parejas']);
        final obra = _m(d['obra']);
        final links = _m(d['links']);
        final news = _l(d['news']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            _ancho(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              PageHead(kicker: 'Minecraft de Cinammon', icon: LucideIcons.pickaxe, title: 'Crónicas de Cinammon', sub: '${cr['chapter_label'] ?? ''} · Java y Bedrock'),
              const SizedBox(height: 6),
              _Direccion(d),
              const SectionTitle('Servidores'),
              _Rejilla(min: 320, children: [for (final s in _l(st['servers'])) _ServidorCard(s)]),
              const SizedBox(height: 10),
              Box(
                onTap: () => _ir(context, const MinecraftCuentaScreen()),
                child: const Row(children: [
                  IconTile(LucideIcons.circleUser, color: C.cyan),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Mi cuenta de Minecraft', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                      Text('Tu código para entrar, el portal y tu panel de jugador', style: TextStyle(color: C.muted, fontSize: 12.5)),
                    ]),
                  ),
                  Icon(LucideIcons.chevronRight, color: C.muted),
                ]),
              ),
              const SizedBox(height: 8),
              Box(
                onTap: () => _ir(context, const MinecraftTiendaScreen()),
                child: const Row(children: [
                  IconTile(LucideIcons.shoppingBag, color: C.amber),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Tienda de Minecraft', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                      Text('Rangos, sombreros, estelas, mascotas y cajas misteriosas', style: TextStyle(color: C.muted, fontSize: 12.5)),
                    ]),
                  ),
                  Icon(LucideIcons.chevronRight, color: C.muted),
                ]),
              ),
              const SectionTitle('Últimas novedades'),
              if (news.isEmpty)
                Box(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Aún no hay novedades publicadas', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    const Text('Las actualizaciones del servidor saldrán aquí, en el juego y en el canal de Minecraft del Discord.', style: TextStyle(color: C.muted)),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(onPressed: () => openUrl(context, '${links['discord']}'), icon: const Icon(LucideIcons.messageCircle), label: const Text('Ir al Discord')),
                  ]),
                )
              else
                _Rejilla(min: 340, children: [for (final n in news) _Noticia(n)]),
              const SectionTitle('Las Estaciones Rotas'),
              Text('${cr['intro'] ?? ''}', style: const TextStyle(color: C.muted, height: 1.45)),
              const SizedBox(height: 12),
              for (final r in _l(cr['rows'])) ...[_FilaFoto(image: '${r['image']}', kicker: '${r['kicker']}', title: '${r['title']}', text: '${r['text'] ?? ''}', points: [for (final p in (r['points'] as List? ?? [])) (LucideIcons.check, '$p')]), const SizedBox(height: 12)],
              const SectionTitle('5 clases, una por estación'),
              const Text('Cada clase tiene su arma y su habilidad especial, que se usa con la tecla F.', style: TextStyle(color: C.muted)),
              const SizedBox(height: 10),
              if (cr['classes_image'] != null) ...[_Foto('${cr['classes_image']}'), const SizedBox(height: 10)],
              _Rejilla(min: 260, gap: 8, children: [
                for (final c in _l(cr['classes']))
                  Box(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      IconTile(_icon('${c['icon']}'), color: _hex(c['color']), size: 38),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${c['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${c['kit']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                        ]),
                      ),
                      _Pill('${c['season']}', _hex(c['color'])),
                    ]),
                  ),
              ]),
              const SectionTitle('Un capítulo nuevo con cada estación'),
              _Rejilla(min: 230, gap: 8, children: [
                for (final ch in _l(cr['chapters']))
                  Opacity(
                    opacity: ch['on'] == true ? 1 : .55,
                    child: Box(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('CAPÍTULO ${ch['n']}', style: TextStyle(color: _hex(ch['color']), fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 1.2)),
                        const SizedBox(height: 4),
                        Text('${ch['title']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        Text('${ch['about']}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                        const SizedBox(height: 8),
                        _Pill('${ch['when']}', _hex(ch['color'])),
                      ]),
                    ),
                  ),
              ]),
              SectionTitle('${_l(games['list']).length} minijuegos'),
              Text('${games['intro'] ?? ''}', style: const TextStyle(color: C.muted, height: 1.45)),
              const SizedBox(height: 10),
              _Rejilla(min: 300, gap: 8, children: [for (final s in _l(games['shots'])) _Foto('${s['image']}')]),
              const SizedBox(height: 10),
              _Rejilla(min: 250, gap: 8, children: [
                for (final g in _l(games['list']))
                  Box(
                    padding: const EdgeInsets.all(12),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      IconTile(_icon('${g['icon']}'), size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${g['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${g['about']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                        ]),
                      ),
                    ]),
                  ),
              ]),
              const SectionTitle('Juega en pareja'),
              Text('${par['intro'] ?? ''}', style: const TextStyle(color: C.muted, height: 1.45)),
              const SizedBox(height: 10),
              for (final r in _l(par['rows'])) ...[
                _FilaFoto(image: '${r['image']}', kicker: '${r['command']}', title: '${r['title']}', color: const Color(0xFFF9A8D4), points: [for (final p in _l(r['points'])) (_icon('${p['icon']}'), '${p['text']}')]),
                const SizedBox(height: 12),
              ],
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => openUrl(context, '${links['shop_pareja']}'),
                  icon: const Icon(LucideIcons.gift, color: Color(0xFFF9A8D4)),
                  label: const Text('Regalar algo de Minecraft a tu pareja', style: TextStyle(color: Color(0xFFF9A8D4), fontWeight: FontWeight.w700)),
                ),
              ),
              const SectionTitle('Cómo entrar'),
              _Rejilla(min: 300, gap: 8, children: [
                for (final (i, s) in _l(d['steps']).indexed)
                  Box(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('PASO ${i + 1}', style: TextStyle(color: C.pink, fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 1.2)),
                      const SizedBox(height: 4),
                      Text('${s['title']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 4),
                      Text('${s['text']}', style: const TextStyle(color: C.muted, fontSize: 13, height: 1.4)),
                    ]),
                  ),
              ]),
              const SizedBox(height: 10),
              _Movil(_m(d['bedrock'])),
              SectionTitle(
                'Rangos del servidor',
                trailing: TextButton.icon(onPressed: () => openUrl(context, '${links['ranks_shop']}'), icon: const Icon(LucideIcons.gem, size: 16), label: const Text('Rangos VIP')),
              ),
              const Text('Se sincronizan con la web y Discord cada 5 minutos. Te toca el de más nivel.', style: TextStyle(color: C.muted)),
              const SizedBox(height: 10),
              _Rejilla(min: 280, gap: 8, children: [
                for (final r in _l(d['ranks']))
                  Box(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      Container(width: 4, height: 34, decoration: BoxDecoration(color: _hex(r['color']), borderRadius: BorderRadius.circular(3))),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${r['label']}', style: TextStyle(fontWeight: FontWeight.w800, color: _hex(r['color']))),
                          Text('${r['how']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                        ]),
                      ),
                    ]),
                  ),
              ]),
              const SectionTitle('Constrúyelo con nosotros'),
              Box(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('El servidor lo hace el Equipo Minecraft con tareas por puntos. Cada mes se reparte el ${obra['share_pct']} % de lo que gane, en Cinetas.', style: const TextStyle(color: C.muted, height: 1.4)),
                  const SizedBox(height: 12),
                  _Barra(_n(obra['pct']) / 100),
                  const SizedBox(height: 6),
                  Text('${obra['pct']} % construido · ${obra['tasks_done']} de ${obra['tasks']} tareas', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(onPressed: () => _ir(context, const MinecraftObraScreen()), icon: const Icon(LucideIcons.layers), label: const Text('Ver La Obra')),
                    OutlinedButton.icon(onPressed: () => openUrl(context, '${links['join_team']}'), icon: const Icon(LucideIcons.userPlus), label: const Text('Unirme al equipo')),
                  ]),
                ]),
              ),
            ])),
          ],
        );
      },
    ),
  );
}

class _Direccion extends StatelessWidget {
  const _Direccion(this.d);
  final Map<String, dynamic> d;
  @override
  Widget build(BuildContext context) {
    final st = _m(d['status']);
    final online = st['online'] == true;
    final count = _n(st['count']);
    final address = '${d['address']}';
    return Box(
      color: C.tint,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _Punto(online),
          const SizedBox(width: 8),
          Expanded(
            child: Text(online ? '${_num(count)} ${count == 1 ? 'persona jugando' : 'personas jugando'} ahora' : 'Ahora mismo no responde', style: const TextStyle(color: C.muted, fontSize: 13)),
          ),
        ]),
        const SizedBox(height: 10),
        const Text('DIRECCIÓN DEL SERVIDOR', style: TextStyle(color: C.muted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: SelectableText(address, style: orbitron(size: 20, weight: 800))),
          const SizedBox(width: 8),
          FilledButton.icon(onPressed: () => _copiar(context, address), icon: const Icon(LucideIcons.copy, size: 18), label: const Text('Copiar IP')),
        ]),
        const SizedBox(height: 6),
        Text('Si tu red no lo encuentra: ${d['java_port_alt']}', style: const TextStyle(color: C.muted, fontSize: 12)),
      ]),
    );
  }
}

class _ServidorCard extends StatelessWidget {
  const _ServidorCard(this.s);
  final Map<String, dynamic> s;
  @override
  Widget build(BuildContext context) {
    final on = s['online'] == true;
    final players = (s['players'] as List? ?? []).map((e) => '$e').toList();
    final max = _n(s['max']);
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(s['key'] == 'cronicas' ? LucideIcons.hourglass : LucideIcons.gamepad2, color: on ? C.green : C.muted, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${s['label']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              Text('${s['about']}', style: const TextStyle(color: C.muted, fontSize: 12)),
            ]),
          ),
          _Pill(on ? 'En línea' : 'Apagado', on ? C.green : C.muted),
        ]),
        const SizedBox(height: 10),
        Text(on ? '${_num(_n(s['count']))}${max > 0 ? ' de ${_num(max)}' : ''} conectados' : 'Sin conexión ahora', style: const TextStyle(fontWeight: FontWeight.w700)),
        if (players.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final p in players.take(24))
              Container(
                padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
                decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(999), border: Border.all(color: C.line)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.network('https://mc-heads.net/avatar/${Uri.encodeComponent(p)}/32', width: 20, height: 20, filterQuality: FilterQuality.none, errorBuilder: (_, _, _) => const Icon(LucideIcons.user, size: 16)),
                  ),
                  const SizedBox(width: 6),
                  Text(p, style: const TextStyle(fontSize: 12.5)),
                ]),
              ),
            if (players.length > 24) Text('y ${players.length - 24} más', style: const TextStyle(color: C.muted, fontSize: 12.5)),
          ]),
        ],
      ]),
    );
  }
}

class _Noticia extends StatelessWidget {
  const _Noticia(this.n);
  final Map<String, dynamic> n;
  static const _colores = {'evento': C.amber, 'actualizacion': C.cyan, 'mantenimiento': Color(0xFF60A5FA), 'aviso': Color(0xFFF87171)};
  @override
  Widget build(BuildContext context) {
    final img = '${n['image'] ?? ''}';
    final color = _colores[n['tag']] ?? C.pink;
    return Box(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (img.startsWith('http')) _Foto(img, ratio: 16 / 9, radius: 0),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Kicker('${n['tag_label'] ?? 'Novedad'}', color: color),
            const SizedBox(height: 8),
            Text('${n['title']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 6),
            Text('${n['body']}', style: const TextStyle(color: C.muted, height: 1.45)),
            const SizedBox(height: 8),
            Text('${_fecha(n['at'] as String?)}${n['author'] != null ? ' · ${n['author']}' : ''}', style: const TextStyle(color: C.muted, fontSize: 12)),
          ]),
        ),
      ]),
    );
  }
}

class _FilaFoto extends StatelessWidget {
  const _FilaFoto({required this.image, required this.kicker, required this.title, this.text = '', this.points = const [], this.color});
  final String image, kicker, title, text;
  final List<(IconData, String)> points;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = color ?? C.cyan;
    final texto = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(kicker, style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: .6)),
      const SizedBox(height: 4),
      Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
      if (text.isNotEmpty) ...[const SizedBox(height: 6), Text(text, style: const TextStyle(color: C.muted, height: 1.45))],
      const SizedBox(height: 6),
      for (final (ic, t) in points)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(ic, size: 16, color: c),
            const SizedBox(width: 8),
            Expanded(child: Text(t, style: const TextStyle(fontSize: 13.5, height: 1.4))),
          ]),
        ),
    ]);
    return Box(
      child: LayoutBuilder(builder: (context, k) {
        if (k.maxWidth < 640) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_Foto(image), const SizedBox(height: 12), texto]);
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: _Foto(image)),
          const SizedBox(width: 16),
          Expanded(child: texto),
        ]);
      }),
    );
  }
}

class _Movil extends StatelessWidget {
  const _Movil(this.b);
  final Map<String, dynamic> b;
  @override
  Widget build(BuildContext context) {
    final host = '${b['host'] ?? ''}', port = '${b['port'] ?? ''}';
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          IconTile(LucideIcons.smartphone, color: C.cyan),
          SizedBox(width: 12),
          Expanded(child: Text('Desde el móvil, tablet o consola', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
        ]),
        const SizedBox(height: 10),
        const Text('Pulsa el botón y Minecraft se abrirá con Cinammon Minecraft ya añadido en Servidores. O añádelo a mano:', style: TextStyle(color: C.muted, height: 1.4)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(onPressed: () => _copiar(context, host), icon: const Icon(LucideIcons.copy, size: 16), label: Text('Dirección: $host')),
          OutlinedButton.icon(onPressed: () => _copiar(context, port), icon: const Icon(LucideIcons.copy, size: 16), label: Text('Puerto: $port')),
          if ('${b['add_url'] ?? ''}'.isNotEmpty) FilledButton.icon(onPressed: () => _abrirMinecraft(context, '${b['add_url']}'), icon: const Icon(LucideIcons.plus), label: const Text('Añadir a Minecraft')),
        ]),
      ]),
    );
  }
}

/* ================================================================ mi cuenta */

class MinecraftCuentaScreen extends StatefulWidget {
  const MinecraftCuentaScreen({super.key});
  @override
  State<MinecraftCuentaScreen> createState() => _MinecraftCuentaScreenState();
}

class _MinecraftCuentaScreenState extends State<MinecraftCuentaScreen> {
  Map<String, dynamic>? d;
  Map<String, dynamic>? perfil;
  String? error;
  bool busy = false;
  Timer? _timer;
  int _skew = 0; // diferencia entre la hora del servidor y la del aparato

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int get _ahora => DateTime.now().millisecondsSinceEpoch ~/ 1000 + _skew;

  void _set(Map<String, dynamic> j, {bool conPerfil = false}) {
    if (!mounted) return;
    setState(() {
      d = j;
      error = null;
      if (j['now'] is num) _skew = _n(j['now']) - DateTime.now().millisecondsSinceEpoch ~/ 1000;
      if (conPerfil || j.containsKey('perfil')) perfil = j['perfil'] is Map ? _m(j['perfil']) : perfil;
    });
  }

  Future<void> _load() async {
    try {
      _set(await Api.i.get('/minecraft/cuenta'), conPerfil: true);
    } catch (e) {
      if (mounted) setState(() => error = e is ApiError ? e.message : 'Sin conexión. Revisa internet y prueba otra vez.');
    }
  }

  int _cada = 0;
  Future<void> _tick() async {
    final x = d;
    if (x == null || x['hidden'] == true || busy) return;
    if (mounted && x['code'] != null) setState(() {}); // cuenta atrás del código
    _cada++;
    // Esperando a que vincule (cada 5 s) o pendiente de un portal (cada 4 s), como la web
    final esperar = x['link'] == null ? 5 : 4;
    if (_cada % esperar != 0) return;
    try {
      final j = await Api.i.get('/minecraft/cuenta?ligero=1');
      final antes = x['link'] == null;
      final cambio = (j['link'] == null) != antes || _m(j['portal'])['id'] != _m(x['portal'])['id'];
      if (!cambio) return;
      _set(j);
      if (antes && j['link'] != null) {
        if (mounted) toast(context, 'Cuenta vinculada');
        _load();
      }
    } catch (_) {}
  }

  Future<void> _post(String path, [Map<String, dynamic> body = const {}]) async {
    setState(() => busy = true);
    try {
      final j = await Api.i.post(path, body);
      _set(j);
      final r = _m(j['result']);
      if (path.endsWith('/portal') && mounted) {
        toast(context, r['ok'] == true ? (body['ok'] == true ? 'Ha amanecido: cruza el portal' : 'Bloqueado. Lo hemos echado del servidor.') : '${r['error'] ?? 'No se ha podido.'}');
      }
      if (path.endsWith('/desvincular')) perfil = null;
    } catch (e) {
      if (mounted) toast(context, e is ApiError ? e.message : 'No se ha podido hacer. Prueba otra vez.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _desvincular() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Desvincular tu Minecraft?'),
        content: const Text('Perderás el rango y los datos de tu cuenta en el juego hasta que vuelvas a vincularlo con un código nuevo.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444)), onPressed: () => Navigator.pop(c, true), child: const Text('Sí, desvincular')),
        ],
      ),
    );
    if (ok == true) _post('/minecraft/desvincular');
  }

  @override
  Widget build(BuildContext context) {
    final x = d;
    Widget body;
    if (x == null && error == null) {
      body = const Center(child: Cargando());
    } else if (x == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(LucideIcons.cloudOff, size: 46, color: C.muted),
            const SizedBox(height: 12),
            Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
            const SizedBox(height: 16),
            OutlinedButton.icon(onPressed: _load, icon: const Icon(LucideIcons.refreshCw), label: const Text('Reintentar')),
          ]),
        ),
      );
    } else if (x['hidden'] == true) {
      body = _Oculto(x);
    } else {
      body = RefreshIndicator(
        color: C.pink,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            _ancho(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (x['portal'] != null) _portal(_m(x['portal'])),
              x['link'] != null ? _vinculada(x) : _codigo(x),
              if (x['link'] != null) ..._perfil(perfil),
              if (x['link'] == null && perfil != null && perfil!['cinabrios'] != null) ..._cinabrios(_m(perfil!['cinabrios']), 0),
            ])),
          ],
        ),
      );
    }
    return Scaffold(appBar: AppBar(title: const Text('Mi cuenta de Minecraft')), body: body);
  }

  Widget _portal(Map<String, dynamic> p) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Box(
      color: Color.alphaBlend(C.amber.withValues(alpha: .10), C.card),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          IconTile(LucideIcons.sunrise, color: C.amber),
          SizedBox(width: 12),
          Expanded(child: Text('El portal está dormido', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17))),
        ]),
        const SizedBox(height: 10),
        Text('Alguien está entrando a Minecraft como ${p['name']} desde ${p['platform']}. Si eres tú, ábrelo y amanecerá.', style: const TextStyle(color: C.muted, height: 1.4)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(onPressed: busy ? null : () => _post('/minecraft/portal', {'id': p['id'], 'ok': true}), icon: const Icon(LucideIcons.sunrise), label: const Text('Abrir el portal')),
          OutlinedButton.icon(onPressed: busy ? null : () => _post('/minecraft/portal', {'id': p['id'], 'ok': false}), icon: const Icon(LucideIcons.shieldAlert), label: const Text('No soy yo')),
        ]),
      ]),
    ),
  );

  Widget _rango(Map<String, dynamic> x) {
    final r = _m(x['rank']);
    return _Pill('${r['label'] ?? 'Jugador'}', _hex(r['color']));
  }

  Widget _vinculada(Map<String, dynamic> x) {
    final l = _m(x['link']);
    final online = perfil?['online'];
    return Box(
      child: LayoutBuilder(builder: (context, k) {
        final head = ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.network('${l['head']}', width: 88, height: 88, filterQuality: FilterQuality.none, errorBuilder: (_, _, _) => const IconTile(LucideIcons.user, size: 88)),
        );
        final info = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${l['name']}', style: orbitron(size: 20, weight: 800)),
          const SizedBox(height: 4),
          Text('Unida a la cuenta #${x['account']} · ${x['name']}', style: const TextStyle(color: C.muted, fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            _rango(x),
            if (online != null) _Pill('Jugando en $online', C.green),
          ]),
          const SizedBox(height: 8),
          Text(
            [if (l['since'] != null) 'Vinculada el ${_fecha(l['since'] as String?, hora: false)}', if (l['seen'] != null) 'última vez ${ago(l['seen'] as String?)}'].join(' · '),
            style: const TextStyle(color: C.muted, fontSize: 12),
          ),
          if (x['discord'] != true) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _ir(context, const DiscordScreen()),
              child: const Text('Vincula también Discord para que cuenten tus roles de allí.', style: TextStyle(color: C.cyan, fontSize: 13)),
            ),
          ],
        ]);
        final acciones = OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFF87171), side: const BorderSide(color: Color(0x66F87171))),
          onPressed: busy ? null : _desvincular,
          icon: const Icon(LucideIcons.unlink, size: 16),
          label: const Text('Desvincular'),
        );
        if (k.maxWidth < 520) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [head, const SizedBox(width: 14), Expanded(child: info)]),
            const SizedBox(height: 12),
            acciones,
          ]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [head, const SizedBox(width: 16), Expanded(child: info), acciones]);
      }),
    );
  }

  Widget _codigo(Map<String, dynamic> x) {
    final c = _m(x['code']);
    final code = '${c['code'] ?? ''}';
    final left = _n(c['expires']) - _ahora;
    final cmd = '/vincular $code';
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Saca tu código para jugar', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        const SizedBox(height: 6),
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, runSpacing: 6, children: [
          Text('Hola, ${x['name']}. Tu rango en el juego será', style: const TextStyle(color: C.muted)),
          _rango(x),
        ]),
        if (x['discord'] != true) ...[
          const SizedBox(height: 12),
          Box(
            color: Color.alphaBlend(C.amber.withValues(alpha: .08), C.card),
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              const Icon(LucideIcons.triangleAlert, color: C.amber, size: 18),
              const SizedBox(width: 10),
              const Expanded(child: Text('Antes, une tu Discord: sin él el portal no se abre.', style: TextStyle(fontSize: 13.5))),
              TextButton(onPressed: () => _ir(context, const DiscordScreen()), child: const Text('Unir Discord')),
            ]),
          ),
        ],
        const SizedBox(height: 14),
        Text('Entra en ${x['address']} y escribe:', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
          decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)),
          child: Center(child: SelectableText(cmd, style: orbitron(size: 22, weight: 800, spacing: 1.5))),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(onPressed: () => _copiar(context, cmd, 'Comando copiado'), icon: const Icon(LucideIcons.copy, size: 18), label: const Text('Copiar el comando')),
          OutlinedButton.icon(onPressed: () => _copiar(context, '${x['address']}'), icon: const Icon(LucideIcons.server, size: 18), label: const Text('Copiar la IP')),
          OutlinedButton.icon(onPressed: busy ? null : () => _post('/minecraft/codigo'), icon: const Icon(LucideIcons.refreshCw, size: 18), label: const Text('Otro código')),
        ]),
        const SizedBox(height: 10),
        Text(
          left > 0 ? 'Caduca en ${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}. Esta pantalla se actualiza sola al vincular.' : 'Caducado: saca otro código.',
          style: const TextStyle(color: C.muted, fontSize: 12.5),
        ),
      ]),
    );
  }

  List<Widget> _cinabrios(Map<String, dynamic> c, int semana) => [
    const SectionTitle('Cinabrios'),
    _Rejilla(min: 200, gap: 8, children: [
      _Dato(icon: const Cinabrio(size: 26), label: 'En la cartera', value: _num(_n(c['cartera']))),
      _Dato(icon: const Icon(LucideIcons.landmark, color: C.amber), label: 'En la Cámara', value: _num(_n(c['camara']))),
      if (semana > 0) _Dato(icon: const Icon(LucideIcons.trendingUp, color: C.green), label: 'Esta semana en Crónicas', value: _num(semana)),
    ]),
  ];

  List<Widget> _perfil(Map<String, dynamic>? p) {
    if (p == null) {
      return [
        const SizedBox(height: 18),
        const Center(child: Text('No se ha podido cargar tu panel de jugador. Tira hacia abajo para recargar.', style: TextStyle(color: C.muted), textAlign: TextAlign.center)),
      ];
    }
    final pjs = _l(p['personajes']);
    final vic = _l(p['victorias']);
    final logros = _l(p['logros']);
    final lob = _m(p['lobby']);
    final total = vic.fold<int>(0, (a, v) => a + _n(v['n']));
    final hechos = logros.where((l) => l['done'] == true).length;
    return [
      if (p['cinabrios'] != null) ..._cinabrios(_m(p['cinabrios']), _n(p['semana'])),
      const SectionTitle('Personajes de Crónicas'),
      if (pjs.isEmpty)
        const Box(child: Text('Aún no tienes personajes. Entra en Crónicas y habla con el Cronista en la Plaza del Reloj.', style: TextStyle(color: C.muted)))
      else
        _Rejilla(min: 340, children: [for (final pj in pjs) _Personaje(pj)]),
      SectionTitle('Victorias en minijuegos', trailing: Text(_num(total), style: const TextStyle(color: C.muted, fontWeight: FontWeight.w700))),
      _Rejilla(min: 190, gap: 6, children: [
        for (final v in vic)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(10), border: Border.all(color: _n(v['n']) > 0 ? C.pink.withValues(alpha: .4) : C.line)),
            child: Row(children: [
              Expanded(child: Text('${v['name']}', style: TextStyle(fontSize: 13, color: _n(v['n']) > 0 ? C.text : C.muted))),
              Text(_num(_n(v['n'])), style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
          ),
      ]),
      if (lob.isNotEmpty) ...[
        const SectionTitle('En el lobby'),
        _Rejilla(min: 180, gap: 8, children: [
          _Dato(icon: const Icon(LucideIcons.calendarDays, color: C.cyan), label: 'Días jugados', value: _num(_n(lob['dias']))),
          _Dato(icon: Icon(LucideIcons.chevronsUp, color: C.purple), label: 'Dobles saltos', value: _num(_n(lob['saltos']))),
          _Dato(icon: const Icon(LucideIcons.mapPinned, color: C.amber), label: 'Lobbies de temporada', value: _num(_n(lob['lobbies']))),
        ]),
      ],
      SectionTitle('Logros', trailing: Text('$hechos de ${logros.length}', style: const TextStyle(color: C.muted, fontWeight: FontWeight.w700))),
      _Rejilla(min: 280, gap: 8, children: [
        for (final l in logros)
          Opacity(
            opacity: l['done'] == true ? 1 : .6,
            child: Box(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                IconTile(l['done'] == true ? LucideIcons.trophy : LucideIcons.lock, color: l['done'] == true ? C.amber : C.muted, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${l['title']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('${l['desc']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                  ]),
                ),
              ]),
            ),
          ),
      ]),
    ];
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.icon, required this.label, required this.value});
  final Widget icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Box(
    padding: const EdgeInsets.all(14),
    child: Row(children: [
      icon,
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: orbitron(size: 18, weight: 800)),
          Text(label, style: const TextStyle(color: C.muted, fontSize: 12)),
        ]),
      ),
    ]),
  );
}

class _Personaje extends StatelessWidget {
  const _Personaje(this.p);
  final Map<String, dynamic> p;
  @override
  Widget build(BuildContext context) {
    final c = _hex(p['color'], C.pink);
    final mision = _m(p['mision']);
    final need = _n(p['need']);
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(_icon('${p['icon']}'), color: c),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p['clase']}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: c)),
              Text('Personaje ${p['slot']} · ${p['genero']} · ${p['estacion']}', style: const TextStyle(color: C.muted, fontSize: 12)),
            ]),
          ),
          _Pill('Nivel ${p['nivel']}', c),
        ]),
        const SizedBox(height: 10),
        _Barra(need > 0 ? _n(p['xp']) / need : 1, color: c),
        const SizedBox(height: 4),
        Text('${_num(_n(p['xp']))} de ${_num(need)} de experiencia', style: const TextStyle(color: C.muted, fontSize: 12)),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(LucideIcons.scrollText, size: 15, color: C.muted),
          const SizedBox(width: 6),
          Expanded(child: Text('${mision['text'] ?? ''}', style: const TextStyle(fontSize: 13))),
        ]),
        const SizedBox(height: 6),
        _Barra(_n(mision['pct']) / 100, color: C.amber, height: 5),
        const SizedBox(height: 12),
        const Text('OFICIOS', style: TextStyle(color: C.muted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
        const SizedBox(height: 6),
        for (final o in _l(p['oficios']))
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              SizedBox(width: 78, child: Text('${o['name']}', style: const TextStyle(fontSize: 12.5))),
              Expanded(child: _Barra(_n(o['need']) > 0 ? _n(o['xp']) / _n(o['need']) : 1, color: _hex(o['color']), height: 6)),
              SizedBox(width: 48, child: Text('Nv ${o['nivel']}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
            ]),
          ),
      ]),
    );
  }
}

/* ================================================================ la obra */

class MinecraftObraScreen extends StatelessWidget {
  const MinecraftObraScreen({super.key});

  static (String, Color) _estado(String s) => switch (s) {
    'done' => ('Hecha', C.green),
    'claimed' => ('En marcha', C.cyan),
    'delivered' => ('Entregada', C.amber),
    _ => ('Libre', C.muted),
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('La Obra')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/minecraft/obra'),
      builder: (context, d, reload) {
        if (d['hidden'] == true) return _Oculto(d);
        final p = _m(d['progress']);
        final s = _m(d['settings']);
        final inc = _m(d['income']);
        final ranking = _l(d['ranking']);
        final team = _l(d['team']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            _ancho(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              PageHead(
                kicker: 'Equipo Minecraft',
                icon: LucideIcons.layers,
                title: 'La Obra',
                sub: 'El servidor se divide en tareas con puntos. Cada mes se reparte el ${s['share_pct']} % de lo que gane entre el equipo, según los puntos de los últimos ${s['window_days']} días, en Cinetas.',
              ),
              const SizedBox(height: 8),
              Box(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${p['pct']} % construido', style: orbitron(size: 20, weight: 800)),
                  const SizedBox(height: 10),
                  _Barra(_n(p['pct']) / 100, height: 10),
                  const SizedBox(height: 8),
                  Text('${p['tasks_done']} de ${p['tasks']} tareas · ${p['open']} libres · ${p['working']} en marcha · ${p['done']} de ${p['total']} puntos', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                ]),
              ),
              const SectionTitle('A quién buscamos'),
              _Rejilla(min: 260, gap: 8, children: [
                for (final sp in _l(d['specialties']))
                  Box(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${sp['label']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('${sp['about']}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                    ]),
                  ),
              ]),
              const SectionTitle('Tareas'),
              const Text('Las tareas libres se cogen desde Discord.', style: TextStyle(color: C.muted)),
              const SizedBox(height: 8),
              for (final z in _l(d['zones']))
                Box(
                  padding: EdgeInsets.zero,
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      leading: IconTile(_icon('${z['icon']}'), size: 36),
                      title: Text('${z['label']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _Barra(_n(z['pct']) / 100, height: 5),
                          const SizedBox(height: 4),
                          Text('${z['pct']} % · ${z['done']} / ${z['total']} puntos', style: const TextStyle(color: C.muted, fontSize: 12)),
                        ]),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      children: [
                        for (final t in _l(z['tasks']))
                          Container(
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: C.line)),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Expanded(child: Text('${t['title']}', style: const TextStyle(fontWeight: FontWeight.w800))),
                                Text('${t['points']} pts', style: const TextStyle(color: C.amber, fontWeight: FontWeight.w800, fontSize: 12.5)),
                              ]),
                              if ('${t['about'] ?? ''}'.isNotEmpty) ...[const SizedBox(height: 4), Text('${t['about']}', style: const TextStyle(color: C.muted, fontSize: 12.5))],
                              const SizedBox(height: 8),
                              Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                                _Pill(_estado('${t['status']}').$1, _estado('${t['status']}').$2),
                                if (t['who'] != null && t['status'] != 'open') Text('${t['who']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                              ]),
                            ]),
                          ),
                      ],
                    ),
                  ),
                ),
              const SectionTitle('El reparto'),
              Box(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Lo que gane el servidor (rangos y cosméticos) se reparte cada mes: ${s['cinetas_per_eur']} Cinetas por euro.', style: const TextStyle(color: C.muted, height: 1.4)),
                  if ((inc['total'] as num? ?? 0) > 0) ...[
                    const SizedBox(height: 8),
                    Text('Ingresos hasta hoy: ${money(inc['total'] as num)} · repartido: ${money(inc['paid_eur'] as num? ?? 0)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                  const SizedBox(height: 10),
                  if (ranking.isEmpty)
                    const Text('Todavía no hay tareas aprobadas en esta ventana.', style: TextStyle(color: C.muted, fontSize: 13))
                  else
                    for (final (i, r) in ranking.indexed)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(children: [
                          SizedBox(width: 26, child: Text('${i + 1}', style: const TextStyle(color: C.muted, fontWeight: FontWeight.w800))),
                          Expanded(child: Text('${r['name'] ?? 'Miembro'}', style: const TextStyle(fontWeight: FontWeight.w700))),
                          Text('${r['points']} pts · ${r['share']} %', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                        ]),
                      ),
                ]),
              ),
              const SectionTitle('El Equipo Minecraft'),
              if (team.isEmpty)
                const Text('Aún no hay nadie. ¡Puedes ser la primera persona!', style: TextStyle(color: C.muted))
              else
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final m in team)
                    Chip(
                      label: Text(m['trial'] == true ? '${m['name']} · en prueba' : '${m['name']}'),
                      side: const BorderSide(color: C.line),
                    ),
                ]),
              const SizedBox(height: 18),
              Box(
                color: C.tint,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('¿Sabes construir, montar plugins o llevar un servidor?', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  const SizedBox(height: 10),
                  FilledButton.icon(onPressed: () => openUrl(context, '${d['apply_url']}'), icon: const Icon(LucideIcons.userPlus), label: const Text('Unirme al equipo')),
                ]),
              ),
            ])),
          ],
        );
      },
    ),
  );
}
