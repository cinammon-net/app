import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import '../nombres.dart';

import '../ui.dart';
import 'discord_ui.dart';
import '../i18n.dart';
import '../nieve.dart';

/// Mensajes de ticket con lo mismo que la web de tickets (2026-12-17, «que se vean igual en la web y en la app,
/// pero con el diseño de la app»): foto con marco de Discord, nombre con el color de su rol, insignia del servidor,
/// rol del equipo, menciones con color, emojis propios, reacciones, GIF y los avisos del bot en su sitio.
/// Los datos vienen del panel (AppTicketLook): `discord` en el ticket y `dc`, `reactions`, `gifs` en cada mensaje.
class TicketLook {
  TicketLook(Map<String, dynamic>? d)
    : users = _maps(d?['names'], d?['mentions']),
      roles = _roleMap(d?['roles']),
      bot = dm(d?['bot']),
      owner = d?['owner'] is Map ? dm(d!['owner']) : null;

  final Map<String, Map<String, dynamic>> users, roles;
  final Map<String, dynamic> bot;
  final Map<String, dynamic>? owner;

  static Map<String, Map<String, dynamic>> _maps(dynamic names, dynamic men) {
    final out = <String, Map<String, dynamic>>{};
    if (names is Map) {
      names.forEach((k, v) => out['$k'] = {'name': '$v', if (men is Map && men[k] is Map) 'c1': men[k]['c1']});
    }
    return out;
  }

  static Map<String, Map<String, dynamic>> _roleMap(dynamic r) =>
      r is Map ? r.map((k, v) => MapEntry('$k', v is Map ? v.cast<String, dynamic>() : <String, dynamic>{})) : {};

  /// Avisos del bot en el hilo (tarjeta del ticket, «nuevo ticket para…», «X se encarga…»).
  List<Map<String, dynamic>> get botMessages => dl(bot['messages']);
  Map<String, dynamic> get botProfile => dm(bot['profile']);
}

/// «Hoy · 22:56», «Ayer · 9:05» o «17/12 · 22:56», como en la web.
String cuando(String? iso) {
  final t = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  if (t == null) return '';
  final now = DateTime.now();
  final hm = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  final d0 = DateTime(now.year, now.month, now.day);
  final d1 = DateTime(t.year, t.month, t.day);
  final diff = d0.difference(d1).inDays;
  if (diff == 0) return 'Hoy · $hm';
  if (diff == 1) return 'Ayer · $hm';
  return '${t.day}/${t.month}${t.year != now.year ? '/${t.year}' : ''} · $hm';
}

/// Foto de Discord con su marco (decoración) encima, como en Discord y en la web.
class DcAvatar extends StatelessWidget {
  const DcAvatar({super.key, this.url, this.decoration, required this.name, this.size = 40});
  final String? url, decoration;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final deco = decoration;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Avatar(url: url, name: name, size: size),
          if (deco != null)
            Positioned(
              left: -size * .1,
              top: -size * .1,
              child: IgnorePointer(
                child: Image.network(deco, width: size * 1.2, height: size * 1.2, errorBuilder: (_, _, _) => const SizedBox.shrink()),
              ),
            ),
        ],
      ),
    );
  }
}

/// Nombre con el color de su rol (degradado si el rol lo tiene).
class DcName extends StatelessWidget {
  const DcName(this.name, {super.key, this.c1, this.c2, this.size = 14.5, this.foto});
  final Object? foto;
  final String name;
  final String? c1, c2;
  final double size;

  @override
  Widget build(BuildContext context) {
    final a = DiscordText.hex(c1), b = DiscordText.hex(c2);
    if (foto != null && Nombres.i.busca(name, foto) != null) return Nombre(name, foto: foto, style: TextStyle(fontWeight: FontWeight.w800, fontSize: size, color: a ?? C.text));
    final t = Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontWeight: FontWeight.w800, fontSize: size, color: a ?? C.text),
    );
    if (a == null || b == null) return t;
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => LinearGradient(colors: [a, b]).createShader(r),
      child: t,
    );
  }
}

/// Un mensaje del ticket (o un aviso del bot).
class TicketMessage extends StatelessWidget {
  const TicketMessage({
    super.key,
    required this.look,
    this.dc,
    required this.name,
    this.avatar,
    required this.text,
    this.images = const [],
    this.at,
    this.team = false,
    this.bot = false,
    this.reactions = const [],
    this.gifs = const [],
    this.links = const [],
  });

  final TicketLook look;
  final Map<String, dynamic>? dc;
  final String name;
  final String? avatar, at;
  final String text;
  final List<String> images;
  final bool team, bot;
  final List<Map<String, dynamic>> reactions, gifs, links;

  @override
  Widget build(BuildContext context) {
    final p = dc ?? const <String, dynamic>{};
    final shown = '${p['name'] ?? name}';
    final badge = p['badge'] as String?;
    final tag = p['tag'] as String?;
    final role = (team || bot) ? p['role'] as String? : null;
    final roleColor = DiscordText.hex(p['role_color']) ?? C.pink;
    final header = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: [
        GestureDetector(
          onTap: dc == null ? null : () => _perfil(context, p, shown),
          child: DcName(shown, c1: p['c1'] as String?, c2: p['c2'] as String?, foto: p['avatar'] ?? avatar),
        ),
        if (bot)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(color: const Color(0xFF5865F2), borderRadius: BorderRadius.circular(4)),
            child: const Text('APP', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
        if (tag != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .06), borderRadius: BorderRadius.circular(6), border: Border.all(color: C.line)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (badge != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Image.network(badge, width: 13, height: 13, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                  ),
                Text(tag, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: C.text)),
              ],
            ),
          ),
        if (role != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(999), border: Border.all(color: roleColor.withValues(alpha: .8))),
            child: Text(role, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: roleColor)),
          ),
        Text(cuando(at), style: const TextStyle(color: C.muted, fontSize: 11.5)),
      ],
    );

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
      decoration: BoxDecoration(
        color: team ? C.tint : (bot ? Colors.white.withValues(alpha: .02) : C.card),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: team ? C.pink.withValues(alpha: .35) : C.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: dc == null ? null : () => _perfil(context, p, shown),
            child: DcAvatar(url: (p['avatar'] as String?) ?? avatar, decoration: p['decoration'] as String?, name: shown, size: 38),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                if (text.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: DiscordText(text, size: 14.5, skipTitle: false, users: look.users, roleMap: look.roles),
                  ),
                for (final u in images)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: GestureDetector(
                      onTap: () => openUrl(context, u),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 320),
                          child: Image.network(u, fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                        ),
                      ),
                    ),
                  ),
                for (final g in gifs)
                  if ((g['image'] ?? g['video']) != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: GestureDetector(
                        onTap: () => openUrl(context, '${g['url'] ?? g['video'] ?? g['image']}'),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: g['image'] != null
                              ? Image.network('${g['image']}', height: 180, fit: BoxFit.cover, errorBuilder: (_, _, _) => _gifLink(g))
                              : _gifLink(g),
                        ),
                      ),
                    ),
                if (links.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final l in links)
                          OutlinedButton.icon(
                            onPressed: () => openUrl(context, '${l['url']}'),
                            icon: const Icon(LucideIcons.externalLink, size: 15),
                            label: Text('${l['label'] ?? 'Abrir'}'),
                          ),
                      ],
                    ),
                  ),
                if (reactions.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        for (final r in reactions)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(color: C.pink.withValues(alpha: .10), borderRadius: BorderRadius.circular(8), border: Border.all(color: C.pink.withValues(alpha: .35))),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if ((r['id'] ?? '') != '')
                                  Image.network('https://cdn.discordapp.com/emojis/${r['id']}.${r['a'] == true ? 'gif' : 'png'}?size=48', width: 16, height: 16)
                                else
                                  Text('${r['e']}', style: const TextStyle(fontSize: 14)),
                                const SizedBox(width: 4),
                                Text('${r['n'] ?? 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _gifLink(Map<String, dynamic> g) => Container(
    padding: const EdgeInsets.all(10),
    color: C.card,
    child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(LucideIcons.film, size: 16), SizedBox(width: 6), Text('GIF')]),
  );

  /// Tarjeta de perfil al tocar el nombre o la foto (como en la web): portada, roles y desde cuándo está en Discord.
  static void _perfil(BuildContext context, Map<String, dynamic> p, String shown) {
    final roles = dl(p['roles']);
    final banner = p['banner'] as String?;
    final accent = DiscordText.hex(p['accent']) ?? C.pink;
    showModalBottomSheet(
      context: context,
      backgroundColor: C.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 150,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      bottom: 40,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                        child: Stack(fit: StackFit.expand, children: [banner != null ? Image.network(banner, fit: BoxFit.cover, errorBuilder: (_, _, _) => Container(color: accent)) : Container(color: accent), if (banner != null) const NieveBanner()]),
                      ),
                    ),
                    Positioned(
                      left: 18,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: C.card, shape: BoxShape.circle),
                        child: DcAvatar(url: p['avatar'] as String?, decoration: p['decoration'] as String?, name: shown, size: 76),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DcName(shown, c1: p['c1'] as String?, c2: p['c2'] as String?, size: 19, foto: p['avatar']),
                    if (p['username'] != null) Text('${p['username']}', style: const TextStyle(color: C.muted)),
                    if (p['title'] != null)
                      Padding(padding: const EdgeInsets.only(top: 6), child: Text('${p['title']}', style: TextStyle(color: C.pink, fontWeight: FontWeight.w700))),
                    if (p['since'] != null) ...[
                      const SizedBox(height: 12),
                      const Text('EN DISCORD DESDE', style: TextStyle(color: C.muted, fontSize: 11, fontWeight: FontWeight.w800)),
                      Text('${p['since']}'),
                    ],
                    if (roles.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text('ROLES', style: TextStyle(color: C.muted, fontSize: 11, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final r in roles)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .05), borderRadius: BorderRadius.circular(6), border: Border.all(color: C.line)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(width: 9, height: 9, decoration: BoxDecoration(color: DiscordText.hex(r['c']) ?? const Color(0xFF99AAB5), shape: BoxShape.circle)),
                                  const SizedBox(width: 5),
                                  Text('${r['n']}', style: const TextStyle(fontSize: 12.5)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
