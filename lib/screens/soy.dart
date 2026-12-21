import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:qr_flutter/qr_flutter.dart';

import '../api.dart';
import '../nombres.dart';
import '../ui.dart';
import '../i18n.dart';
import '../nieve.dart';

/// Soy Cinammon en la app (2026-12-17): la página personal (soy.cinammon.net), su editor, las 1.486 plantillas y
/// las páginas de otras personas (soy.cinammon.net/`nombre`) con pantallas propias. Datos: /api/app/v1/soy
/// (AppSoyController del panel, que guarda con las mismas reglas que la web).

List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};
bool _b(dynamic v) => v == true || v == 1;

Color? _hex(dynamic v) {
  final s = '${v ?? ''}'.replaceFirst('#', '');
  if (s.length != 6) return null;
  final n = int.tryParse(s, radix: 16);
  return n == null ? null : Color(0xFF000000 | n);
}

String _toHex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// Copia profunda de lo que viene de la API (mapas y listas), para poder deshacer.
dynamic _copy(dynamic v) => v is Map ? {for (final e in v.entries) '${e.key}': _copy(e.value)} : (v is List ? v.map(_copy).toList() : v);

const _designKeys = ['bg', 'accent', 'text', 'icon', 'fx', 'card', 'cardBlur', 'font', 'nameFx', 'pageFx', 'design', 'btn', 'order', 'shape', 'align', 'mono', 'glowIcons', 'border', 'anim', 'mouse', 'click', 'trail', 'tilt'];

const _defaultOrder = ['foto', 'nombre', 'insignias', 'bio', 'lugar', 'discord', 'redes', 'botones', 'cancion', 'fecha', 'visitas'];

/// Icono de cada red (no hay logos de marcas en los iconos de la app: va uno que se le parece y el color de la red).
IconData _netIcon(String p) => switch (p) {
  'discord' || 'telegram' || 'whatsapp' || 'threads' || 'bluesky' => LucideIcons.messageCircle,
  'tiktok' || 'youtube' || 'twitch' || 'kick' => LucideIcons.play,
  'instagram' || 'snapchat' || 'pinterest' => LucideIcons.camera,
  'x' || 'facebook' || 'reddit' || 'tumblr' || 'vk' => LucideIcons.atSign,
  'linkedin' => LucideIcons.briefcase,
  'spotify' || 'soundcloud' || 'applemusic' || 'lastfm' => LucideIcons.music,
  'github' || 'gitlab' => LucideIcons.code,
  'steam' || 'roblox' || 'playstation' || 'xbox' => LucideIcons.gamepad2,
  'modrinth' || 'curseforge' => LucideIcons.package,
  'behance' || 'deviantart' => LucideIcons.palette,
  'wattpad' => LucideIcons.bookOpen,
  'letterboxd' || 'trakt' || 'myanimelist' => LucideIcons.film,
  'kofi' || 'coffee' => LucideIcons.coffee,
  'patreon' || 'paypal' => LucideIcons.heart,
  'email' => LucideIcons.mail,
  'bitcoin' || 'ethereum' || 'litecoin' || 'solana' || 'monero' || 'xrp' => LucideIcons.bitcoin,
  _ => LucideIcons.globe,
};

const _netColor = {
  'discord': '#5865f2', 'instagram': '#ff2e7e', 'youtube': '#ff0000', 'twitch': '#9146ff', 'kick': '#53fc19', 'spotify': '#1ed760', 'soundcloud': '#ff5500',
  'applemusic': '#fa243c', 'gitlab': '#fc6d26', 'playstation': '#0070d1', 'xbox': '#2ea043', 'modrinth': '#00af5c', 'curseforge': '#f16436', 'telegram': '#26a5e4',
  'whatsapp': '#25d366', 'bluesky': '#1185fe', 'snapchat': '#fffc00', 'facebook': '#0866ff', 'reddit': '#ff4500', 'pinterest': '#e60023', 'vk': '#0077ff',
  'linkedin': '#0a66c2', 'behance': '#1769ff', 'deviantart': '#05cc47', 'wattpad': '#ff500a', 'lastfm': '#d51007', 'trakt': '#9f42c6', 'myanimelist': '#2e51a2',
  'kofi': '#ff6433', 'coffee': '#ffdd00', 'paypal': '#0070e0', 'bitcoin': '#f7931a', 'ethereum': '#8c8cff', 'litecoin': '#a6a9aa', 'solana': '#9945ff', 'monero': '#ff6600', 'xrp': '#25a768',
};

const _copyNets = {'email', 'bitcoin', 'ethereum', 'litecoin', 'solana', 'monero', 'xrp'};

/// Las letras de la web que la app no lleva se parecen con las que tiene.
TextStyle _font(String f, {double size = 16, FontWeight weight = FontWeight.w400, Color? color}) {
  const orb = {'Orbitron', 'Audiowide', 'Unbounded', 'Silkscreen', 'Press Start 2P', 'Righteous', 'Bebas Neue', 'Oswald'};
  const hand = {'Caveat', 'Dancing Script', 'Pacifico', 'Permanent Marker'};
  const serif = {'Playfair Display', 'Cinzel'};
  if (orb.contains(f)) return orbitron(size: size * .92, weight: weight.value.toDouble(), color: color);
  if (f == 'JetBrains Mono') return TextStyle(fontFamily: 'monospace', fontSize: size, fontWeight: weight, color: color);
  if (serif.contains(f)) return TextStyle(fontFamily: 'serif', fontSize: size, fontWeight: weight, color: color);
  return TextStyle(fontFamily: 'Inter', fontSize: size, fontWeight: weight, color: color, fontStyle: hand.contains(f) ? FontStyle.italic : FontStyle.normal);
}

/* ================================================================ la página dibujada */

/// La página de una persona tal como la enseña soy.cinammon.net: fondo, tarjeta y sus partes en el orden elegido.
/// [cfg] es lo que devuelve la API en «vista» (Soy::render). Con [mini] se dibuja en pequeño, sin tocar nada.
class SoyVista extends StatelessWidget {
  const SoyVista({super.key, required this.cfg, this.visitas, this.mini = false});
  final Map<String, dynamic> cfg;
  final int? visitas;
  final bool mini;

  @override
  Widget build(BuildContext context) {
    final bg = _m(cfg['bg']);
    final c1 = _hex(bg['c1']) ?? const Color(0xFF1A0B2E), c2 = _hex(bg['c2']) ?? const Color(0xFF07070C);
    final accent = _hex(cfg['accent']) ?? C.pink, text = _hex(cfg['text']) ?? Colors.white;
    final type = '${bg['type']}';
    final url = '${bg['url'] ?? ''}';
    final isImg = type == 'archivo' && url.isNotEmpty && !RegExp(r'\.(mp4|webm|mov)(\?|$)').hasMatch(url);
    final page = Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: type == 'color' ? c1 : null,
            gradient: type == 'color' ? null : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c1, c2]),
          ),
        ),
        if (type == 'patron') CustomPaint(painter: _Pattern('${bg['pat']}', accent)),
        if (isImg) ...[
          Image.network(url, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox()),
          ColoredBox(color: Colors.black.withValues(alpha: ((bg['dark'] as num?) ?? 35) / 100)),
        ],
        mini
            ? Positioned(left: 18, right: 18, top: 26, child: _Tarjeta(cfg: cfg, accent: accent, text: text, visitas: visitas, mini: true))
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 40),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: _Tarjeta(cfg: cfg, accent: accent, text: text, visitas: visitas, mini: false),
                  ),
                ),
              ),
      ],
    );
    if (!mini) return page;
    // En pequeño: la página de un móvil (390 × 650) encogida, como las miniaturas de la web
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        child: SizedBox(width: 390, height: 650, child: IgnorePointer(child: page)),
      ),
    );
  }
}

class _Pattern extends CustomPainter {
  _Pattern(this.kind, this.color);
  final String kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withValues(alpha: .13)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final fill = Paint()..color = color.withValues(alpha: .16);
    switch (kind) {
      case 'rejilla' || 'cuadros' || 'ladrillo':
        for (double x = 0; x < size.width; x += 26) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
        }
        for (double y = 0; y < size.height; y += 26) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
        }
      case 'rayas' || 'rayos' || 'zigzag':
        for (double x = -size.height; x < size.width; x += 22) {
          canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
        }
      case 'ondas' || 'escamas':
        for (double y = 10; y < size.height; y += 24) {
          final path = Path()..moveTo(0, y);
          for (double x = 0; x < size.width; x += 24) {
            path.quadraticBezierTo(x + 6, y - 8, x + 12, y);
            path.quadraticBezierTo(x + 18, y + 8, x + 24, y);
          }
          canvas.drawPath(path, p);
        }
      case 'aurora' || 'foco':
        canvas.drawCircle(Offset(size.width * .2, size.height * .15), size.width * .7, Paint()..shader = RadialGradient(colors: [color.withValues(alpha: .28), color.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: Offset(size.width * .2, size.height * .15), radius: size.width * .7)));
      case 'confeti' || 'rombos':
        final r = math.Random(7);
        for (var i = 0; i < 70; i++) {
          canvas.drawRect(Rect.fromCenter(center: Offset(r.nextDouble() * size.width, r.nextDouble() * size.height), width: 5, height: 5), fill);
        }
      default: // puntos
        for (double y = 8; y < size.height; y += 20) {
          for (double x = 8; x < size.width; x += 20) {
            canvas.drawCircle(Offset(x, y), 1.6, fill);
          }
        }
    }
  }

  @override
  bool shouldRepaint(_Pattern old) => old.kind != kind || old.color != color;
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.cfg, required this.accent, required this.text, required this.visitas, required this.mini});
  final Map<String, dynamic> cfg;
  final Color accent, text;
  final int? visitas;
  final bool mini;

  @override
  Widget build(BuildContext context) {
    final design = '${cfg['design']}';
    final light = text.computeLuminance() < .4; // con texto oscuro la tarjeta va en claro, como en la web
    final alpha = ((cfg['card'] as num?) ?? 45) / 100;
    final border = _m(cfg['border']);
    final align = '${cfg['align']}';
    final cross = align == 'izquierda' ? CrossAxisAlignment.start : (align == 'derecha' ? CrossAxisAlignment.end : CrossAxisAlignment.center);
    final tAlign = align == 'izquierda' ? TextAlign.left : (align == 'derecha' ? TextAlign.right : TextAlign.center);
    final font = '${cfg['font'] ?? 'Inter'}';
    final muted = text.withValues(alpha: .72);
    final links = _l(cfg['links']).where((l) => !_b(l['off'])).toList();
    final iconColor = _hex(cfg['icon']) ?? text;
    final mono = cfg['mono'] != false;
    final raw = cfg['order'];
    final order = <String>[...(raw is List && raw.isNotEmpty ? raw.map((e) => '$e') : _defaultOrder)];
    for (final k in _defaultOrder) {
      if (!order.contains(k)) order.add(k);
    }
    final square = cfg['shape'] == 'cuadrada';
    final parts = <String, Widget?>{
      'foto': cfg['avatar'] == 'ninguna' ? null : _Foto(url: cfg['avatarUrl'] as String?, deco: cfg['decoUrl'] as String?, name: '${cfg['name'] ?? ''}', square: square, accent: accent),
      'nombre': _Nombre(text: '${cfg['name'] ?? ''}', fx: '${cfg['nameFx']}', style: _font(font, size: design == 'cartel' ? 34 : 28, weight: FontWeight.w800, color: text), accent: accent, align: tAlign),
      'insignias': _l(cfg['badgeList']).isEmpty
          ? null
          : Wrap(
              alignment: align == 'izquierda' ? WrapAlignment.start : (align == 'derecha' ? WrapAlignment.end : WrapAlignment.center),
              spacing: 6,
              runSpacing: 6,
              children: [for (final b in _l(cfg['badgeList'])) _Insignia(name: '${b['n']}', color: _hex(b['c']) ?? accent)],
            ),
      'bio': '${cfg['bio'] ?? ''}'.trim().isEmpty ? null : Text('${cfg['bio']}', textAlign: tAlign, style: _font(font, size: 15, color: muted).copyWith(height: 1.45)),
      'lugar': '${cfg['place'] ?? ''}'.trim().isEmpty
          ? null
          : Row(mainAxisSize: MainAxisSize.min, children: [Icon(LucideIcons.mapPin, size: 15, color: muted), const SizedBox(width: 5), Flexible(child: Text('${cfg['place']}', style: TextStyle(color: muted, fontSize: 13.5)))]),
      'discord': cfg['dc'] is Map ? _Discord(dc: _m(cfg['dc']), text: text, light: light) : null,
      'redes': () {
        final nets = links.where((l) => '${l['t'] ?? ''}'.isEmpty && !(_b(l['v']) && l['pv'] is Map)).toList();
        if (nets.isEmpty) return null;
        return Wrap(
          alignment: align == 'izquierda' ? WrapAlignment.start : (align == 'derecha' ? WrapAlignment.end : WrapAlignment.center),
          spacing: 10,
          runSpacing: 10,
          children: [for (final l in nets) _IconoRed(link: l, color: mono ? iconColor : (_hex(_netColor[l['p']]) ?? iconColor), glow: _b(cfg['glowIcons']) ? accent : null, enabled: !mini)],
        );
      }(),
      'botones': () {
        final btn = links.where((l) => '${l['t'] ?? ''}'.isNotEmpty || (_b(l['v']) && l['pv'] is Map)).toList();
        if (btn.isEmpty) return null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final l in btn)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: _b(l['v']) && l['pv'] is Map
                    ? _Previa(link: l, accent: accent, text: text, light: light, enabled: !mini)
                    : _Boton(link: l, kind: '${cfg['btn']}', accent: accent, text: text, iconColor: mono ? iconColor : (_hex(_netColor[l['p']]) ?? iconColor), enabled: !mini, font: font),
              ),
          ],
        );
      }(),
      'cancion': cfg['song'] is Map ? _Cancion(song: _m(cfg['song']), text: text, accent: accent, light: light) : null,
      'fecha': cfg['sinceText'] == null ? null : Text('${cfg['sinceText']}', textAlign: tAlign, style: TextStyle(color: muted, fontSize: 12.5)),
      'visitas': visitas == null || cfg['views'] == false
          ? null
          : Row(mainAxisSize: MainAxisSize.min, children: [Icon(LucideIcons.eye, size: 14, color: muted), const SizedBox(width: 5), Text('$visitas', style: TextStyle(color: muted, fontSize: 12.5, fontWeight: FontWeight.w700))]),
    };
    final children = <Widget>[];
    for (final k in order) {
      final w = parts[k];
      if (w == null) continue;
      if (children.isNotEmpty) children.add(SizedBox(height: k == 'botones' || k == 'redes' ? 16 : 10));
      children.add(w);
    }
    final noCard = design == 'aire' || design == 'cartel' || alpha <= 0;
    final kind = '${border['kind']}';
    final radius = ((border['r'] as num?) ?? 26).toDouble();
    return Container(
      padding: EdgeInsets.fromLTRB(20, 24, 20, mini ? 24 : 22),
      decoration: BoxDecoration(
        color: noCard ? null : (light ? Colors.white : Colors.black).withValues(alpha: alpha.clamp(0, .95)),
        borderRadius: BorderRadius.circular(radius),
        border: kind != 'ninguno' && kind != 'null'
            ? Border.all(color: _hex(border['color']) ?? accent, width: ((border['w'] as num?) ?? 2).toDouble())
            : (noCard ? null : Border.all(color: text.withValues(alpha: .10))),
      ),
      child: Column(crossAxisAlignment: cross, mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

class _Foto extends StatelessWidget {
  const _Foto({required this.url, required this.deco, required this.name, required this.square, required this.accent});
  final String? url, deco;
  final String name;
  final bool square;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    const s = 96.0;
    final letter = Container(
      width: s,
      height: s,
      alignment: Alignment.center,
      decoration: BoxDecoration(gradient: LinearGradient(colors: [accent, accent.withValues(alpha: .45)])),
      child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: Colors.white)),
    );
    final img = url == null || url!.isEmpty ? letter : Image.network(url!, width: s, height: s, fit: BoxFit.cover, errorBuilder: (_, _, _) => letter);
    final shaped = square ? ClipRRect(borderRadius: BorderRadius.circular(22), child: img) : ClipOval(child: img);
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: accent.withValues(alpha: .55), shape: square ? BoxShape.rectangle : BoxShape.circle, borderRadius: square ? BorderRadius.circular(25) : null),
          child: shaped,
        ),
        if (deco != null && deco!.isNotEmpty) Image.network(deco!, width: s * 1.2, height: s * 1.2, fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox()),
      ],
    );
  }
}

class _Nombre extends StatelessWidget {
  const _Nombre({required this.text, required this.fx, required this.style, required this.accent, required this.align});
  final String text, fx;
  final TextStyle style;
  final Color accent;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final glow = fx == 'brillo' || fx == 'neon';
    final t = Text(
      text,
      textAlign: align,
      style: style.copyWith(
        shadows: glow
            ? [Shadow(color: accent, blurRadius: fx == 'neon' ? 18 : 10)]
            : (fx == 'glitch' ? const [Shadow(color: Color(0xFF22D3EE), offset: Offset(-2, 0)), Shadow(color: Color(0xFFFF2E7E), offset: Offset(2, 0))] : null),
      ),
    );
    final colors = switch (fx) {
      'degradado' => [style.color ?? Colors.white, accent],
      'arcoiris' => const [Color(0xFFFF5F6D), Color(0xFFFFC371), Color(0xFF5EEAD4), Color(0xFF818CF8), Color(0xFFF472B6)],
      'oro' => const [Color(0xFFFFF1B8), Color(0xFFE8B94A), Color(0xFFA2711A)],
      'fuego' => const [Color(0xFFFFE08A), Color(0xFFFB6A2C), Color(0xFFD11F1F)],
      _ => null,
    };
    if (colors == null) return t;
    return ShaderMask(shaderCallback: (r) => LinearGradient(colors: colors).createShader(r), blendMode: BlendMode.srcIn, child: t);
  }
}

class _Insignia extends StatelessWidget {
  const _Insignia({required this.name, required this.color});
  final String name;
  final Color color;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: name,
    child: Nevado(radio: 99, child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: .16), borderRadius: BorderRadius.circular(99), border: Border.all(color: color.withValues(alpha: .5))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(LucideIcons.award, size: 12, color: color),
        const SizedBox(width: 4),
        Text(name, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
      ]),
    )),
  );
}

/// Tocar un enlace: los de Cinammon abren su pantalla, los demás el navegador; correo y carteras se copian.
Future<void> _abrir(BuildContext context, Map<String, dynamic> l) async {
  final p = '${l['p']}', url = '${l['url']}';
  if (p == 'email') {
    await openUrl(context, 'mailto:$url', external: true);
    return;
  }
  if (_copyNets.contains(p)) {
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) toast(context, 'Dirección copiada');
    return;
  }
  await openUrl(context, url);
}

class _IconoRed extends StatelessWidget {
  const _IconoRed({required this.link, required this.color, required this.glow, required this.enabled});
  final Map<String, dynamic> link;
  final Color color;
  final Color? glow;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: '${link['p']}',
    child: InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: enabled ? () => _abrir(context, link) : null,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: .12),
          border: Border.all(color: color.withValues(alpha: .35)),
          boxShadow: glow == null ? null : [BoxShadow(color: glow!.withValues(alpha: .55), blurRadius: 12)],
        ),
        child: Icon(_netIcon('${link['p']}'), size: 20, color: color),
      ),
    ),
  );
}

class _Boton extends StatelessWidget {
  const _Boton({required this.link, required this.kind, required this.accent, required this.text, required this.iconColor, required this.enabled, required this.font});
  final Map<String, dynamic> link;
  final String kind, font;
  final Color accent, text, iconColor;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final solid = kind == 'solido' || kind == 'bloque';
    final fg = solid ? (accent.computeLuminance() > .5 ? Colors.black : Colors.white) : text;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(kind == 'pastilla' ? 99 : 14),
        onTap: enabled ? () => _abrir(context, link) : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: switch (kind) {
              'contorno' => Colors.transparent,
              'solido' || 'bloque' => accent,
              _ => accent.withValues(alpha: .16),
            },
            borderRadius: BorderRadius.circular(kind == 'pastilla' ? 99 : (kind == 'bloque' ? 8 : 14)),
            border: Border.all(color: kind == 'contorno' ? accent : accent.withValues(alpha: solid ? 1 : .35), width: kind == 'contorno' ? 1.6 : 1),
            boxShadow: kind == 'bloque' ? [BoxShadow(color: text.withValues(alpha: .85), offset: const Offset(4, 4))] : null,
          ),
          child: Row(children: [
            Icon(_netIcon('${link['p']}'), size: 18, color: solid ? fg : iconColor),
            const SizedBox(width: 10),
            Expanded(child: Text('${link['t']}', style: _font(font, size: 14.5, weight: FontWeight.w700, color: fg))),
            Icon(_copyNets.contains(link['p']) ? LucideIcons.copy : LucideIcons.arrowUpRight, size: 16, color: fg.withValues(alpha: .7)),
          ]),
        ),
      ),
    );
  }
}

/// Enlace con vista previa: imagen, título y texto de la web (y, en servidores de Discord, miembros y en línea).
class _Previa extends StatelessWidget {
  const _Previa({required this.link, required this.accent, required this.text, required this.light, required this.enabled});
  final Map<String, dynamic> link;
  final Color accent, text;
  final bool light, enabled;
  @override
  Widget build(BuildContext context) {
    final pv = _m(link['pv']);
    final x = _m(pv['x']);
    final img = '${pv['img'] ?? ''}';
    final ban = '${x['ban'] ?? ''}';
    final big = _b(pv['big']);
    final muted = text.withValues(alpha: .7);
    final pic = img.isEmpty
        ? null
        : Image.network(img, fit: BoxFit.cover, errorBuilder: (_, _, _) => ColoredBox(color: accent.withValues(alpha: .2)));
    return Material(
      color: (light ? Colors.white : Colors.black).withValues(alpha: .28),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? () => _abrir(context, link) : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (ban.isNotEmpty) AspectRatio(aspectRatio: 16 / 5, child: Image.network(ban, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox())),
          if (big && pic != null) AspectRatio(aspectRatio: 1.91, child: pic),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              if (!big && pic != null) ...[ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 52, height: 52, child: pic)), const SizedBox(width: 12)],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(_netIcon('${link['p']}'), size: 13, color: _hex(_netColor[link['p']]) ?? muted),
                    const SizedBox(width: 5),
                    Expanded(child: Text('${pv['t'] ?? link['url']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, color: text, fontSize: 14))),
                  ]),
                  if ('${pv['d'] ?? ''}'.isNotEmpty) ...[const SizedBox(height: 3), Text('${pv['d']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 12.5, height: 1.35))],
                  if (x['all'] != null) ...[
                    const SizedBox(height: 6),
                    Wrap(spacing: 12, runSpacing: 2, children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.circle, size: 8, color: C.green), Text(' ${x['on'] ?? 0} en línea', style: TextStyle(color: muted, fontSize: 12))]),
                      Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.circle, size: 8, color: muted), Text(' ${x['all']} miembros', style: TextStyle(color: muted, fontSize: 12))]),
                    ]),
                  ],
                ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Discord extends StatelessWidget {
  const _Discord({required this.dc, required this.text, required this.light});
  final Map<String, dynamic> dc;
  final Color text;
  final bool light;
  @override
  Widget build(BuildContext context) {
    final st = '${dc['status']}';
    final dot = switch (st) {'online' => C.green, 'idle' => C.amber, 'dnd' => const Color(0xFFF23F43), _ => const Color(0xFF80848E)};
    final act = _m(dc['act']);
    final muted = text.withValues(alpha: .7);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: (light ? Colors.white : Colors.black).withValues(alpha: .28), borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Stack(children: [
          Avatar(url: dc['avatar'] as String?, name: '${dc['name'] ?? ''}', size: 46),
          Positioned(right: 0, bottom: 0, child: Container(width: 13, height: 13, decoration: BoxDecoration(color: dot, shape: BoxShape.circle, border: Border.all(color: Colors.black, width: 2)))),
        ]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Nombre('${dc['name'] ?? ''}', foto: dc['avatar'], style: TextStyle(fontWeight: FontWeight.w800, color: text)),
            if ('${dc['user'] ?? ''}'.isNotEmpty) Text('@${dc['user']}', style: TextStyle(color: muted, fontSize: 12)),
            if (act.isNotEmpty) Text([act['k'], act['t']].where((e) => '${e ?? ''}'.isNotEmpty).join(' '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 12.5)),
          ]),
        ),
        if ('${act['img'] ?? ''}'.isNotEmpty) ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network('${act['img']}', width: 40, height: 40, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox())),
      ]),
    );
  }
}

class _Cancion extends StatelessWidget {
  const _Cancion({required this.song, required this.text, required this.accent, required this.light});
  final Map<String, dynamic> song;
  final Color text, accent;
  final bool light;
  @override
  Widget build(BuildContext context) {
    final art = '${song['art'] ?? ''}';
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: (light ? Colors.white : Colors.black).withValues(alpha: .28), borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: art.isEmpty ? Container(width: 42, height: 42, color: accent.withValues(alpha: .25), child: Icon(LucideIcons.music, color: text)) : Image.network(art, width: 42, height: 42, fit: BoxFit.cover),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${song['t'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, color: text, fontSize: 13.5)),
            Text('${song['a'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: text.withValues(alpha: .7), fontSize: 12)),
          ]),
        ),
        Icon(LucideIcons.music2, size: 18, color: accent),
      ]),
    );
  }
}

/* ================================================================ página de otra persona */

/// soy.cinammon.net/`nombre`: la página de una persona, a pantalla completa.
class SoyPerfilScreen extends StatelessWidget {
  const SoyPerfilScreen({super.key, required this.nombre});
  final String nombre;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('soy/${nombre.toLowerCase()}', style: const TextStyle(fontWeight: FontWeight.w800))),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/soy/p/${Uri.encodeComponent(nombre.toLowerCase())}'),
      builder: (context, d, reload) {
        final url = '${d['url']}';
        Widget btn(String tip, IconData icon, VoidCallback f) => Padding(
          padding: const EdgeInsets.only(left: 6),
          child: IconButton.filledTonal(tooltip: tip, icon: Icon(icon, size: 18), onPressed: f, style: IconButton.styleFrom(backgroundColor: Colors.black.withValues(alpha: .45))),
        );
        return Stack(children: [
          Positioned.fill(child: SoyVista(cfg: _m(d['vista']), visitas: (d['visitas'] as num?)?.toInt())),
          Positioned(
            top: 10,
            right: 10,
            child: Row(children: [
              btn('Copiar el enlace', LucideIcons.link, () {
                Clipboard.setData(ClipboardData(text: url));
                toast(context, 'Enlace copiado');
              }),
              if (_b(d['mia']))
                btn('Editar mi página', LucideIcons.pencil, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SoyScreen())))
              else
                btn('Denunciar', LucideIcons.flag, () => _denunciar(context, '${d['alias']}')),
            ]),
          ),
        ]);
      },
    ),
  );
}

Future<void> _denunciar(BuildContext context, String alias) async {
  const motivos = {'sexual': 'Contenido sexual', 'odio': 'Odio o acoso', 'estafa': 'Estafa o enlaces peligrosos', 'suplanta': 'Se hace pasar por otra persona', 'otro': 'Otro motivo'};
  final k = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(padding: EdgeInsets.all(16), child: Text('¿Qué pasa con esta página?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
        for (final e in motivos.entries) ListTile(leading: const Icon(LucideIcons.flag), title: Text(e.value), onTap: () => Navigator.pop(ctx, e.key)),
      ]),
    ),
  );
  if (k == null) return;
  try {
    await Api.i.post('/soy/p/$alias/denunciar', {'motivo': k});
    if (context.mounted) toast(context, 'Gracias. El equipo de Cinammon la revisará.');
  } catch (e) {
    if (context.mounted) toast(context, '$e');
  }
}

/* ================================================================ mi página: editor */

/// soy.cinammon.net (y /editar): la página personal de la cuenta, con vista previa, contenido, estilo y plantillas.
class SoyScreen extends StatefulWidget {
  const SoyScreen({super.key, this.tab = 0});

  /// 0 Mi página, 1 Contenido, 2 Estilo, 3 Plantillas.
  final int tab;

  @override
  State<SoyScreen> createState() => _SoyScreenState();
}

class _SoyScreenState extends State<SoyScreen> with SingleTickerProviderStateMixin {
  late final TabController tabs = TabController(length: 4, vsync: this, initialIndex: widget.tab.clamp(0, 3));
  Map<String, dynamic>? st; // lo que devuelve /soy
  Map<String, dynamic> cfg = {}; // lo que se está editando (config)
  Map<String, dynamic> vista = {}; // la página dibujada por el servidor
  String alias = '';
  bool publica = true, dirty = false, saving = false;
  String? error;
  Timer? _t;
  int _n = 0;

  Map<String, dynamic> get opc => _m(st?['opciones']);
  bool get premium => _b(st?['premium']);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _t?.cancel();
    tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await Api.i.get('/soy');
      if (!mounted) return;
      setState(() {
        st = d;
        cfg = _m(_copy(d['config']));
        vista = _m(d['vista']);
        alias = '${d['alias'] ?? ''}';
        publica = d['publica'] != false;
        dirty = false;
        error = null;
      });
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  /// Algo ha cambiado: se ve al momento y el servidor vuelve a dibujar la página (enlaces, foto, insignias) al parar.
  void changed([VoidCallback? f]) {
    setState(() {
      f?.call();
      dirty = true;
    });
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 700), _refresh);
  }

  Future<void> _refresh() async {
    final me = ++_n;
    try {
      final d = await Api.i.post('/soy/vista', {'config': cfg});
      if (mounted && me == _n) setState(() => vista = _m(d['vista']));
    } catch (_) {}
  }

  /// La vista previa: lo dibujado por el servidor con los cambios de diseño y textos encima, para que se vean sin esperar.
  Map<String, dynamic> get preview {
    final v = Map<String, dynamic>.from(vista);
    for (final k in [..._designKeys, 'name', 'bio', 'place', 'badges', 'views']) {
      if (cfg.containsKey(k)) v[k] = cfg[k];
    }
    if (cfg['badges'] == false) v['badgeList'] = [];
    final bg = _m(cfg['bg']);
    v['bg'] = {...bg, 'url': bg['file'] == _m(vista['bg'])['file'] ? _m(vista['bg'])['url'] : null};
    return v;
  }

  Future<void> _save() async {
    setState(() => saving = true);
    try {
      final d = await Api.i.post('/soy/guardar', {'alias': alias.trim().toLowerCase(), 'publica': publica, 'config': cfg});
      if (!mounted) return;
      setState(() {
        cfg = _m(_copy(d['config']));
        vista = _m(d['vista']);
        alias = '${d['alias']}';
        dirty = false;
        st = {...?st, 'exists': true, 'alias': alias, 'url': d['url'], 'publica': publica};
      });
      toast(context, 'Guardado. Tu página ya está al día.');
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<bool> _leave() async {
    if (!dirty) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hay cambios sin guardar'),
        content: const Text('Si sales ahora se pierden.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Seguir editando')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salir sin guardar')),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    if (st == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Soy Cinammon')),
        body: error == null
            ? const Center(child: Cargando())
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(LucideIcons.cloudOff, size: 46, color: C.muted),
                    const SizedBox(height: 12),
                    Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(onPressed: () {
                      setState(() => error = null);
                      _load();
                    }, icon: const Icon(LucideIcons.refreshCw), label: const Text('Reintentar')),
                  ]),
                ),
              ),
      );
    }
    final wide = MediaQuery.sizeOf(context).width >= 980;
    final body = TabBarView(
      controller: tabs,
      children: [
        _MiPagina(s: this, wide: wide),
        _Contenido(s: this),
        _Estilo(s: this),
        _Plantillas(s: this),
      ],
    );
    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (did, _) async {
        if (did) return;
        if (await _leave() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Soy Cinammon', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: FilledButton.icon(
                onPressed: saving || (!dirty && _b(st!['exists'])) ? null : _save,
                icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(LucideIcons.save, size: 18),
                label: Text(_b(st!['exists']) ? 'Guardar' : 'Publicar'),
              ),
            ),
          ],
          bottom: TabBar(
            controller: tabs,
            isScrollable: !wide,
            tabAlignment: wide ? TabAlignment.fill : TabAlignment.start,
            tabs: const [
              Tab(icon: Icon(LucideIcons.idCard, size: 18), text: 'Mi página'),
              Tab(icon: Icon(LucideIcons.textCursorInput, size: 18), text: 'Contenido'),
              Tab(icon: Icon(LucideIcons.palette, size: 18), text: 'Estilo'),
              Tab(icon: Icon(LucideIcons.layoutTemplate, size: 18), text: 'Plantillas'),
            ],
          ),
        ),
        body: wide
            ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // En pantalla ancha la vista previa se queda a la izquierda mientras se edita
                SizedBox(width: 420, child: Padding(padding: const EdgeInsets.all(14), child: _Movil(child: SoyVista(cfg: preview, visitas: (st!['visitas'] as num?)?.toInt())))),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ])
            : body,
      ),
    );
  }
}

/// Marco de móvil para la vista previa.
class _Movil extends StatelessWidget {
  const _Movil({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), border: Border.all(color: C.line, width: 6), color: Colors.black),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

Widget _wrap(List<Widget> children) => ListView(
  padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
  children: [Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)))],
);

/* ---------------------------------------------------------------- pestaña Mi página */

class _MiPagina extends StatelessWidget {
  const _MiPagina({required this.s, required this.wide});
  final _SoyScreenState s;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final st = s.st!;
    final exists = _b(st['exists']);
    final url = '${st['url'] ?? ''}';
    final v14 = _m(st['v14']);
    return _wrap([
      PageHead(
        kicker: 'Soy Cinammon',
        icon: LucideIcons.idCard,
        title: exists ? 'soy/${s.alias}' : 'Tu página personal',
        sub: exists
            ? 'Tu página con tus redes, tu música y tu estilo. Cámbiala en Contenido, Estilo o Plantillas y pulsa Guardar.'
            : 'Una página con tu foto, tus redes y tu estilo en soy.cinammon.net/tu-nombre. Elige el nombre en Contenido y pulsa Publicar.',
      ),
      if (_b(st['oculta'])) ...[
        const SizedBox(height: 10),
        const _Aviso(icon: LucideIcons.eyeOff, color: Color(0xFFF87171), text: 'El equipo ha ocultado tu página. Abre un ticket si crees que es un error.'),
      ],
      if (st['can'] == false) ...[
        const SizedBox(height: 10),
        const _Aviso(icon: LucideIcons.mailCheck, color: C.amber, text: 'Para publicar, antes confirma tu correo o vincula tu Discord en los ajustes de tu cuenta.'),
      ],
      if (s.dirty) ...[
        const SizedBox(height: 10),
        _Aviso(icon: LucideIcons.circleDot, color: C.pink, text: 'Tienes cambios sin guardar.', action: TextButton(onPressed: s.saving ? null : s._save, child: const Text('Guardar'))),
      ],
      if (!wide) ...[
        const SectionTitle('Vista previa'),
        Center(child: SizedBox(width: 360, height: 600, child: _Movil(child: SoyVista(cfg: s.preview, visitas: (st['visitas'] as num?)?.toInt())))),
      ],
      if (exists) ...[
        const SectionTitle('Comparte tu página'),
        Box(
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
              child: QrImageView(data: url, size: 92, padding: EdgeInsets.zero),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SelectableText(url.replaceFirst('https://', ''), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.tonalIcon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: url));
                      toast(context, 'Enlace copiado');
                    },
                    icon: const Icon(LucideIcons.copy, size: 16),
                    label: const Text('Copiar enlace'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SoyPerfilScreen(nombre: s.alias))),
                    icon: const Icon(LucideIcons.eye, size: 16),
                    label: const Text('Ver como los demás'),
                  ),
                ]),
              ]),
            ),
          ]),
        ),
        const SectionTitle('Visitas'),
        Row(children: [
          Expanded(child: _Cifra(icon: LucideIcons.eye, n: '${st['visitas'] ?? 0}', t: 'en total')),
          const SizedBox(width: 10),
          Expanded(child: _Cifra(icon: LucideIcons.calendarDays, n: '${v14['n'] ?? 0}', t: 'en 14 días')),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _Cifra(icon: LucideIcons.smartphone, n: '${v14['movil'] ?? 0}', t: 'móvil')),
          const SizedBox(width: 10),
          Expanded(child: _Cifra(icon: LucideIcons.monitor, n: '${v14['pc'] ?? 0}', t: 'ordenador')),
          const SizedBox(width: 10),
          Expanded(child: _Cifra(icon: LucideIcons.tablet, n: '${v14['tablet'] ?? 0}', t: 'tableta')),
        ]),
        if (_l(st['dias']).isNotEmpty) ...[const SizedBox(height: 10), _Dias(dias: _l(st['dias']))],
      ],
      const SectionTitle('Tu plan'),
      Box(
        color: s.premium ? C.tint : null,
        child: Row(children: [
          IconTile(LucideIcons.gem, color: s.premium ? C.pink : C.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.premium ? 'Soy Premium' : 'Gratis', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              Text(
                s.premium
                    ? switch ('${st['porque']}') {
                        'pagado' => 'Pagado hasta el ${st['hasta'] ?? ''}',
                        'equipo' => 'Incluido por ser del equipo',
                        'vip' => 'Incluido con tu rango VIP',
                        'cliente' => 'Incluido por ser Cliente Premium',
                        'boost' => 'Incluido por mejorar el servidor',
                        _ => 'Activo',
                      }
                    : 'Puedes probar lo de Premium; en tu página solo se ve con el plan.',
                style: const TextStyle(color: C.muted, fontSize: 12.5),
              ),
            ]),
          ),
          if (!s.premium) TextButton(onPressed: () => openUrl(context, '${st['tienda']}'), child: const Text('Ver Premium')),
        ]),
      ),
    ]);
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icon, required this.color, required this.text, this.action});
  final IconData icon;
  final Color color;
  final String text;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
    decoration: BoxDecoration(color: color.withValues(alpha: .10), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: .4))),
    child: Row(children: [
      Icon(icon, color: color, size: 18),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5))),
      ?action,
    ]),
  );
}

class _Cifra extends StatelessWidget {
  const _Cifra({required this.icon, required this.n, required this.t});
  final IconData icon;
  final String n, t;
  @override
  Widget build(BuildContext context) => Box(
    padding: const EdgeInsets.all(12),
    child: Row(children: [
      Icon(icon, size: 18, color: C.pink),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(n, style: orbitron(size: 17, weight: 800)),
          Text(t, style: const TextStyle(color: C.muted, fontSize: 11.5)),
        ]),
      ),
    ]),
  );
}

/// Visitas de cada día (Premium): barras de los últimos 30 días.
class _Dias extends StatelessWidget {
  const _Dias({required this.dias});
  final List<Map<String, dynamic>> dias;
  @override
  Widget build(BuildContext context) {
    final max = dias.fold<int>(1, (a, d) => math.max(a, (d['n'] as num?)?.toInt() ?? 0));
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Últimos 30 días', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 10),
        SizedBox(
          height: 70,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final d in dias)
              Expanded(
                child: Tooltip(
                  message: '${d['d']}: ${d['n']}',
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    height: 4 + 66 * (((d['n'] as num?) ?? 0) / max),
                    decoration: BoxDecoration(color: C.pink.withValues(alpha: .75), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

/* ---------------------------------------------------------------- pestaña Contenido */

class _Contenido extends StatefulWidget {
  const _Contenido({required this.s});
  final _SoyScreenState s;
  @override
  State<_Contenido> createState() => _ContenidoState();
}

class _ContenidoState extends State<_Contenido> {
  _SoyScreenState get s => widget.s;
  late final alias = TextEditingController(text: s.alias);
  late final name = TextEditingController(text: '${s.cfg['name'] ?? ''}');
  late final bio = TextEditingController(text: '${s.cfg['bio'] ?? ''}');
  late final place = TextEditingController(text: '${s.cfg['place'] ?? ''}');
  late final enter = TextEditingController(text: '${s.cfg['enter'] ?? ''}');
  String? aliasMsg;
  bool aliasOk = true;
  Timer? _t;
  bool uploading = false;

  @override
  void dispose() {
    _t?.cancel();
    for (final c in [alias, name, bio, place, enter]) {
      c.dispose();
    }
    super.dispose();
  }

  void _checkAlias(String v) {
    s.changed(() => s.alias = v.trim().toLowerCase());
    _t?.cancel();
    setState(() => aliasMsg = null);
    if (v.trim().isEmpty) return;
    _t = Timer(const Duration(milliseconds: 400), () async {
      try {
        final j = await Api.i.get('/soy/nombre?alias=${Uri.encodeQueryComponent(v.trim().toLowerCase())}');
        if (mounted && alias.text == v) setState(() {
          aliasOk = j['libre'] == true;
          aliasMsg = aliasOk ? 'Está libre' : '${j['aviso'] ?? 'No se puede usar'}';
        });
      } catch (_) {}
    });
  }

  Future<void> _foto() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024, imageQuality: 90);
    if (x == null) return;
    setState(() => uploading = true);
    try {
      final j = await Api.i.multipart('/soy/subir', {'tipo': 'avatar'}, fileField: 'file', files: [File(x.path)]);
      s.changed(() {
        s.cfg['avatarFile'] = j['file'];
        s.cfg['avatar'] = 'propia';
      });
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = s.cfg;
    final links = _l(cfg['links']);
    final redes = {for (final r in _l(s.opc['redes'])) '${r['k']}': r};
    final maxL = (s.opc['maxEnlaces'] as num?)?.toInt() ?? 40;
    final freeL = (s.opc['enlacesGratis'] as num?)?.toInt() ?? 16;
    return _wrap([
      const SectionTitle('Tu enlace'),
      TextField(
        controller: alias,
        decoration: InputDecoration(
          prefixText: 'soy.cinammon.net/',
          labelText: tr('Nombre del enlace'),
          helperText: aliasMsg ?? 'De 2 a 20 letras sin acentos, números, guiones o guiones bajos.',
          helperStyle: TextStyle(color: aliasMsg == null ? C.muted : (aliasOk ? C.green : const Color(0xFFF87171))),
        ),
        autocorrect: false,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_-]')), LengthLimitingTextInputFormatter(20)],
        onChanged: _checkAlias,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Página pública'),
        subtitle: const Text('Si la apagas, nadie puede verla (tú sigues editándola).'),
        value: s.publica,
        onChanged: (v) => s.changed(() => s.publica = v),
      ),
      const SectionTitle('Sobre ti'),
      TextField(controller: name, maxLength: 32, decoration: InputDecoration(labelText: tr('Nombre que se ve')), onChanged: (v) => s.changed(() => cfg['name'] = v)),
      TextField(controller: bio, maxLength: 240, minLines: 2, maxLines: 5, decoration: InputDecoration(labelText: tr('Descripción')), onChanged: (v) => s.changed(() => cfg['bio'] = v)),
      TextField(controller: place, maxLength: 40, decoration: InputDecoration(labelText: tr('Lugar'), prefixIcon: Icon(LucideIcons.mapPin, size: 18)), onChanged: (v) => s.changed(() => cfg['place'] = v)),
      const SectionTitle('Foto'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final o in const [('cuenta', 'La de mi cuenta'), ('discord', 'La de Discord'), ('propia', 'Una mía'), ('ninguna', 'Sin foto')])
          ChoiceChip(
            label: Text(o.$2),
            selected: cfg['avatar'] == o.$1,
            onSelected: o.$1 == 'propia' && cfg['avatarFile'] == null ? (_) => _foto() : (_) => s.changed(() => cfg['avatar'] = o.$1),
          ),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        OutlinedButton.icon(onPressed: uploading ? null : _foto, icon: uploading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(LucideIcons.imageUp, size: 16), label: const Text('Subir una foto')),
        const SizedBox(width: 10),
        const Expanded(child: Text('JPG, PNG, WebP o GIF de hasta 7 MB.', style: TextStyle(color: C.muted, fontSize: 12))),
      ]),
      SectionTitle('Enlaces (${links.length}/$maxL)', trailing: TextButton.icon(onPressed: links.length >= maxL ? null : () => _editLink(null), icon: const Icon(LucideIcons.plus, size: 16), label: const Text('Añadir'))),
      if (!s.premium && links.length > freeL) _Aviso(icon: LucideIcons.gem, color: C.amber, text: 'Sin Premium se ven los $freeL primeros.'),
      if (links.isEmpty)
        const Padding(padding: EdgeInsets.all(12), child: Text('Aún no hay enlaces. Pon tus redes, tu Discord o tu web.', style: TextStyle(color: C.muted)))
      else
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: links.length,
          onReorderItem: (a, b) => s.changed(() {
            final l = (cfg['links'] as List);
            l.insert(b, l.removeAt(a));
          }),
          itemBuilder: (_, i) {
            final l = links[i];
            final r = _m(redes['${l['p']}']);
            final off = _b(l['off']);
            return Card(
              key: ValueKey('l$i${l['url']}'),
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                leading: ReorderableDragStartListener(index: i, child: const Icon(LucideIcons.gripVertical, color: C.muted)),
                title: Row(children: [
                  Icon(_netIcon('${l['p']}'), size: 16, color: _hex(r['color']) ?? C.text),
                  const SizedBox(width: 6),
                  Flexible(child: Text('${l['t'] ?? ''}'.isEmpty ? '${r['n'] ?? l['p']}' : '${l['t']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: off ? C.muted : null))),
                ]),
                subtitle: Text('${l['url']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: C.muted)),
                onTap: () => _editLink(i),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(tooltip: off ? 'Mostrar' : 'Ocultar', icon: Icon(off ? LucideIcons.eyeOff : LucideIcons.eye, size: 18), onPressed: () => s.changed(() => (cfg['links'] as List)[i]['off'] = !off)),
                  IconButton(tooltip: tr('Quitar'), icon: const Icon(LucideIcons.trash2, size: 18), onPressed: () => s.changed(() => (cfg['links'] as List).removeAt(i))),
                ]),
              ),
            );
          },
        ),
      const SectionTitle('Más cosas'),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Insignias de mi cuenta'), value: cfg['badges'] != false, onChanged: (v) => s.changed(() => cfg['badges'] = v)),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Contador de visitas'), value: cfg['views'] != false, onChanged: (v) => s.changed(() => cfg['views'] = v)),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Desde cuándo estoy en Cinammon'), value: _b(cfg['since']), onChanged: (v) => s.changed(() => cfg['since'] = v)),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Mi Discord en directo'),
        subtitle: Text(_b(_m(s.st!['cuenta'])['discord']) ? 'Tu estado y lo que estás haciendo.' : 'Vincula tu Discord en los ajustes de tu cuenta.'),
        value: _b(cfg['presence']),
        onChanged: _b(_m(s.st!['cuenta'])['discord']) ? (v) => s.changed(() => cfg['presence'] = v) : null,
      ),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Pantalla de entrada'), subtitle: const Text('Una frase que hay que tocar para entrar.'), value: _b(cfg['gate']), onChanged: (v) => s.changed(() => cfg['gate'] = v)),
      if (_b(cfg['gate'])) TextField(controller: enter, maxLength: 80, decoration: InputDecoration(labelText: tr('Frase de entrada'), hintText: tr('Toca para entrar')), onChanged: (v) => s.changed(() => cfg['enter'] = v)),
      if (cfg['song'] is Map) ...[
        const SectionTitle('Canción'),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const IconTile(LucideIcons.music),
          title: Text('${_m(cfg['song'])['t']}'),
          subtitle: Text('${_m(cfg['song'])['a']}'),
          trailing: IconButton(tooltip: tr('Quitar la canción'), icon: const Icon(LucideIcons.x), onPressed: () => s.changed(() => cfg['song'] = null)),
        ),
      ],
      if (_b(s.st!['exists'])) ...[
        const SectionTitle('Borrar'),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFF87171)),
          onPressed: _borrar,
          icon: const Icon(LucideIcons.trash2, size: 16),
          label: const Text('Borrar mi página'),
        ),
      ],
    ]);
  }

  Future<void> _borrar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Borrar tu página?'),
        content: const Text('Se borra tu página y su nombre queda libre para otra persona. No se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Borrar')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.i.post('/soy/borrar', {});
      if (!mounted) return;
      toast(context, 'Página borrada.');
      await s._load();
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  /// Añadir o cambiar un enlace: primero la red, luego la dirección y el texto del botón (sin texto = icono o vista previa).
  Future<void> _editLink(int? i) async {
    final cfg = s.cfg;
    final redes = _l(s.opc['redes']);
    final cur = i == null ? null : _m((cfg['links'] as List)[i]);
    String? p = cur?['p'] as String?;
    if (p == null) {
      p = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: .75,
          builder: (_, sc) {
            final groups = <String, List<Map<String, dynamic>>>{};
            for (final r in redes) {
              groups.putIfAbsent('${r['grupo']}', () => []).add(r);
            }
            return ListView(controller: sc, padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
              const Padding(padding: EdgeInsets.all(8), child: Text('¿Qué quieres añadir?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
              for (final g in groups.entries) ...[
                Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 6), child: Text(g.key, style: const TextStyle(color: C.muted, fontWeight: FontWeight.w700, fontSize: 12.5))),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final r in g.value)
                    ActionChip(
                      avatar: Icon(_netIcon('${r['k']}'), size: 16, color: _hex(r['color']) ?? C.text),
                      label: Text('${r['n']}'),
                      onPressed: () => Navigator.pop(ctx, '${r['k']}'),
                    ),
                ]),
              ],
            ]);
          },
        ),
      );
    }
    if (p == null || !mounted) return;
    final net = _m(redes.firstWhere((r) => r['k'] == p, orElse: () => {'k': p, 'n': p}));
    final copy = _copyNets.contains(p);
    final url = TextEditingController(text: '${cur?['url'] ?? ''}');
    final t = TextEditingController(text: '${cur?['t'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${net['n']}'),
        content: SizedBox(
          width: 420,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: url,
              autofocus: true,
              keyboardType: p == 'email' ? TextInputType.emailAddress : TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(labelText: p == 'email' ? 'Correo' : (copy ? 'Dirección de la cartera' : 'Enlace'), hintText: copy ? null : 'https://…'),
            ),
            const SizedBox(height: 10),
            TextField(controller: t, maxLength: 40, decoration: InputDecoration(labelText: tr('Texto del botón (opcional)'), helperText: tr('Sin texto se ve como icono o con su vista previa.'))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(cur == null ? 'Añadir' : 'Cambiar')),
        ],
      ),
    );
    final u = url.text.trim(), text = t.text.trim();
    url.dispose();
    t.dispose();
    if (ok != true || u.isEmpty) return;
    final l = <String, dynamic>{...?cur, 'p': p, 'url': u, 't': text, 'off': cur?['off'] ?? false, 'nv': cur?['nv'] ?? false, 'v': text.isEmpty && !copy};
    s.changed(() {
      final list = (cfg['links'] ??= <dynamic>[]) as List;
      if (i == null) {
        list.add(l);
      } else {
        list[i] = l;
      }
    });
    // Como en la web: sin texto, se busca la vista previa de la web del enlace
    if (text.isEmpty && !copy) {
      try {
        final j = await Api.i.post('/soy/enlace', {'p': p, 'url': u});
        if (j['url'] is String) l['url'] = j['url'];
        s.changed();
      } catch (e) {
        if (mounted) toast(context, '$e');
      }
    }
  }
}

/* ---------------------------------------------------------------- pestaña Estilo */

class _Estilo extends StatefulWidget {
  const _Estilo({required this.s});
  final _SoyScreenState s;
  @override
  State<_Estilo> createState() => _EstiloState();
}

class _EstiloState extends State<_Estilo> {
  _SoyScreenState get s => widget.s;
  bool uploading = false;

  Future<void> _fondo() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1920, maxHeight: 1920, imageQuality: 88);
    if (x == null) return;
    setState(() => uploading = true);
    try {
      final j = await Api.i.multipart('/soy/subir', {'tipo': 'fondo'}, fileField: 'file', files: [File(x.path)]);
      s.changed(() {
        final bg = (s.cfg['bg'] ??= <String, dynamic>{}) as Map;
        bg['file'] = j['file'];
        bg['type'] = 'archivo';
      });
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = s.cfg;
    final bg = (cfg['bg'] ??= <String, dynamic>{}) as Map;
    final o = s.opc;
    Widget pro(bool p) => p && !s.premium ? const Padding(padding: EdgeInsets.only(left: 6), child: Icon(LucideIcons.gem, size: 13, color: C.amber)) : const SizedBox();
    final order = [...((cfg['order'] as List?)?.map((e) => '$e') ?? _defaultOrder)];
    for (final k in _defaultOrder) {
      if (!order.contains(k)) order.add(k);
    }
    final partes = {for (final p in _l(o['partes'])) '${p['k']}': '${p['n']}'};
    return _wrap([
      const SectionTitle('Colores'),
      Wrap(spacing: 10, runSpacing: 10, children: [
        _ColorBtn(label: 'Fondo', color: _hex(bg['c1']), onPick: (c) => s.changed(() => bg['c1'] = _toHex(c))),
        _ColorBtn(label: 'Fondo 2', color: _hex(bg['c2']), onPick: (c) => s.changed(() => bg['c2'] = _toHex(c))),
        _ColorBtn(label: 'Detalles', color: _hex(cfg['accent']), onPick: (c) => s.changed(() => cfg['accent'] = _toHex(c))),
        _ColorBtn(label: 'Texto', color: _hex(cfg['text']), onPick: (c) => s.changed(() => cfg['text'] = _toHex(c))),
        _ColorBtn(label: 'Iconos', color: _hex(cfg['icon']), onPick: (c) => s.changed(() => cfg['icon'] = _toHex(c)), onClear: () => s.changed(() => cfg['icon'] = '')),
      ]),
      const SectionTitle('Fondo'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final t in const [('degradado', 'Degradado'), ('color', 'Un color'), ('patron', 'Dibujo'), ('archivo', 'Imagen')])
          ChoiceChip(label: Text(t.$2), selected: bg['type'] == t.$1, onSelected: t.$1 == 'archivo' && bg['file'] == null ? (_) => _fondo() : (_) => s.changed(() => bg['type'] = t.$1)),
      ]),
      if (bg['type'] == 'patron') ...[
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final p in _l(o['fondos'])) ChoiceChip(label: Text('${p['n']}'), selected: bg['pat'] == p['k'], onSelected: (_) => s.changed(() => bg['pat'] = p['k'])),
        ]),
      ],
      if (bg['type'] == 'archivo') ...[
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: uploading ? null : _fondo, icon: uploading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(LucideIcons.imageUp, size: 16), label: const Text('Subir otra imagen')),
        _Deslizador(label: 'Oscurecer', value: ((bg['dark'] as num?) ?? 35).toDouble(), max: 85, onChanged: (v) => s.changed(() => bg['dark'] = v.round())),
        const Text('Los vídeos de fondo se suben desde la web; en la app se ve la imagen o el color.', style: TextStyle(color: C.muted, fontSize: 12)),
      ],
      const SectionTitle('Tarjeta'),
      _Deslizador(label: 'Opacidad', value: ((cfg['card'] as num?) ?? 45).toDouble(), max: 95, onChanged: (v) => s.changed(() => cfg['card'] = v.round())),
      const SizedBox(height: 6),
      _Desplegable(
        label: 'Colocación',
        value: '${cfg['design'] ?? 'clasico'}',
        items: [for (final d in _l(o['colocaciones'])) ('${d['k']}', '${d['n']}', _b(d['pro']))],
        premium: s.premium,
        onChanged: (v) => s.changed(() => cfg['design'] = v),
      ),
      const SizedBox(height: 10),
      _Desplegable(
        label: 'Letra',
        value: '${cfg['font'] ?? 'Inter'}',
        items: [for (final f in _l(o['letras'])) ('${f['k']}', '${f['k']}', _b(f['pro']))],
        premium: s.premium,
        onChanged: (v) => s.changed(() => cfg['font'] = v),
      ),
      const SizedBox(height: 12),
      const Text('Foto', style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Wrap(spacing: 8, children: [
        ChoiceChip(label: const Text('Redonda'), selected: cfg['shape'] != 'cuadrada', onSelected: (_) => s.changed(() => cfg['shape'] = 'redonda')),
        ChoiceChip(label: const Text('Cuadrada'), selected: cfg['shape'] == 'cuadrada', onSelected: (_) => s.changed(() => cfg['shape'] = 'cuadrada')),
      ]),
      const SizedBox(height: 12),
      const Text('Alineación', style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Wrap(spacing: 8, children: [
        for (final a in const [('izquierda', 'Izquierda', LucideIcons.textAlignStart), ('centro', 'Centro', LucideIcons.textAlignCenter), ('derecha', 'Derecha', LucideIcons.textAlignEnd)])
          ChoiceChip(avatar: Icon(a.$3, size: 16), label: Text(a.$2), selected: (cfg['align'] ?? 'centro') == a.$1, onSelected: (_) => s.changed(() => cfg['align'] = a.$1)),
      ]),
      const SectionTitle('Botones'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final b in _l(o['botones'])) ChoiceChip(label: Text('${b['n']}'), selected: (cfg['btn'] ?? 'suave') == b['k'], onSelected: (_) => s.changed(() => cfg['btn'] = b['k'])),
      ]),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Iconos de un solo color'), subtitle: const Text('Apagado: cada red con su color.'), value: cfg['mono'] != false, onChanged: (v) => s.changed(() => cfg['mono'] = v)),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Iconos que brillan'), value: _b(cfg['glowIcons']), onChanged: (v) => s.changed(() => cfg['glowIcons'] = v)),
      const SectionTitle('Efecto del nombre'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final f in const [('ninguno', 'Ninguno', false), ('brillo', 'Brillo', false), ('degradado', 'Degradado', false), ('arcoiris', 'Arcoíris', false), ('glitch', 'Glitch', false), ('neon', 'Neón', true), ('oro', 'Oro', true), ('fuego', 'Fuego', true)])
          ChoiceChip(label: Row(mainAxisSize: MainAxisSize.min, children: [Text(f.$2), pro(f.$3)]), selected: (cfg['nameFx'] ?? 'brillo') == f.$1, onSelected: (_) => s.changed(() => cfg['nameFx'] = f.$1)),
      ]),
      const SectionTitle('Orden de las partes'),
      const Text('Arrastra para cambiar el orden.', style: TextStyle(color: C.muted, fontSize: 12.5)),
      const SizedBox(height: 6),
      ReorderableListView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        onReorderItem: (a, b) => s.changed(() {
          order.insert(b, order.removeAt(a));
          cfg['order'] = order;
        }),
        children: [
          for (var i = 0; i < order.length; i++)
            Card(
              key: ValueKey(order[i]),
              margin: const EdgeInsets.only(bottom: 4),
              child: ListTile(
                dense: true,
                leading: ReorderableDragStartListener(index: i, child: const Icon(LucideIcons.gripVertical, color: C.muted)),
                title: Text(partes[order[i]] ?? order[i]),
              ),
            ),
        ],
      ),
    ]);
  }
}

class _Deslizador extends StatelessWidget {
  const _Deslizador({required this.label, required this.value, required this.max, required this.onChanged});
  final String label;
  final double value, max;
  final ValueChanged<double> onChanged;
  @override
  Widget build(BuildContext context) => Row(children: [
    SizedBox(width: 92, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
    Expanded(child: Slider(value: value.clamp(0, max), max: max, divisions: max.round(), label: '${value.round()} %', onChanged: onChanged)),
    SizedBox(width: 44, child: Text('${value.round()} %', textAlign: TextAlign.right, style: const TextStyle(color: C.muted))),
  ]);
}

class _Desplegable extends StatelessWidget {
  const _Desplegable({required this.label, required this.value, required this.items, required this.premium, required this.onChanged});
  final String label, value;
  final List<(String, String, bool)> items;
  final bool premium;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: items.any((e) => e.$1 == value) ? value : null,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final e in items)
        DropdownMenuItem(
          value: e.$1,
          child: Row(children: [
            Flexible(child: Text(e.$2, overflow: TextOverflow.ellipsis)),
            if (e.$3 && !premium) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(LucideIcons.gem, size: 13, color: C.amber)),
          ]),
        ),
    ],
    onChanged: (v) => v == null ? null : onChanged(v),
  );
}

/// Botón de color con selector: muestras de color y código #rrggbb.
class _ColorBtn extends StatelessWidget {
  const _ColorBtn({required this.label, required this.color, required this.onPick, this.onClear});
  final String label;
  final Color? color;
  final ValueChanged<Color> onPick;
  final VoidCallback? onClear;

  static const _muestras = [
    '#000000', '#0a0908', '#1a0b2e', '#07070c', '#0b1026', '#123524', '#3f0f06', '#4a0618', '#06233f', '#334155',
    '#ffffff', '#f5efe4', '#ffe3f1', '#e6f3d0', '#ecf8f8', '#fff4cf', '#ec4899', '#a855f7', '#8ea2ff', '#22d3ee',
    '#5eead4', '#22c55e', '#bef264', '#facc15', '#fbbf24', '#fb923c', '#ff3b5f', '#f472b6', '#60a5fa', '#e8c05a',
  ];

  Future<void> _open(BuildContext context) async {
    final hex = TextEditingController(text: color == null ? '' : _toHex(color!));
    final c = await showDialog<Color>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: SizedBox(
          width: 340,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in _muestras)
                InkWell(
                  onTap: () => Navigator.pop(ctx, _hex(m)),
                  borderRadius: BorderRadius.circular(99),
                  child: Container(width: 30, height: 30, decoration: BoxDecoration(color: _hex(m), shape: BoxShape.circle, border: Border.all(color: Colors.white24))),
                ),
            ]),
            const SizedBox(height: 14),
            TextField(
              controller: hex,
              decoration: InputDecoration(labelText: tr('Código'), hintText: tr('#ec4899')),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')), LengthLimitingTextInputFormatter(7)],
              onSubmitted: (v) => Navigator.pop(ctx, _hex(v)),
            ),
          ]),
        ),
        actions: [
          if (onClear != null)
            TextButton(onPressed: () {
              Navigator.pop(ctx);
              onClear!();
            }, child: const Text('Automático')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, _hex(hex.text)), child: const Text('Poner')),
        ],
      ),
    );
    hex.dispose();
    if (c != null) onPick(c);
  }

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => _open(context),
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
      decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.white24)),
          child: color == null ? const Icon(LucideIcons.wandSparkles, size: 14, color: C.muted) : null,
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ]),
    ),
  );
}

/* ---------------------------------------------------------------- pestaña Plantillas */

/// Persona de ejemplo para las miniaturas (como en la web, nunca datos de nadie).
const _ejemplos = [
  {'name': 'Luna', 'bio': 'Directos de lunes a viernes', 'place': 'Sevilla', 'redes': ['tiktok', 'instagram', 'x', 'email'], 'btn': [('twitch', 'Mis directos'), ('youtube', 'Mis vídeos'), ('discord', 'Mi Discord')]},
  {'name': 'Nico', 'bio': 'Fotos, café y montaña', 'place': 'Bariloche', 'redes': ['pinterest', 'threads', 'telegram', 'linkedin'], 'btn': [('instagram', 'Mis fotos'), ('behance', 'Mi portfolio'), ('web', 'Mi web')]},
  {'name': 'Vera', 'bio': 'Hago música en mi cuarto', 'place': 'Bogotá', 'redes': ['tiktok', 'instagram', 'lastfm', 'youtube'], 'btn': [('spotify', 'Mi último tema'), ('soundcloud', 'Maquetas'), ('applemusic', 'Apple Music')]},
];

Map<String, dynamic> _muestra(Map<String, dynamic> c, int k) {
  final e = _ejemplos[k % _ejemplos.length];
  return {
    ...c,
    'name': e['name'],
    'bio': e['bio'],
    'place': e['place'],
    'avatar': 'ejemplo',
    'avatarUrl': null,
    'badgeList': const [],
    'links': [
      for (final p in e['redes'] as List) {'p': p, 'url': 'https://cinammon.net', 't': ''},
      for (final b in e['btn'] as List) {'p': (b as (String, String)).$1, 'url': 'https://cinammon.net', 't': b.$2},
    ],
  };
}

class _Plantillas extends StatefulWidget {
  const _Plantillas({required this.s});
  final _SoyScreenState s;
  @override
  State<_Plantillas> createState() => _PlantillasState();
}

class _PlantillasState extends State<_Plantillas> with AutomaticKeepAliveClientMixin {
  _SoyScreenState get s => widget.s;
  final q = TextEditingController();
  final scroll = ScrollController();
  List<Map<String, dynamic>> items = [], familias = [], colocaciones = [];
  String fam = '', cut = '', ver = '';
  bool gratis = false, busy = false, more = true;
  int page = 0, total = 0, cuantas = 0, _n = 0;
  String? error;
  Timer? _t;
  Map<String, dynamic>? antes; // el diseño de antes de probarse una plantilla
  String? probando;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.pixels > scroll.position.maxScrollExtent - 600) _next();
    });
    _reset();
  }

  @override
  void dispose() {
    _t?.cancel();
    q.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _reset() {
    items = [];
    page = 0;
    more = true;
    error = null;
    _n++;
    busy = false;
    _next();
  }

  Future<void> _next() async {
    if (busy || !more) return;
    final me = _n;
    setState(() => busy = true);
    try {
      final qs = {'page': '${page + 1}', if (fam.isNotEmpty) 'fam': fam, if (cut.isNotEmpty) 'cut': cut, if (gratis) 'gratis': '1', if (q.text.trim().isNotEmpty) 'q': q.text.trim(), if (ver.isNotEmpty) 'ver': ver};
      final d = await Api.i.get('/soy/plantillas?${Uri(queryParameters: qs).query}');
      if (!mounted || me != _n) return;
      setState(() {
        page++;
        items.addAll(_l(d['items']));
        more = d['more'] == true;
        total = (d['total'] as num?)?.toInt() ?? items.length;
        if (d['familias'] != null) familias = _l(d['familias']);
        if (d['colocaciones'] != null) colocaciones = _l(d['colocaciones']);
        if (d['cuantas'] != null) cuantas = (d['cuantas'] as num).toInt();
        busy = false;
      });
    } catch (e) {
      if (mounted && me == _n) setState(() {
        error = '$e';
        busy = false;
      });
    }
  }

  Future<void> _probar(Map<String, dynamic> o) async {
    Map<String, dynamic> c = _m(o['c']);
    if (o['fam'] == 'gente') {
      try {
        c = _m((await Api.i.post('/soy/plantillas/gente/usar', {'id': o['id']}))['config']);
      } catch (e) {
        if (mounted) toast(context, '$e');
        return;
      }
    }
    antes ??= {for (final k in _designKeys) if (s.cfg.containsKey(k)) k: _copy(s.cfg[k])};
    s.changed(() {
      for (final e in c.entries) {
        if (_designKeys.contains(e.key)) s.cfg[e.key] = _copy(e.value);
      }
    });
    setState(() => probando = '${o['n']}${_b(o['pro']) && !s.premium ? ' (Premium)' : ''}');
  }

  void _deshacer() {
    final a = antes;
    if (a == null) return;
    s.changed(() => s.cfg.addAll(a));
    setState(() {
      antes = null;
      probando = null;
    });
  }

  Future<void> _gente(String que, Map<String, dynamic> o) async {
    try {
      await Api.i.post('/soy/plantillas/gente/$que', {'id': o['id'], if (que == 'guardar') 'fav': !_b(o['fav'])});
      if (!mounted) return;
      toast(context, switch (que) {'guardar' => _b(o['fav']) ? 'Quitada de guardadas' : 'Guardada', 'quitar' => 'Descolgada', _ => 'Gracias. El equipo la revisará.'});
      setState(_reset);
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  Future<void> _colgar() async {
    final n = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Compartir mi diseño'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Se comparte el diseño que tienes guardado (sin tus textos, enlaces ni foto) para que otras personas lo usen.', style: TextStyle(color: C.muted, fontSize: 13)),
          const SizedBox(height: 10),
          TextField(controller: n, autofocus: true, maxLength: 32, decoration: InputDecoration(labelText: tr('Nombre del diseño'))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Compartir')),
        ],
      ),
    );
    final name = n.text.trim();
    n.dispose();
    if (ok != true) return;
    try {
      await Api.i.post('/soy/plantillas/gente/colgar', {'nombre': name});
      if (!mounted) return;
      toast(context, 'Diseño compartido');
      setState(() {
        ver = 'mios';
        _reset();
      });
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final gente = fam == 'gente';
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
            controller: q,
            decoration: InputDecoration(
              prefixIcon: const Icon(LucideIcons.search, size: 18),
              hintText: gente ? 'Buscar por nombre o persona' : 'Buscar plantilla (Medianoche, de cine, Cerezo…)',
              isDense: true,
              suffixIcon: q.text.isEmpty ? null : IconButton(icon: const Icon(LucideIcons.x, size: 16), onPressed: () => setState(() {
                q.clear();
                _reset();
              })),
            ),
            onChanged: (_) {
              _t?.cancel();
              _t = Timer(const Duration(milliseconds: 350), () => setState(_reset));
            },
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 38,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final f in [{'k': '', 'n': 'Todas'}, ...familias, {'k': 'gente', 'n': 'De la gente'}])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    avatar: f['colores'] == null
                        ? (f['k'] == 'gente' ? const Icon(LucideIcons.users, size: 15) : null)
                        : _Gama(colores: [for (final c in (f['colores'] as List)) _hex(c) ?? C.pink]),
                    label: Text('${f['n']}'),
                    selected: fam == f['k'],
                    onSelected: (_) => setState(() {
                      fam = '${f['k']}';
                      ver = '';
                      _reset();
                    }),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 6),
          Row(children: [
            if (!gente) ...[
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: cut,
                  isExpanded: true,
                  isDense: true,
                  decoration: InputDecoration(isDense: true, labelText: tr('Colocación')),
                  items: [const DropdownMenuItem(value: '', child: Text('Cualquiera')), for (final c in colocaciones) DropdownMenuItem(value: '${c['k']}', child: Text('${c['n']}'))],
                  onChanged: (v) => setState(() {
                    cut = v ?? '';
                    _reset();
                  }),
                ),
              ),
              const SizedBox(width: 8),
              FilterChip(label: const Text('Solo gratis'), selected: gratis, onSelected: (v) => setState(() {
                gratis = v;
                _reset();
              })),
            ] else ...[
              Expanded(
                child: Wrap(spacing: 6, children: [
                  for (final v in const [('', 'Más usadas'), ('nuevos', 'Nuevas'), ('guardados', 'Guardadas'), ('mios', 'Mías')])
                    ChoiceChip(label: Text(v.$2), selected: ver == v.$1, onSelected: (_) => setState(() {
                      ver = v.$1;
                      _reset();
                    })),
                ]),
              ),
              IconButton(tooltip: tr('Compartir mi diseño'), onPressed: _b(s.st!['exists']) ? _colgar : null, icon: const Icon(LucideIcons.share2)),
            ],
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 8, 2, 6),
            child: Text(
              '${_miles(total)} ${total == 1 ? 'plantilla' : 'plantillas'}',
              style: const TextStyle(color: C.muted, fontSize: 12.5),
            ),
          ),
          if (probando != null)
            _Aviso(
              icon: LucideIcons.shirt,
              color: C.pink,
              text: 'Te estás probando: $probando. Guarda para que se vea en tu página.',
              action: TextButton(onPressed: _deshacer, child: const Text('Deshacer')),
            ),
        ]),
      ),
      Expanded(
        child: error != null && items.isEmpty
            ? Center(child: Text(error!, style: const TextStyle(color: C.muted)))
            : items.isEmpty && !busy
                ? const Center(child: Text('No hay plantillas con esos filtros.', style: TextStyle(color: C.muted)))
                : GridView.builder(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 30),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 180, childAspectRatio: 390 / 720, crossAxisSpacing: 10, mainAxisSpacing: 12),
                    itemCount: items.length + (more ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i >= items.length) {
                        _next();
                        return const Center(child: Cargando());
                      }
                      final o = items[i];
                      return _Percha(
                        o: o,
                        sample: i,
                        premium: s.premium,
                        onTap: () => _probar(o),
                        onMenu: gente ? (que) => _gente(que, o) : null,
                      );
                    },
                  ),
      ),
    ]);
  }
}

String _miles(int n) => '$n'.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.');

class _Gama extends StatelessWidget {
  const _Gama({required this.colores});
  final List<Color> colores;
  @override
  Widget build(BuildContext context) => ClipOval(
    child: SizedBox(width: 16, height: 16, child: Row(children: [for (final c in colores.take(4)) Expanded(child: ColoredBox(color: c))])),
  );
}

/// Una plantilla: la página en pequeño con una persona de ejemplo, su nombre y si es de Premium.
class _Percha extends StatelessWidget {
  const _Percha({required this.o, required this.sample, required this.premium, required this.onTap, this.onMenu});
  final Map<String, dynamic> o;
  final int sample;
  final bool premium;
  final VoidCallback onTap;
  final void Function(String que)? onMenu;

  @override
  Widget build(BuildContext context) {
    final c = _m(o['c']);
    final pro = _b(o['pro']);
    return Material(
      color: C.card,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: RepaintBoundary(child: SoyVista(cfg: _muestra(c, sample), mini: true))),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${o['n']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  if (o['fam'] == 'gente')
                    Text('${o['de'] != null ? 'de ${o['de']} · ' : ''}${o['usos'] ?? 0} usos', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 11))
                  else if (pro)
                    Text(premium ? 'Premium' : 'Premium · puedes probarla', style: const TextStyle(color: C.amber, fontSize: 11, fontWeight: FontWeight.w600)),
                ]),
              ),
              if (onMenu != null)
                PopupMenuButton<String>(
                  icon: const Icon(LucideIcons.ellipsisVertical, size: 16),
                  padding: EdgeInsets.zero,
                  onSelected: onMenu,
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'guardar', child: Text(_b(o['fav']) ? 'Quitar de guardadas' : 'Guardar')),
                    if (_b(o['mio'])) const PopupMenuItem(value: 'quitar', child: Text('Descolgar')) else const PopupMenuItem(value: 'denunciar', child: Text('Denunciar')),
                  ],
                )
              else if (pro && !premium)
                const Padding(padding: EdgeInsets.only(right: 4), child: Icon(LucideIcons.gem, size: 14, color: C.amber)),
            ]),
          ),
        ]),
      ),
    );
  }
}
