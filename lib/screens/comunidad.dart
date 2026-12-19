import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import 'bots.dart';
import 'ayuda.dart';
import 'dudas.dart';
import 'participa.dart';
import 'partners.dart';
import 'promo.dart';
import 'social.dart';
import '../i18n.dart';

/// Comunidad: tus comunidades partner (nivel, puntos, puesto), alianzas que has subido y niveles.
class ComunidadScreen extends StatelessWidget {
  const ComunidadScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Comunidad', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/community'),
      builder: (context, d, reload) {
        final list = (d['communities'] as List? ?? []).cast<Map<String, dynamic>>();
        final mine = list.where((c) => c['mine'] == true).toList();
        final uploaded = list.where((c) => c['mine'] != true).toList();
        final al = d['alliances'] as Map<String, dynamic>?;
        final levels = (d['levels'] as List? ?? []).cast<Map<String, dynamic>>();
        void ir(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w)).then((_) => reload());
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // Por temas (1.8.5, «pq no ponerlas ahí bien organizadas»)
            for (final (titulo, cuadros) in [
              ('Participa', [
                _Acceso(icon: LucideIcons.lightbulb, title: 'Sugerencias', sub: 'Propón y vota ideas', onTap: () => ir(const SugerenciasScreen())),
                _Acceso(icon: LucideIcons.messageCircleQuestion, title: 'Dudas', sub: 'Pregunta y ayuda', onTap: () => ir(const DudasScreen())),
                _Acceso(icon: LucideIcons.star, title: 'Reseñas', sub: 'Opina de Cinammon', onTap: () => ir(const ResenasScreen())),
                _Acceso(icon: LucideIcons.bug, title: 'Reportar un fallo', sub: 'Avísanos si algo falla', onTap: () => ir(const FallosScreen())),
                _Acceso(icon: LucideIcons.idCard, title: 'Únete al equipo', sub: 'Postulaciones', onTap: () => ir(const UneteEquipoScreen())),
                if (d['friend'] == true) _Acceso(icon: LucideIcons.handHeart, title: 'Rincón de Amigos', sub: 'Notas y deseos', onTap: () => ir(const RinconScreen())),
              ]),
              ('Discord', [
                _Acceso(icon: LucideIcons.bot, title: 'Bots de Discord', sub: 'Configura, música, comandos', onTap: () => ir(const BotsScreen())),
                _Acceso(icon: LucideIcons.trophy, title: 'Ranking', sub: 'Niveles del Discord', onTap: () => ir(const RankingScreen())),
                _Acceso(icon: LucideIcons.gem, title: 'Boosters', sub: 'Quién mejora el Discord', onTap: () => ir(const BoostersScreen())),
                _Acceso(icon: LucideIcons.tag, title: 'Etiqueta', sub: 'Ventajas por llevarla', onTap: () => ir(const EtiquetaScreen())),
                _Acceso(icon: LucideIcons.userPlus, title: 'Invitaciones', sub: 'Quién trae gente', onTap: () => ir(const InvitacionesScreen())),
                _Acceso(icon: LucideIcons.heart, title: 'Amigos de Cinammon', sub: 'Con servidor de regalo', onTap: () => ir(const AmigosCinammonScreen())),
              ]),
              ('Colabora', [
                _Acceso(icon: LucideIcons.handshake, title: 'Partners', sub: 'Comunidades', onTap: () => ir(const PartnersScreen())),
                if (mine.isEmpty) _Acceso(icon: LucideIcons.sprout, title: 'Hacerme partner', sub: 'Trae tu comunidad', onTap: () => ir(const SolicitarScreen())),
                _Acceso(icon: LucideIcons.sparkles, title: 'Patrocinio', sub: 'Para creadores', onTap: () => ir(const PatrocinioScreen())),
                _Acceso(icon: LucideIcons.megaphone, title: 'Publicidad', sub: 'Servidor por anunciar', onTap: () => ir(const PublicidadScreen())),
              ]),
              ('Para ti', [
                _Acceso(icon: LucideIcons.bookMarked, title: 'Mi pasaporte', sub: 'Sellos y premios', onTap: () => ir(const PasaporteScreen())),
                _Acceso(icon: LucideIcons.sparkles, title: 'Novedades', sub: 'Lo nuevo de Cinammon', onTap: () => ir(const NovedadesScreen())),
                _Acceso(icon: LucideIcons.lifeBuoy, title: 'Ayuda', sub: 'Guías, fallos y estado', onTap: () => ir(const AyudaScreen())),
                _Acceso(icon: LucideIcons.bookOpen, title: 'Guías', sub: 'Paso a paso', onTap: () => ir(const GuiasScreen())),
              ]),
            ]) ...[
              SectionTitle(titulo),
              GridView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 260, mainAxisExtent: 80, mainAxisSpacing: 8, crossAxisSpacing: 8),
                children: cuadros,
              ),
            ],
            const SizedBox(height: 12),
            if (al != null)
              Box(
                color: C.tint,
                child: Row(
                  children: [
                    Icon(LucideIcons.handshake, color: C.pink, size: 34),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${al['total']} alianzas', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                          Text('Puesto #${al['rank']} · ${al['week']} esta semana · ${al['month']} este mes', style: const TextStyle(color: C.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (list.isEmpty) ...[
              const SizedBox(height: 40),
              const Icon(LucideIcons.users, size: 56, color: C.muted),
              const SizedBox(height: 10),
              const Text(
                'Aún no tienes una comunidad partner',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Hazte partner: cada persona que traigas te suma puntos para ganar un servidor de juego gratis.',
                textAlign: TextAlign.center,
                style: TextStyle(color: C.muted),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: () => ir(const SolicitarScreen()), child: const Text('Hacerme partner')),
            ],
            if (mine.isNotEmpty) ...[SectionTitle(mine.length == 1 ? 'Mi comunidad' : 'Mis comunidades'), for (final c in mine) _Community(c: c)],
            if (uploaded.isNotEmpty) ...[
              const SectionTitle('Alianzas que has subido'),
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
                child: Text('No son tuyas, pero las subiste tú: sus recompensas son para ti.', style: TextStyle(color: C.muted)),
              ),
              for (final c in uploaded) _Community(c: c, compact: true),
            ],
            if (levels.isNotEmpty) ...[
              const SectionTitle('Niveles'),
              for (final l in levels)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Box(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(LucideIcons.award, color: _levelColor('${l['key']}')),
                            const SizedBox(width: 8),
                            Text('${l['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            const Spacer(),
                            Text('desde ${l['min']} puntos', style: const TextStyle(color: C.muted, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        for (final p in (l['perks'] as List? ?? []).take(3)) Text('· $p', style: const TextStyle(color: C.muted, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    ),
  );
}

Color _levelColor(String k) => switch (k) {
  'brote' => const Color(0xFFD97706),
  'rama' => const Color(0xFFCBD5E1),
  'arbol' => C.amber,
  'platino' => const Color(0xFFA5F3FC),
  'bosque' => const Color(0xFF38BDF8),
  'obsidiana' => C.purple,
  _ => C.pink,
};

class _Community extends StatelessWidget {
  const _Community({required this.c, this.compact = false});
  final Map<String, dynamic> c;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final lvl = c['level'] as Map<String, dynamic>? ?? {};
    final next = lvl['next'] as Map<String, dynamic>?;
    final progress = ((lvl['progress'] as num?) ?? 0) / 100;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Box(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MiComunidadScreen(slug: '${c['slug']}'))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: c['avatar_url'] != null
                      ? Image.network('${c['avatar_url']}', width: 52, height: 52, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox(width: 52, height: 52))
                      : Container(width: 52, height: 52, color: C.pink),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${c['name']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                      Row(
                        children: [
                          Icon(LucideIcons.award, size: 15, color: _levelColor('${lvl['key']}')),
                          const SizedBox(width: 4),
                          Text('${lvl['name'] ?? ''} · ${c['sap']} puntos', style: const TextStyle(color: C.muted, fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                ),
                if (c['rank'] != null)
                  Text(
                    '#${c['rank']}',
                    style: const TextStyle(fontWeight: FontWeight.w900, color: C.amber),
                  ),
              ],
            ),
            if (!compact) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(value: progress.clamp(0, 1).toDouble(), minHeight: 8, backgroundColor: C.line, color: C.pink),
              ),
              const SizedBox(height: 6),
              Text(next == null ? 'Nivel máximo' : 'Faltan ${next['missing']} puntos para ${next['name']}', style: const TextStyle(color: C.muted, fontSize: 13)),
              if (c['status'] != 'active') ...[
                const SizedBox(height: 6),
                Text(c['status'] == 'pending' ? 'Solicitud en revisión' : 'Pausada: no suma puntos', style: const TextStyle(color: C.amber, fontSize: 13)),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartnerScreen(slug: '${c['slug']}'))),
                      icon: const Icon(LucideIcons.globe, size: 18),
                      label: const Text('Página'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MiComunidadScreen(slug: '${c['slug']}'))),
                      icon: const Icon(LucideIcons.slidersHorizontal, size: 18),
                      label: const Text('Gestionar'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Acceso extends StatelessWidget {
  const _Acceso({required this.icon, required this.title, required this.sub, required this.onTap});
  final IconData icon;
  final String title, sub;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Box(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    onTap: onTap,
    child: Row(
      children: [
        Icon(icon, color: C.pink, size: 26),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, height: 1.15),
              ),
              Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: C.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
