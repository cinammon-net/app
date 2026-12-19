import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../lucide_nombres.dart';
import '../ui.dart';
import 'bots.dart';
import 'discord_ui.dart';
import '../i18n.dart';

/// Plantillas de servidor y jerarquías del staff (plantillas.cinammon.net) en la app (1.3.0, 2026-12-17).
/// Se miran aquí y se aplican en Discord con el código: /plantilla aplicar codigo:xxxx.

Future<void> _copiar(BuildContext context, String cmd) async {
  await Clipboard.setData(ClipboardData(text: cmd));
  if (context.mounted) toast(context, 'Copiado: $cmd');
}

class PlantillasScreen extends StatefulWidget {
  const PlantillasScreen({super.key});
  @override
  State<PlantillasScreen> createState() => _PlantillasScreenState();
}

class _PlantillasScreenState extends State<PlantillasScreen> {
  String q = '', cat = '';
  int shown = 40;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Plantillas'),
        bottom: TabBar(
          indicatorColor: C.pink,
          labelColor: C.text,
          unselectedLabelColor: C.muted,
          tabs: const [
            Tab(text: 'Servidores'),
            Tab(text: 'Jerarquías del staff'),
          ],
        ),
      ),
      body: Loader<Map<String, dynamic>>(
        load: () => Api.i.get('/bot/plantillas'),
        builder: (context, d, reload) => TabBarView(children: [_servidores(d), _jerarquias(dm(d['jer']))]),
      ),
    ),
  );

  Widget _servidores(Map<String, dynamic> d) {
    final all = dl(d['items']);
    final cats = (d['cats'] as List? ?? []).map((e) => '$e').toList();
    final qq = q.toLowerCase().trim();
    final list = all.where((t) => (cat.isEmpty || t['category'] == cat) && (qq.isEmpty || '${t['name']} ${t['category']} ${t['code']}'.toLowerCase().contains(qq))).toList();
    final st = dm(d['stats']);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      itemCount: list.take(shown).length + 2,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${fmt(all.length)} plantillas con canales, categorías, roles y permisos ya hechos. Elige una, copia su código y el bot monta tu servidor. Usadas ${fmt(st['applied'] as num?)} veces.',
                style: const TextStyle(color: C.muted, fontSize: 13),
              ),
              const SizedBox(height: 10),
              TextField(
                decoration: InputDecoration(hintText: tr('Buscar: gaming, rol, tienda…'), prefixIcon: Icon(LucideIcons.search, size: 18)),
                onChanged: (v) => setState(() {
                  q = v;
                  shown = 40;
                }),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final c in ['', ...cats])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(c.isEmpty ? 'Todas' : c),
                          selected: cat == c,
                          showCheckmark: false,
                          selectedColor: C.pink,
                          labelStyle: TextStyle(color: cat == c ? Colors.white : C.text, fontWeight: FontWeight.w700, fontSize: 12.5),
                          onSelected: (_) => setState(() {
                            cat = c;
                            shown = 40;
                          }),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          );
        }
        if (i == list.take(shown).length + 1) {
          return list.length > shown ? TextButton(onPressed: () => setState(() => shown += 40), child: Text('Ver más (${fmt(list.length - shown)})')) : const SizedBox(height: 8);
        }
        final t = list[i - 1];
        return Box(
          padding: const EdgeInsets.all(12),
          onTap: () => irA(context, PlantillaScreen(code: '${t['code']}', name: '${t['name']}')),
          child: Row(
            children: [
              IconTile(lucideNombres['${t['icon_name']}'] ?? LucideIcons.layoutTemplate, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${t['name']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${t['category']} · ${t['channels']} canales · ${t['roles']} roles',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: C.muted, fontSize: 12.5),
                    ),
                    if (((t['uses'] as num?) ?? 0) > 0)
                      Text(
                        'Usada ${fmt(t['uses'] as num?)} ${t['uses'] == 1 ? 'vez' : 'veces'}',
                        style: TextStyle(color: C.pink, fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                  ],
                ),
              ),
              const Icon(LucideIcons.chevronRight, color: C.muted),
            ],
          ),
        );
      },
    );
  }

  Widget _jerarquias(Map<String, dynamic> j) {
    final items = dl(j['items']);
    final tiers = dl(j['tiers']);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        const Text(
          'Solo la escalera del staff, sin tocar el resto del servidor. El bot crea los rangos en orden, con los permisos de cada nivel y, si quieres, una categoría Staff donde cada rango ve sus canales.',
          style: TextStyle(color: C.muted, fontSize: 13),
        ),
        const SizedBox(height: 8),
        if (tiers.isNotEmpty)
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Niveles', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                for (final t in tiers)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 5),
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(color: discordColor(t['color']), shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${t['name']}: ',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                TextSpan(
                                  text: '${t['does']}',
                                  style: const TextStyle(color: C.muted),
                                ),
                              ],
                            ),
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        for (final h in items)
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconTile(lucideNombres['${h['icon_name']}'] ?? LucideIcons.shield, size: 38),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${h['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${h['category'] ?? ''} · ${dl(h['ranks']).length} rangos', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ],
                ),
                if ((h['about'] ?? '') != '')
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('${h['about']}', style: const TextStyle(fontSize: 13)),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final r in dl(h['ranks']))
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: discordColor(r['color']).withValues(alpha: .16), borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          '${r['name']}',
                          style: TextStyle(color: discordColor(r['color'], C.text), fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () => _copiar(context, '/plantilla jerarquia aplicar codigo:${h['code']}'),
                    icon: const Icon(LucideIcons.copy, size: 16),
                    label: Text('Copiar /plantilla jerarquia aplicar codigo:${h['code']}', overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class PlantillaScreen extends StatelessWidget {
  const PlantillaScreen({super.key, required this.code, required this.name});
  final String code, name;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(name)),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/bot/plantillas/$code'),
      builder: (context, t, reload) {
        final cmd = '/plantilla aplicar codigo:${t['code']}';
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            Row(
              children: [
                IconTile(lucideNombres['${t['icon_name']}'] ?? LucideIcons.layoutTemplate),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${t['name']}', style: orbitron(size: 17, weight: 800)),
                      Text('${t['category']} · de ${t['by']}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final (v, l) in [(t['categories'], 'categorías'), (t['channels'], 'canales'), (t['roles'], 'roles')])
                  Expanded(
                    child: Box(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        children: [
                          Text(fmt(v as num?), style: orbitron(size: 18)),
                          Text(l, style: const TextStyle(color: C.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Box(
              color: C.tint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Cómo usarla', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  const Text('En tu servidor escribe este comando. El bot te enseña qué va a crear antes de hacerlo.', style: TextStyle(color: C.muted, fontSize: 12.5)),
                  const SizedBox(height: 8),
                  FilledButton.icon(onPressed: () => _copiar(context, cmd), icon: const Icon(LucideIcons.copy, size: 17), label: Text(cmd)),
                ],
              ),
            ),
            const SectionTitle('Canales'),
            for (final c in dl(t['tree']))
              Box(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if ('${c['cat'] ?? ''}'.isNotEmpty)
                      Text(
                        '${c['cat']}'.toUpperCase(),
                        style: const TextStyle(color: C.muted, fontWeight: FontWeight.w800, fontSize: 11.5, letterSpacing: .6),
                      ),
                    const SizedBox(height: 4),
                    for (final it in dl(c['items']))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2.5),
                        child: Row(
                          children: [
                            Icon(
                              switch ('${it['kind']}') {
                                'voz' => LucideIcons.volume2,
                                'anuncios' => LucideIcons.megaphone,
                                'foro' => LucideIcons.messagesSquare,
                                _ => LucideIcons.hash,
                              },
                              size: 15,
                              color: C.muted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text('${it['name']}', maxLines: 1, overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            const SectionTitle('Roles'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final r in dl(t['roleList']))
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: C.card,
                      border: Border.all(color: C.line),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(color: discordColor(r['color']), shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Text('${r['name']}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
}
