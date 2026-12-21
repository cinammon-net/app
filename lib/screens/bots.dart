import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../lucide_nombres.dart';
import '../ui.dart';
import 'ajustes.dart';
import 'bots_extra.dart';
import 'bots_otros.dart';
import 'comandos_propios.dart';
import 'discord_ui.dart';
import 'plantillas.dart';
import '../i18n.dart';
import '../nieve.dart';

/// Los bots en la app (1.3.0, 2026-12-17): lo de bot.cinammon.net (portada, comandos y el dashboard de tus servidores)
/// con pantallas propias. API: /api/app/v1/bot (AppBotController en el panel), que habla con el bot como la web.

void irA(BuildContext context, Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

String fmt(num? n) {
  final s = (n ?? 0).round().toString();
  return s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
}

/// Respuesta del bot con error o sin Discord: lanza para que Loader enseñe el aviso.
Map<String, dynamic> botOk(Map<String, dynamic> d) {
  if (d['link'] == true) throw ApiError('Vincula tu Discord en Cuenta › Vincular Discord para gestionar el bot.');
  if (d['error'] != null && d['view'] == null && d['info'] == null) throw ApiError('${d['error']}');
  return d;
}

/// Lanzar una petición al bot y enseñar lo que diga. Devuelve la respuesta o null si falló.
Future<Map<String, dynamic>?> botPost(BuildContext context, String path, Map<String, dynamic> body, {String okMsg = 'Hecho. Ya se ve en Discord.'}) async {
  try {
    final r = await Api.i.post(path, body);
    if (!context.mounted) return r;
    if (r['link'] == true || r['error'] != null) {
      toast(context, '${r['error'] ?? 'Vincula tu Discord en Cuenta.'}');
      return null;
    }
    final notes = (r['notes'] as List?)?.map((e) => plainNote('$e')).where((e) => e.isNotEmpty).toList() ?? [];
    if (notes.isNotEmpty) {
      toast(context, notes.join(' · '));
    } else if (r['modal'] == null) {
      toast(context, r['ok'] is String ? '${r['ok']}' : okMsg);
    }
    return r;
  } catch (e) {
    if (context.mounted) toast(context, '$e');
    return null;
  }
}

/* ================================================================ portada */

class BotsScreen extends StatelessWidget {
  const BotsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bots de Cinammon')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/bot'),
      builder: (context, d, reload) {
        final st = dm(d['stats']);
        final bots = dl(d['bots']);
        final inv = dm(d['invites']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Bot de Discord',
              icon: LucideIcons.bot,
              title: 'Tus bots de Cinammon',
              sub: 'Configura el bot en tus servidores, crea comandos sin programar, pon música y noticias, y protege tu servidor. Todo sin salir de la app.',
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _Dato(LucideIcons.terminal, fmt(st['total']), 'comandos')),
                const SizedBox(width: 8),
                Expanded(child: _Dato(LucideIcons.server, fmt(st['guilds']), 'servidores')),
                const SizedBox(width: 8),
                Expanded(child: _Dato(LucideIcons.users, fmt(st['members']), 'miembros')),
              ],
            ),
            const SizedBox(height: 12),
            Box(
              color: C.tint,
              onTap: () => irA(context, const ServidoresBotScreen()),
              child: Row(
                children: [
                  const IconTile(LucideIcons.layoutDashboard),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tus servidores', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        Text('Bienvenidas, niveles, moderación, AutoMod, tickets… todo lo de /configurar.', style: TextStyle(color: C.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  Icon(LucideIcons.chevronRight, color: C.pink),
                ],
              ),
            ),
            const SectionTitle('Herramientas'),
            _Grid([
              _Atajo(LucideIcons.bookOpen, 'Comandos del bot', '${fmt(st['total'])} comandos', () => irA(context, const ComandosBotScreen())),
              _Atajo(LucideIcons.blocks, 'Comandos propios', 'Sin programar', () => irA(context, const ComandosPropiosScreen())),
              _Atajo(LucideIcons.music, 'Música', 'Cinammon Music', () => irA(context, const MusicaScreen())),
              _Atajo(LucideIcons.radio, 'Noticias', 'Cinammon Live', () => irA(context, const LiveScreen())),
              _Atajo(LucideIcons.shield, 'Security', 'Cinammon Security', () => irA(context, const SecurityScreen())),
              _Atajo(LucideIcons.copy, 'Plantillas', 'Servidores ya hechos', () => irA(context, const PlantillasScreen())),
              _Atajo(LucideIcons.activity, 'Shards', 'Estado de los bots', () => irA(context, const ShardsScreen())),
              _Atajo(LucideIcons.bellRing, 'Notificaciones', 'Cuándo te avisan', () => irA(context, const NotifBotScreen())),
              _Atajo(LucideIcons.calendarDays, 'Eventos', 'Los que organizas', () => irA(context, const EventosScreen())),
            ]),
            const SectionTitle('Los bots'),
            for (final b in bots)
              Box(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Avatar(url: b['avatar'] as String?, name: '${b['name']}', size: 42),
                        Positioned(right: -1, bottom: -1, child: _Punto(b['online'] == true ? C.green : C.muted)),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${b['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(
                            '${b['online'] == true ? 'En línea' : 'Sin conexión'} · ${fmt(b['guilds'])} servidores · ${fmt(b['members'])} miembros',
                            style: const TextStyle(color: C.muted, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    if (_inviteOf(inv, '${b['key']}') != null)
                      IconButton(
                        tooltip: tr('Añadir a un servidor'),
                        onPressed: () => openUrl(context, _inviteOf(inv, '${b['key']}')!, external: true),
                        icon: Icon(LucideIcons.plus, color: C.pink),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            if (inv['user'] != null)
              OutlinedButton.icon(
                onPressed: () => openUrl(context, '${inv['user']}', external: true),
                icon: const Icon(LucideIcons.userPlus, size: 18),
                label: const Text('Usar el bot en cualquier chat (añadir a mi cuenta)'),
              ),
          ],
        );
      },
    ),
  );

  String? _inviteOf(Map<String, dynamic> inv, String key) => switch (key) {
    'bot' => inv['bot'] as String?,
    'musica' => inv['musica'] as String?,
    'noticias' => inv['noticias'] as String?,
    'seguridad' => inv['seguridad'] as String?,
    _ => null,
  };
}

class _Dato extends StatelessWidget {
  const _Dato(this.icon, this.value, this.label);
  final IconData icon;
  final String value, label;
  @override
  Widget build(BuildContext context) => Box(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: C.pink),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: orbitron(size: 18, weight: 800)),
        ),
        Text(label, style: const TextStyle(color: C.muted, fontSize: 12)),
      ],
    ),
  );
}

class _Punto extends StatelessWidget {
  const _Punto(this.color);
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: C.card, width: 2),
    ),
  );
}

class _Atajo {
  const _Atajo(this.icon, this.title, this.sub, this.onTap);
  final IconData icon;
  final String title, sub;
  final VoidCallback onTap;
}

class _Grid extends StatelessWidget {
  const _Grid(this.items);
  final List<_Atajo> items;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cols = box.maxWidth > 720 ? 4 : 2;
      final w = (box.maxWidth - (cols - 1) * 8) / cols;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final a in items)
            SizedBox(
              width: w,
              child: Box(
                padding: const EdgeInsets.all(12),
                onTap: a.onTap,
                child: Row(
                  children: [
                    IconTile(a.icon, size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                          ),
                          Text(
                            a.sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: C.muted, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

/* ================================================================ todos los comandos del bot */

class ComandosBotScreen extends StatefulWidget {
  const ComandosBotScreen({super.key});
  @override
  State<ComandosBotScreen> createState() => _ComandosBotScreenState();
}

class _ComandosBotScreenState extends State<ComandosBotScreen> {
  String q = '', mod = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Comandos del bot')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/bot/comandos'),
      builder: (context, d, reload) {
        final mods = dl(d['mods']);
        final all = (d['cmds'] as List? ?? []).whereType<List>().toList();
        final qq = q.toLowerCase().trim();
        final list = all.where((c) => (mod.isEmpty || c[6] == mod) && (qq.isEmpty || '${c[0]} ${c[1]}'.toLowerCase().contains(qq))).toList();
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          itemCount: list.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    decoration: InputDecoration(hintText: tr('Buscar un comando'), prefixIcon: Icon(LucideIcons.search, size: 18)),
                    onChanged: (v) => setState(() => q = v),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _Filtro('Todos', mod.isEmpty, () => setState(() => mod = '')),
                        for (final m in mods) _Filtro('${m['title']} · ${m['n']}', mod == m['key'], () => setState(() => mod = '${m['key']}'), icon: lucideNombres['${m['icon']}']),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('${fmt(list.length)} comandos', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                  const SizedBox(height: 6),
                ],
              );
            }
            final c = list[i - 1];
            final etiquetas = [if (c[4] == 1) 'Staff', if (c[5] == 1) 'Music', if (c[5] == 2) 'Live', if (c[5] == 3) 'Crónicas', if (c[3] == 1 && c[5] == 0) 'En cualquier sitio'];
            return Box(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '/${c[0]}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontFamily: 'monospace', fontSize: 14),
                      ),
                      for (final e in etiquetas) Kicker(e),
                    ],
                  ),
                  if ('${c[1]}'.isNotEmpty) ...[const SizedBox(height: 4), Text('${c[1]}', style: const TextStyle(color: C.muted, fontSize: 13))],
                  if ('${c[2]}'.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${c[2]}',
                      style: const TextStyle(fontSize: 12.5, fontFamily: 'monospace', color: C.text),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    ),
  );
}

class _Filtro extends StatelessWidget {
  const _Filtro(this.label, this.on, this.onTap, {this.icon});
  final String label;
  final bool on;
  final VoidCallback onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: ChoiceChip(
      avatar: icon == null ? null : Icon(icon, size: 15, color: on ? Colors.white : C.muted),
      label: Text(label),
      selected: on,
      onSelected: (_) => onTap(),
      selectedColor: C.pink,
      labelStyle: TextStyle(color: on ? Colors.white : C.text, fontWeight: FontWeight.w700, fontSize: 12.5),
      showCheckmark: false,
    ),
  );
}

/* ================================================================ tus servidores */

class ServidoresBotScreen extends StatelessWidget {
  const ServidoresBotScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tus servidores')),
    body: Loader<Map<String, dynamic>>(
      load: () async {
        final d = await Api.i.get('/bot/servidores');
        if (d['link'] == true) return d;
        return botOk(d);
      },
      builder: (context, d, reload) {
        if (d['link'] == true) return const _VincularDiscord();
        final servers = dl(d['servers']);
        final pres = dm(d['presence']);
        final total = dm(d['totales'])['bot'] as num?;
        final otros = dl(d['otros']); // solo le llegan al Owner
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const Text('Los servidores donde está el bot de Cinammon y puedes gestionarlo (dueño, administrador o «Gestionar servidor»).', style: TextStyle(color: C.muted, fontSize: 13)),
            const SizedBox(height: 12),
            if (total != null) ...[
              Row(
                children: [
                  Expanded(child: _Dato(LucideIcons.server, fmt(total), 'servidores en total')),
                  const SizedBox(width: 8),
                  Expanded(child: _Dato(LucideIcons.lockOpen, fmt(servers.length), 'puedes entrar')),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (servers.isEmpty)
              Box(
                child: Column(
                  children: [
                    const Icon(LucideIcons.serverOff, size: 40, color: C.muted),
                    const SizedBox(height: 10),
                    const Text('Aún no tienes el bot en ningún servidor que gestiones.', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => openUrl(context, '${d['invite']}', external: true),
                      icon: const Icon(LucideIcons.plus, size: 18),
                      label: const Text('Añadir el bot a un servidor'),
                    ),
                  ],
                ),
              ),
            for (final s in servers) _ServidorFila(s: s, pres: dm(pres['${s['id']}'])),
            const SizedBox(height: 8),
            if (servers.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () => openUrl(context, '${d['invite']}', external: true),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Añadir el bot a otro servidor'),
              ),
            if (otros.isNotEmpty) ...[
              const SectionTitle('Sin acceso'),
              const Text('El bot está aquí, pero no gestionas el servidor en Discord.', style: TextStyle(color: C.muted, fontSize: 13)),
              const SizedBox(height: 10),
              for (final s in otros)
                Box(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Opacity(opacity: .55, child: _GuildIcon(url: s['icon'] as String?, name: '${s['name']}', size: 40)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${s['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: C.muted)),
                            Text('${fmt(s['members'])} miembros', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                          ],
                        ),
                      ),
                      const Icon(LucideIcons.lock, size: 18, color: C.muted),
                    ],
                  ),
                ),
            ],
          ],
        );
      },
    ),
  );
}

class _ServidorFila extends StatelessWidget {
  const _ServidorFila({required this.s, required this.pres});
  final Map<String, dynamic> s, pres;

  @override
  Widget build(BuildContext context) {
    final on = dm(s['on']);
    const nombres = {'bienvenidas': 'Bienvenidas', 'niveles': 'Niveles', 'gestos': 'Gestos', 'prefijo': 'Prefijo'};
    return Box(
      padding: const EdgeInsets.all(12),
      onTap: () => irA(context, ServidorBotScreen(g: '${s['id']}', name: '${s['name']}')),
      child: Row(
        children: [
          _GuildIcon(url: s['icon'] as String?, name: '${s['name']}', size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${s['name']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                    ),
                    if (s['official'] == true) ...[const SizedBox(width: 6), const Kicker('Oficial')],
                  ],
                ),
                Text('${fmt(s['members'])} miembros', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (final b in const [('musica', 'Music'), ('live', 'Live'), ('security', 'Security')]) _Chip(b.$2, pres[b.$1] == true),
                    for (final e in on.entries)
                      if (e.value == true) _Chip(nombres[e.key] ?? e.key, true, soft: true),
                  ],
                ),
              ],
            ),
          ),
          const Icon(LucideIcons.chevronRight, color: C.muted),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, this.on, {this.soft = false});
  final String text;
  final bool on, soft;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(color: soft ? const Color(0xFF1F1B18) : (on ? C.green.withValues(alpha: .14) : const Color(0xFF1F1B18)), borderRadius: BorderRadius.circular(20)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!soft) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: on ? C.green : C.muted, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
        ],
        Text(
          text,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: on || soft ? C.text : C.muted),
        ),
      ],
    ),
  );
}

class _GuildIcon extends StatelessWidget {
  const _GuildIcon({this.url, required this.name, this.size = 44});
  final String? url;
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: C.tintStrong, borderRadius: BorderRadius.circular(size * .3)),
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: size * .4),
      ),
    );
    if (url == null || url!.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .3),
      child: Image.network(url!.replaceAll('.gif', '.png'), width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback),
    );
  }
}

class _VincularDiscord extends StatelessWidget {
  const _VincularDiscord();
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const Icon(LucideIcons.link, size: 46, color: C.muted),
      const SizedBox(height: 12),
      const Text(
        'Vincula tu Discord',
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
      ),
      const SizedBox(height: 6),
      const Text(
        'El bot mira en Discord qué servidores puedes gestionar. Vincula tu cuenta de Discord y vuelve aquí.',
        textAlign: TextAlign.center,
        style: TextStyle(color: C.muted),
      ),
      const SizedBox(height: 16),
      Center(
        child: FilledButton.icon(onPressed: () => irA(context, const DiscordScreen()), icon: const Icon(LucideIcons.link, size: 18), label: const Text('Vincular Discord')),
      ),
    ],
  );
}

/* ================================================================ un servidor: resumen, ajustes, módulos y otros bots */

class ServidorBotScreen extends StatefulWidget {
  const ServidorBotScreen({super.key, required this.g, required this.name});
  final String g, name;
  @override
  State<ServidorBotScreen> createState() => _ServidorBotScreenState();
}

class _ServidorBotScreenState extends State<ServidorBotScreen> {
  Map<String, dynamic>? d;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = botOk(await Api.i.get('/bot/servidor?g=${widget.g}'));
      if (mounted) {
        setState(() {
          d = r;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = d;
    if (data == null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.name)),
        body: Center(
          child: error == null
              ? CircularProgressIndicator(color: C.pink)
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.cloudOff, size: 44, color: C.muted),
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: C.muted),
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: () => setState(() {
                          error = null;
                          load();
                        }),
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
        ),
      );
    }
    final official = data['official'] == true;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text('${dm(data['guild'])['name'] ?? widget.name}'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: C.pink,
            labelColor: C.text,
            unselectedLabelColor: C.muted,
            tabs: const [
              Tab(text: 'Resumen'),
              Tab(text: 'Ajustes'),
              Tab(text: 'Módulos'),
              Tab(text: 'Otros bots'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            RefreshIndicator(
              color: C.pink,
              onRefresh: load,
              child: _Resumen(d: data),
            ),
            _Ajustes(g: widget.g, d: data, official: official, reload: load),
            _Modulos(g: widget.g, d: data),
            _OtrosBots(g: widget.g, official: official),
          ],
        ),
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.d});
  final Map<String, dynamic> d;

  @override
  Widget build(BuildContext context) {
    final g = dm(d['guild']);
    final st = dm(d['stats']);
    final days = dl(st['days']);
    int sum(String k, [int from = 0]) => days.skip(from).fold(0, (a, x) => a + ((x[k] as num?)?.toInt() ?? 0));
    final top = dl(d['top']);
    final cmds = (st['cmds'] as List? ?? []);
    final banner = '${d['banner'] ?? ''}';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        if (banner.startsWith('https:'))
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 3.2,
              child: Stack(fit: StackFit.expand, children: [Image.network(banner, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox()), const NieveBanner()]),
            ),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            _GuildIcon(url: g['icon'] as String?, name: '${g['name']}', size: 54),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${g['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                  Text('${fmt(g['members'])} miembros · ${fmt(g['online'])} conectados', style: const TextStyle(color: C.muted, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, box) {
            final w = (box.maxWidth - 8) / 2;
            Widget t(IconData i, String l, int v, String sub) => SizedBox(
              width: w,
              child: _Tile(icon: i, label: l, value: fmt(v), sub: sub),
            );
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                t(LucideIcons.messageSquare, 'Mensajes', sum('m'), '${fmt(sum('m', 23))} en 7 días'),
                t(LucideIcons.logIn, 'Entradas', sum('j'), '${fmt(sum('l'))} salidas'),
                t(LucideIcons.terminal, 'Comandos usados', sum('c'), '30 días'),
                t(LucideIcons.blocks, 'Comandos del bot', (d['commands'] as num?)?.toInt() ?? 0, 'disponibles'),
              ],
            );
          },
        ),
        const SectionTitle('Mensajes por día'),
        Box(
          child: Barras(values: [for (final x in days) (x['m'] as num?)?.toDouble() ?? 0], labels: [for (final x in days) '${x['d']}']),
        ),
        if (st['since'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Se cuenta desde el ${_fecha('${st['since']}')}.', style: const TextStyle(color: C.muted, fontSize: 12)),
          ),
        if (top.isNotEmpty) ...[
          const SectionTitle('Más activos'),
          for (final (i, p) in top.indexed)
            Box(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    child: Text('${i + 1}', style: orbitron(size: 14, color: i < 3 ? C.pink : C.muted)),
                  ),
                  Avatar(url: p['avatar'] as String?, name: '${p['name']}', size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${p['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(minHeight: 5, value: ((p['into'] as num?) ?? 0) / math.max(1, ((p['next'] as num?) ?? 1)), color: C.pink, backgroundColor: C.line),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Nivel ${p['lvl']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                      Text('${fmt(p['msgs'])} mensajes', style: const TextStyle(color: C.muted, fontSize: 11.5)),
                    ],
                  ),
                ],
              ),
            ),
        ],
        if (cmds.isNotEmpty) ...[
          const SectionTitle('Comandos más usados'),
          Box(
            child: Column(
              children: [
                for (final c in cmds.take(10))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('/${c is List ? c[0] : (c is Map ? c['n'] ?? c['name'] : c)}', style: const TextStyle(fontFamily: 'monospace')),
                        ),
                        Text(fmt(c is List ? c[1] as num? : (c is Map ? (c['v'] ?? c['count']) as num? : 0)), style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

String _fecha(String ymd) {
  final t = DateTime.tryParse(ymd);
  if (t == null) return ymd;
  const meses = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];
  return '${t.day} de ${meses[t.month - 1]}';
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.value, required this.sub});
  final IconData icon;
  final String label, value, sub;
  @override
  Widget build(BuildContext context) => Box(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: C.pink),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: C.muted, fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(value, style: orbitron(size: 20, weight: 800)),
        Text(sub, style: const TextStyle(color: C.muted, fontSize: 11.5)),
      ],
    ),
  );
}

/// Barras sencillas (una por día), con el valor más alto encima.
class Barras extends StatelessWidget {
  const Barras({super.key, required this.values, this.labels = const [], this.height = 120, this.color});
  final List<double> values;
  final List<String> labels;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final top = values.fold<double>(0, math.max);
    if (top <= 0) {
      return SizedBox(
        height: 60,
        child: Center(
          child: Text('Todavía no hay datos.', style: TextStyle(color: C.muted.withValues(alpha: .9))),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Máximo: ${fmt(top)}', style: const TextStyle(color: C.muted, fontSize: 11.5)),
        const SizedBox(height: 6),
        SizedBox(
          height: height,
          child: CustomPaint(painter: _BarPainter(values, top, color ?? C.pink)),
        ),
        if (labels.length >= 2)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Text(_corta(labels.first), style: const TextStyle(color: C.muted, fontSize: 11)),
                const Spacer(),
                Text(_corta(labels.last), style: const TextStyle(color: C.muted, fontSize: 11)),
              ],
            ),
          ),
      ],
    );
  }

  String _corta(String ymd) {
    final t = DateTime.tryParse(ymd);
    return t == null ? ymd : '${t.day}/${t.month}';
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.v, this.top, this.color);
  final List<double> v;
  final double top;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (v.isEmpty) return;
    final w = size.width / v.length;
    final p = Paint()..color = color;
    for (var i = 0; i < v.length; i++) {
      final h = v[i] <= 0 ? 2.0 : math.max(3.0, v[i] / top * size.height);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(i * w + w * .15, size.height - h, w * .7, h), const Radius.circular(3)), p..color = v[i] <= 0 ? C.line : color);
    }
  }

  @override
  bool shouldRepaint(_BarPainter o) => o.v != v || o.color != color;
}

/* ---------------------------------------------------------------- ajustes rápidos (lo que guarda /dash/guardar) */

class _Ajustes extends StatefulWidget {
  const _Ajustes({required this.g, required this.d, required this.official, required this.reload});
  final String g;
  final Map<String, dynamic> d;
  final bool official;
  final Future<void> Function() reload;
  @override
  State<_Ajustes> createState() => _AjustesState();
}

class _AjustesState extends State<_Ajustes> with AutomaticKeepAliveClientMixin {
  late Map<String, dynamic> cfg;
  late TextEditingController welcomeText, prefix;
  bool saving = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    final c = dm(widget.d['cfg']);
    cfg = {
      'welcome': {...dm(c['welcome'])},
      'levels': {...dm(c['levels'])},
      'gestos': c['gestos'] == true,
      'afk': c['afk'] == true,
      'prefix': {...dm(c['prefix'])},
      'color': c['color'],
      'hideWeb': c['hideWeb'] == true,
    };
    welcomeText = TextEditingController(text: '${cfg['welcome']['text'] ?? ''}');
    prefix = TextEditingController(text: '${cfg['prefix']['value'] ?? '!'}');
  }

  List<Map<String, dynamic>> get channels => dl(widget.d['channels']);
  String chName(String? id) => id == null ? '' : '#${channels.firstWhere((c) => '${c['id']}' == id, orElse: () => {'name': 'canal'})['name']}';

  Future<String?> pickChannel(String title, String? current, {String none = 'Ninguno'}) async {
    final r = await pickOptions(
      context,
      title: title,
      options: [
        for (final c in channels)
          DOpt('${c['id']}', '#${c['name']}', desc: (c['category'] as String?)?.isNotEmpty == true ? c['category'] as String : null, on: '${c['id']}' == current, icon: LucideIcons.hash),
      ],
    );
    if (r == null) return current;
    return r.isEmpty ? '' : r.first;
  }

  Future<void> save() async {
    setState(() => saving = true);
    final w = cfg['welcome'] as Map, l = cfg['levels'] as Map, p = cfg['prefix'] as Map;
    final body = {
      'g': widget.g,
      'cfg': {
        'welcome': {'channel': w['channel'], 'on': w['on'] == true, 'text': welcomeText.text},
        'levels': {'on': l['on'] == true, 'channel': l['channel']},
        'gestos': cfg['gestos'],
        'afk': cfg['afk'],
        'prefix': {'value': prefix.text.trim(), 'on': p['on'] != false, 'auto': p['auto'] != false},
        'color': cfg['color'],
        'hideWeb': cfg['hideWeb'],
      },
    };
    final r = await botPost(context, '/bot/guardar', body, okMsg: 'Guardado. Ya se ve en Discord.');
    if (mounted) setState(() => saving = false);
    if (r != null) await widget.reload();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final w = cfg['welcome'] as Map, l = cfg['levels'] as Map, p = cfg['prefix'] as Map;
    final colors = (widget.d['colors'] as List? ?? []).whereType<List>().toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        if (widget.official)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text('En el servidor de Cinammon solo se cambia aquí el prefijo: lo demás lo llevan sus propios módulos.', style: TextStyle(color: C.muted, fontSize: 13)),
          ),
        if (!widget.official) ...[
          const SectionTitle('Bienvenidas'),
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Switch(
                  'Encendidas',
                  w['channel'] == null ? 'Elige antes un canal.' : 'Se mandan en ${chName(w['channel'] as String?)}.',
                  w['on'] == true && w['channel'] != null,
                  w['channel'] == null ? null : (v) => setState(() => w['on'] = v),
                ),
                _Campo('Canal', w['channel'] == null ? 'Elige un canal…' : chName(w['channel'] as String?), () async {
                  final c = await pickChannel('Canal de bienvenidas', w['channel'] as String?);
                  setState(() {
                    final had = w['channel'] != null;
                    w['channel'] = (c ?? '').isEmpty ? null : c;
                    if (!had && w['channel'] != null) w['on'] = true;
                  });
                }),
                const SizedBox(height: 10),
                TextField(
                  controller: welcomeText,
                  maxLength: 800,
                  minLines: 2,
                  maxLines: 6,
                  decoration: InputDecoration(labelText: tr('Mensaje'), hintText: '${w['placeholder'] ?? ''}', alignLabelWithHint: true),
                ),
                const Text('Puedes usar {usuario}, {servidor} y {miembros}.', style: TextStyle(color: C.muted, fontSize: 12)),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: dm(dm(widget.d['cfg'])['welcome'])['on'] == true ? () => botPost(context, '/bot/probar', {'g': widget.g}, okMsg: 'Tarjeta de prueba enviada.') : null,
                    icon: const Icon(LucideIcons.send, size: 16),
                    label: const Text('Probar conmigo'),
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('Niveles'),
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Switch('Encendidos', 'XP por escribir y tarjeta al subir de nivel. ${fmt(l['people'])} personas con XP.', l['on'] == true, (v) => setState(() => l['on'] = v)),
                _Campo('Dónde avisar al subir', l['channel'] == null ? 'En el canal donde se escribe' : chName(l['channel'] as String?), () async {
                  final c = await pickChannel('Canal de niveles', l['channel'] as String?, none: 'Donde se escribe');
                  setState(() => l['channel'] = (c ?? '').isEmpty ? null : c);
                }),
              ],
            ),
          ),
          const SectionTitle('Diversión'),
          Box(
            child: Column(
              children: [
                _Switch('Gestos', '«abrazo a @alguien», «*baila*»… con GIF, sin comandos.', cfg['gestos'] == true, (v) => setState(() => cfg['gestos'] = v)),
                _Switch('AFK', 'Avisa cuando mencionan a quien está ausente.', cfg['afk'] == true, (v) => setState(() => cfg['afk'] = v)),
              ],
            ),
          ),
        ],
        const SectionTitle('Comandos de texto'),
        Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Switch('Encendidos', 'Comandos escribiendo el prefijo delante, como ${prefix.text}ayuda.', p['on'] != false, (v) => setState(() => p['on'] = v)),
              _Switch('Sin prefijo', 'Algunos comandos funcionan escritos tal cual, como «nivel».', p['auto'] != false, (v) => setState(() => p['auto'] = v)),
              const SizedBox(height: 6),
              TextField(
                controller: prefix,
                maxLength: 5,
                decoration: InputDecoration(labelText: tr('Prefijo')),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
        if (!widget.official) ...[
          const SectionTitle('Aspecto'),
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Color de las tarjetas', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ColorDot(null, 'El de la temporada', cfg['color'] == null, () => setState(() => cfg['color'] = null)),
                    for (final c in colors)
                      _ColorDot('${c[0]}', '${c[1]}', '${cfg['color'] ?? ''}'.replaceAll('#', '').toUpperCase() == '${c[0]}'.toUpperCase(), () => setState(() => cfg['color'] = '${c[0]}')),
                  ],
                ),
                const SizedBox(height: 12),
                _Switch('Salir en la web de Cinammon', 'El servidor aparece en las listas públicas de Cinammon.', cfg['hideWeb'] != true, (v) => setState(() => cfg['hideWeb'] = !v)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: saving ? null : save,
          icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(LucideIcons.save, size: 18),
          label: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch(this.title, this.sub, this.value, this.onChanged);
  final String title, sub;
  final bool value;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
    subtitle: Text(sub, style: const TextStyle(color: C.muted, fontSize: 12.5)),
    value: value,
    activeThumbColor: C.pink,
    onChanged: onChanged,
  );
}

class _Campo extends StatelessWidget {
  const _Campo(this.label, this.value, this.onTap);
  final String label, value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1613),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: C.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(color: C.muted, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const Icon(LucideIcons.chevronsUpDown, size: 18, color: C.muted),
          ],
        ),
      ),
    ),
  );
}

class _ColorDot extends StatelessWidget {
  const _ColorDot(this.hex, this.name, this.on, this.onTap);
  final String? hex;
  final String name;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: name,
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: hex == null ? LinearGradient(colors: [C.pink, C.purple]) : null,
          color: hex == null ? null : discordColor(hex),
          border: Border.all(color: on ? Colors.white : Colors.transparent, width: 2.5),
        ),
        child: on ? const Icon(LucideIcons.check, size: 16, color: Colors.white) : null,
      ),
    ),
  );
}

/* ---------------------------------------------------------------- módulos: las páginas de /configurar */

const _iconosPagina = {
  'perfil': LucideIcons.userPen,
  'pais': LucideIcons.globe,
  'moderacion': LucideIcons.shield,
  'confesiones': LucideIcons.messageSquareLock,
  'comunidad': LucideIcons.users,
  'automatico': LucideIcons.clock,
  'economia': LucideIcons.coins,
  'canales': LucideIcons.hash,
  'directos': LucideIcons.radio,
  'ia': LucideIcons.sparkles,
  'bots': LucideIcons.bot,
  'tickets': LucideIcons.ticket,
  'salas': LucideIcons.doorOpen,
  'cmdcanal': LucideIcons.terminal,
  'autopost': LucideIcons.send,
  'gestores': LucideIcons.userCog,
  'paleta': LucideIcons.palette,
  'perfil-musica': LucideIcons.music,
  'perfil-noticias': LucideIcons.newspaper,
  'perfil-seguridad': LucideIcons.shieldCheck,
};

class _Modulos extends StatelessWidget {
  const _Modulos({required this.g, required this.d});
  final String g;
  final Map<String, dynamic> d;
  @override
  Widget build(BuildContext context) {
    final pages = dl(d['pages']);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        const Text('Lo mismo que /configurar en Discord. Cada cambio se guarda al momento.', style: TextStyle(color: C.muted, fontSize: 13)),
        const SizedBox(height: 10),
        for (final p in pages)
          Box(
            padding: const EdgeInsets.all(12),
            onTap: () => irA(context, PaginaBotScreen(g: g, p: '${p['value']}', title: '${p['label']}')),
            child: Row(
              children: [
                IconTile(_iconosPagina['${p['value']}'] ?? LucideIcons.settings, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${p['label']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      if (p['description'] != null)
                        Text(
                          '${p['description']}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: C.muted, fontSize: 12.5),
                        ),
                    ],
                  ),
                ),
                const Icon(LucideIcons.chevronRight, color: C.muted),
              ],
            ),
          ),
      ],
    );
  }
}

/// Una página de /configurar dibujada con los componentes que manda el bot.
class PaginaBotScreen extends StatefulWidget {
  const PaginaBotScreen({super.key, required this.g, required this.p, required this.title});
  final String g, p, title;
  @override
  State<PaginaBotScreen> createState() => _PaginaBotScreenState();
}

class _PaginaBotScreenState extends State<PaginaBotScreen> {
  Map<String, dynamic>? view;
  List<Map<String, dynamic>> channels = [], roles = [];
  String? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = await Api.i.get('/bot/pagina?g=${widget.g}&p=${widget.p}');
      if (r['view'] == null) throw ApiError('${r['error'] ?? 'No se pudo cargar.'}');
      if (mounted) {
        setState(() {
          view = dm(r['view']);
          channels = dl(r['channels']);
          roles = dl(r['roles']);
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> send(Map<String, dynamic> body) async {
    setState(() => busy = true);
    final r = await botPost(context, '/bot/accion', {'g': widget.g, 'p': widget.p, ...body});
    if (!mounted) return;
    setState(() => busy = false);
    if (r == null) return;
    if (r['view'] != null) setState(() => view = dm(r['view']));
    if (r['modal'] != null) {
      final m = dm(r['modal']);
      final fields = await discordModal(context, m);
      if (fields != null && mounted) await send({'id': '${m['custom_id']}', 'fields': fields});
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: view == null
        ? Center(
            child: error == null
                ? CircularProgressIndicator(color: C.pink)
                : Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: C.muted),
                    ),
                  ),
          )
        : RefreshIndicator(
            color: C.pink,
            onRefresh: load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                DiscordView(
                  view: view!,
                  channels: channels,
                  roles: roles,
                  busy: busy,
                  onAction: (c, values) => send({'id': '${c['custom_id']}', 'values': ?values, if (values != null) 'ctype': c['type']}),
                ),
              ],
            ),
          ),
  );
}

/* ---------------------------------------------------------------- otros bots en este servidor */

class _OtrosBots extends StatelessWidget {
  const _OtrosBots({required this.g, required this.official});
  final String g;
  final bool official;
  @override
  Widget build(BuildContext context) {
    final items = [
      (LucideIcons.music, 'Cinammon Music', 'Música y radio en tus canales de voz.', 'musica'),
      (LucideIcons.radio, 'Cinammon Live', 'Noticias y fútbol de cada país, por voz.', 'noticias'),
      (LucideIcons.shield, 'Cinammon Security', 'Antiataques, antirraid, antispam y verificación.', 'seguridad'),
      if (official) (LucideIcons.headphones, 'Nela', 'Soporte por voz del Club VIP.', 'nela'),
      if (official) (LucideIcons.pickaxe, 'Cinammon Crónicas', 'Minecraft: estado y jugadores.', 'minecraft'),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        for (final (icon, name, sub, b) in items)
          Box(
            padding: const EdgeInsets.all(12),
            onTap: () => irA(context, OtroBotScreen(g: g, b: b, title: name)),
            child: Row(
              children: [
                IconTile(icon, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(sub, style: const TextStyle(color: C.muted, fontSize: 12.5)),
                    ],
                  ),
                ),
                const Icon(LucideIcons.chevronRight, color: C.muted),
              ],
            ),
          ),
      ],
    );
  }
}

/* ================================================================ notificaciones */

class NotifBotScreen extends StatefulWidget {
  const NotifBotScreen({super.key});
  @override
  State<NotifBotScreen> createState() => _NotifBotScreenState();
}

class _NotifBotScreenState extends State<NotifBotScreen> {
  String? n;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notificaciones')),
    body: Loader<Map<String, dynamic>>(
      load: () async {
        final d = botOk(await Api.i.get('/bot/notif'));
        n = '${d['n']}';
        return d;
      },
      builder: (context, d, reload) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          const Text(
            'Cuándo te avisan los bots de Cinammon al mencionarte. Vale en todos los servidores: tu nombre sale igual, solo cambia si suena el aviso.',
            style: TextStyle(color: C.muted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          for (final l in dl(d['levels']))
            Box(
              color: n == l['key'] ? C.tint : null,
              padding: const EdgeInsets.all(12),
              onTap: () async {
                final k = '${l['key']}';
                final r = await botPost(context, '/bot/notif', {'n': k}, okMsg: 'Guardado.');
                if (r != null && mounted) setState(() => n = k);
              },
              child: Row(
                children: [
                  Icon(n == l['key'] ? LucideIcons.circleCheck : LucideIcons.circle, color: n == l['key'] ? C.pink : C.muted),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${l['label']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('${l['desc'] ?? ''}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
