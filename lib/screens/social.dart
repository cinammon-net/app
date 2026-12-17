import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../ui.dart';

/// Webs de la comunidad con pantalla propia (1.1.4): ranking de niveles, boosters, amigos de Cinammon,
/// etiqueta del servidor e invitaciones. Los mismos datos que ranking., boosters., amigos., etiqueta. e invites.cinammon.net.

List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

String _miles(num n) {
  final s = n.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

String _fecha(String? iso) {
  final t = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  if (t == null) return '';
  const m = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
  return '${t.day} ${m[t.month - 1]} ${t.year}';
}

Color? _hex(String? h) {
  if (h == null || h.length != 7) return null;
  final v = int.tryParse(h.substring(1), radix: 16);
  return v == null ? null : Color(0xFF000000 | v);
}

class _Vacio extends StatelessWidget {
  const _Vacio({required this.icon, required this.title, this.sub});
  final IconData icon;
  final String title;
  final String? sub;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
    child: Column(
      children: [
        Icon(icon, size: 50, color: C.muted),
        const SizedBox(height: 10),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        if (sub != null) ...[
          const SizedBox(height: 4),
          Text(
            sub!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: C.muted),
          ),
        ],
      ],
    ),
  );
}

/// Cifra grande con su nombre debajo.
class _Cifra extends StatelessWidget {
  const _Cifra(this.value, this.label, {this.icon});
  final String value, label;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Box(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) Icon(icon, size: 18, color: C.pink),
        if (icon != null) const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: C.muted, fontSize: 12),
        ),
      ],
    ),
  );
}

Widget _cifras(List<Widget> c) => GridView(
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisExtent: 100, mainAxisSpacing: 8, crossAxisSpacing: 8),
  children: c,
);

/* ===================================================================== ranking */

class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key});
  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  bool semana = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Ranking de niveles', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/ranking'),
      builder: (context, d, reload) {
        final yo = _m(d['yo']);
        final list = _l(d[semana ? 'week' : 'total']);
        final rangos = _l(d['rangos']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _TuPuesto(yo: yo),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('De siempre'), icon: Icon(LucideIcons.trophy, size: 16)),
                ButtonSegment(value: true, label: Text('Esta semana'), icon: Icon(LucideIcons.flame, size: 16)),
              ],
              selected: {semana},
              onSelectionChanged: (s) => setState(() => semana = s.first),
            ),
            const SizedBox(height: 12),
            if (list.isEmpty) const _Vacio(icon: LucideIcons.trophy, title: 'Todavía no hay nadie en esta lista.', sub: 'Escribe en el Discord para ganar experiencia.'),
            for (var i = 0; i < list.length; i++) _FilaRanking(pos: i + 1, r: list[i], semana: semana),
            if (rangos.isNotEmpty) ...[
              const SectionTitle('Rangos por nivel'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in rangos)
                    Chip(
                      avatar: Icon(LucideIcons.medal, size: 16, color: C.amber),
                      label: Text('${r['name']} · nivel ${r['level']}'),
                    ),
                ],
              ),
            ],
            if (d['updated'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text('Actualizado ${ago('${d['updated']}')}', style: const TextStyle(color: C.muted, fontSize: 12)),
              ),
          ],
        );
      },
    ),
  );
}

class _TuPuesto extends StatelessWidget {
  const _TuPuesto({required this.yo});
  final Map<String, dynamic> yo;
  @override
  Widget build(BuildContext context) {
    if (yo['linked'] != true) {
      return Box(
        color: C.tint,
        child: const Row(
          children: [
            Icon(LucideIcons.link, size: 28),
            SizedBox(width: 12),
            Expanded(
              child: Text('Vincula tu Discord en Cuenta para ver tu puesto y tu nivel.', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
    }
    if (yo['pos'] == null) {
      return Box(
        color: C.tint,
        child: const Row(
          children: [
            Icon(LucideIcons.messageCircle, size: 28),
            SizedBox(width: 12),
            Expanded(
              child: Text('Aún no tienes experiencia: escribe en el Discord y aparecerás aquí.', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
    }
    final pide = _i(yo['pide']), lleva = _i(yo['lleva']);
    return Box(
      color: C.tint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#${yo['pos']}',
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: C.pink),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Nivel ${yo['level']}${yo['rango_name'] != null ? ' · ${yo['rango_name']}' : ''}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    Text('${_miles(_i(yo['xp']))} XP${yo['semana'] != null ? ' · #${yo['semana']} esta semana' : ''}', style: const TextStyle(color: C.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(value: pide > 0 ? (lleva / pide).clamp(0, 1).toDouble() : 0, minHeight: 8, backgroundColor: C.line, color: C.pink),
          ),
          const SizedBox(height: 6),
          Text('${_miles(lleva)} de ${_miles(pide)} XP para el nivel ${_i(yo['level']) + 1}', style: const TextStyle(color: C.muted, fontSize: 13)),
          if (_i(yo['falta']) > 0) Text('Te faltan ${_miles(_i(yo['falta']))} XP para subir un puesto.', style: const TextStyle(color: C.muted, fontSize: 13)),
        ],
      ),
    );
  }
}

class _FilaRanking extends StatelessWidget {
  const _FilaRanking({required this.pos, required this.r, required this.semana});
  final int pos;
  final Map<String, dynamic> r;
  final bool semana;
  @override
  Widget build(BuildContext context) {
    final medal = pos <= 3 ? [C.amber, const Color(0xFFCBD5E1), const Color(0xFFD97706)][pos - 1] : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Box(
        color: r['me'] == true ? C.tintStrong : null,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: medal != null
                  ? Icon(LucideIcons.crown, color: medal, size: 22)
                  : Text(
                      '$pos',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800, color: C.muted),
                    ),
            ),
            const SizedBox(width: 8),
            Avatar(url: r['avatar'] as String?, name: '${r['name']}', size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${r['name']}${r['me'] == true ? ' (tú)' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text('Nivel ${r['level']}${r['rango'] != null ? ' · ${r['rango']}' : ''}', style: const TextStyle(color: C.muted, fontSize: 12)),
                ],
              ),
            ),
            Text(
              '${_miles(_i(r['xp']))} XP',
              style: TextStyle(fontWeight: FontWeight.w800, color: semana ? C.pink : C.text),
            ),
          ],
        ),
      ),
    );
  }
}

/* ===================================================================== boosters */

class BoostersScreen extends StatelessWidget {
  const BoostersScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Boosters', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/boosters'),
      builder: (context, d, reload) {
        final list = _l(d['list']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Box(
              color: C.tint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.gem, color: C.pink, size: 30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${d['boosts']} mejoras · nivel ${d['tier']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                            Text('${list.length} ${list.length == 1 ? 'persona mejora' : 'personas mejoran'} el Discord', style: const TextStyle(color: C.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Las personas que cargan de energía nuestro Discord con un Server Boost. Gracias a ellas el servidor tiene más emojis, mejor calidad de voz y más cosas para todos.',
                    style: TextStyle(color: C.muted, fontSize: 13),
                  ),
                  if (d['discord'] != null) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(onPressed: () => openUrl(context, '${d['discord']}', external: true), icon: const Icon(LucideIcons.rocket, size: 18), label: const Text('Ir al Discord')),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (list.isEmpty) const _Vacio(icon: LucideIcons.gem, title: 'Todavía nadie mejora el servidor.', sub: 'Sé la primera persona en cargar el reactor.'),
            for (final b in list) _Booster(b: b),
            const SectionTitle('Qué ganas con un boost'),
            for (final (ic, t) in const [
              (
                LucideIcons.server,
                'Núcleo Booster, que eliges y cambias cuando quieras: Overclock (+3 GB de RAM en tu servidor), Pod (un servidor nuevo de 4 GB) o Escudo (tu servidor gratuito no caduca).',
              ),
              (LucideIcons.coins, 'Más cinetas cada día en la tienda para tus servidores.'),
              (LucideIcons.trendingUp, 'Subes de nivel más rápido en el Discord.'),
              (LucideIcons.crown, 'Acceso al salón VIP, el canal de boosters y tu tarjeta en esta página.'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(ic, size: 20, color: C.pink),
                    const SizedBox(width: 10),
                    Expanded(child: Text(t)),
                  ],
                ),
              ),
            const Text(
              'Si quitas el boost, el Overclock y el Escudo se retiran al momento y el Pod se suspende a los 7 días sin borrar nada. Si vuelves, todo regresa.',
              style: TextStyle(color: C.muted, fontSize: 12),
            ),
          ],
        );
      },
    ),
  );
}

class _Booster extends StatelessWidget {
  const _Booster({required this.b});
  final Map<String, dynamic> b;
  @override
  Widget build(BuildContext context) {
    final color = _hex(b['color'] as String?);
    final banner = b['banner'] as String?;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 70,
              width: double.infinity,
              child: banner != null
                  ? Image.network(
                      banner,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(color: color ?? C.purple),
                    )
                  : Container(
                      decoration: BoxDecoration(gradient: LinearGradient(colors: [color ?? C.pink, C.purple])),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Row(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Avatar(url: b['avatar'] as String?, name: '${b['name']}', size: 48),
                      if (b['deco'] != null) Image.network('${b['deco']}', width: 58, height: 58, errorBuilder: (_, _, _) => const SizedBox()),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${b['name']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: color),
                        ),
                        if (b['username'] != null) Text('@${b['username']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                        if (b['since'] != null) Text('Desde el ${_fecha('${b['since']}')}', style: const TextStyle(color: C.muted, fontSize: 12)),
                        if (b['mode'] != null)
                          Text(
                            'Núcleo: ${switch ('${b['mode']}') {
                              'overclock' => 'Overclock',
                              'pod' => 'Pod',
                              'shield' || 'escudo' => 'Escudo',
                              final m => m,
                            }}',
                            style: TextStyle(color: C.pink, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                      ],
                    ),
                  ),
                  Chip(
                    avatar: Icon(LucideIcons.gem, size: 14, color: C.pink),
                    label: Text('${b['badge']}'),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ===================================================================== amigos de Cinammon */

class AmigosCinammonScreen extends StatelessWidget {
  const AmigosCinammonScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Amigos de Cinammon', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/amigos-de-cinammon'),
      builder: (context, d, reload) {
        final people = _l(d['people']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            const Box(
              child: Text('Gente que tiene un servidor de regalo de Cinammon. Gracias por estar desde el principio.', style: TextStyle(color: C.muted)),
            ),
            const SizedBox(height: 12),
            if (people.isEmpty) const _Vacio(icon: LucideIcons.heart, title: 'Todavía no hay nadie aquí.'),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisExtent: 150, mainAxisSpacing: 8, crossAxisSpacing: 8),
              children: [
                for (final p in people)
                  Box(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Avatar(url: p['avatar'] as String?, name: '${p['name']}', size: 54),
                        const SizedBox(height: 8),
                        Text(
                          '${p['name']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          p['kind'] == 'amigo' ? 'Amigo' : 'Trotamundos',
                          style: TextStyle(color: p['kind'] == 'amigo' ? C.pink : C.cyan, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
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

/* ===================================================================== etiqueta */

class EtiquetaScreen extends StatelessWidget {
  const EtiquetaScreen({super.key});

  static IconData _icon(String k) => switch (k) {
    'gift' => LucideIcons.gift,
    'tag' => LucideIcons.tag,
    'refresh' => LucideIcons.refreshCw,
    'headset' => LucideIcons.headset,
    'trending' => LucideIcons.trendingUp,
    'badge' => LucideIcons.badgeCheck,
    'smile' => LucideIcons.smile,
    _ => LucideIcons.sparkles,
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Etiqueta del servidor', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/etiqueta'),
      builder: (context, d, reload) {
        final wears = d['wears'] == true;
        final people = _l(d['people']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Card(
              clipBehavior: Clip.antiAlias,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.pink.withValues(alpha: .35), C.purple.withValues(alpha: .25), C.card]),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'PASE DE ETIQUETA',
                          style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.w800, fontSize: 12, color: C.muted),
                        ),
                        const Spacer(),
                        if (d['number'] != null) Text('#${d['number']}', style: const TextStyle(fontWeight: FontWeight.w900)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: const Color(0xFF2B2D31), borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (d['badge'] != null) ...[Image.network('${d['badge']}', width: 18, height: 18, errorBuilder: (_, _, _) => const SizedBox()), const SizedBox(width: 6)],
                          Text('${d['tag']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text('Lleva ${d['tag']} junto a tu nombre en todo Discord y tu cuenta de Cinammon gana ventajas en la tienda, el soporte y los niveles.', style: const TextStyle(color: C.text)),
                    const SizedBox(height: 14),
                    for (final p in _l(d['perks']))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Icon(wears ? LucideIcons.circleCheck : _icon('${p['icon']}'), size: 18, color: wears ? C.green : C.pink),
                            const SizedBox(width: 10),
                            Expanded(child: Text('${p['text']}')),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Box(
              color: wears ? C.green.withValues(alpha: .12) : C.tint,
              child: Row(
                children: [
                  Icon(wears ? LucideIcons.badgeCheck : (d['linked'] == true ? LucideIcons.hourglass : LucideIcons.link), color: wears ? C.green : C.pink, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(wears ? 'Ventajas activas' : (d['linked'] == true ? 'Todavía no la llevas' : 'Vincula tu Discord'), style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text(
                          wears
                              ? 'Llevas la etiqueta ${d['tag']}: todo lo de arriba ya funciona en tu cuenta. Si te la quitas, se pausa.'
                              : (d['linked'] == true
                                    ? 'Póntela en Discord (pasos de abajo) y en unos minutos tu cuenta tendrá las ventajas.'
                                    : 'Para que las ventajas lleguen a tu cuenta, vincula tu Discord en Cuenta o con /vincular en el servidor.'),
                          style: const TextStyle(color: C.muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (!wears) ...[
              const SectionTitle('Cómo ponértela'),
              for (final (n, t) in const [
                (1, 'Entra en el Discord de Cinammon si aún no estás.'),
                (2, 'En Discord, abre Ajustes de usuario y luego Perfiles.'),
                (3, 'En Etiqueta de servidor, elige Cinammon y guarda. El bot lo ve solo y te avisa por privado.'),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: C.pink,
                        child: Text(
                          '$n',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Padding(padding: const EdgeInsets.only(top: 3), child: Text(t)),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              FilledButton.icon(onPressed: () => openUrl(context, '${d['discord']}', external: true), icon: const Icon(LucideIcons.messageCircle, size: 18), label: const Text('Abrir Discord')),
            ],
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('Los descuentos no se suman: si hay una oferta mayor (Club VIP, cumpleaños...), se aplica la mayor.', style: TextStyle(color: C.muted, fontSize: 12)),
            ),
            SectionTitle('La llevan ahora ${d['count']} ${_i(d['count']) == 1 ? 'persona' : 'personas'}'),
            if (people.isEmpty) const Text('Todavía nadie con cuenta en la web. ¡Sé la primera persona!', style: TextStyle(color: C.muted)),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final p in people)
                  Chip(
                    avatar: Avatar(url: p['avatar'] as String?, name: '${p['name']}', size: 24),
                    label: Text('${p['name']}'),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

/* ===================================================================== invitaciones */

class InvitacionesScreen extends StatelessWidget {
  const InvitacionesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Invitaciones', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/invitaciones'),
      builder: (context, d, reload) {
        final t = _m(d['totals']);
        final days = _l(d['days']);
        final ranking = _l(d['ranking']);
        final invites = _l(d['invites']);
        final ads = _l(d['ads']);
        final staff = d['staff'] == true;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _cifras([
              _Cifra('${t['month'] ?? 0}', 'Entradas en 30 días', icon: LucideIcons.userPlus),
              _Cifra('${t['uses'] ?? 0}', 'Usos de enlaces', icon: LucideIcons.link),
              _Cifra('${t['active'] ?? 0}', 'Enlaces activos', icon: LucideIcons.ticket),
              _Cifra('${t['people'] ?? 0}', 'Personas que invitan', icon: LucideIcons.users),
            ]),
            const SectionTitle('Entradas por día'),
            Box(child: _Barras(days: days)),
            const SectionTitle('Quién trae más gente'),
            if (ranking.isEmpty) const Text('Todavía nadie ha invitado a nadie.', style: TextStyle(color: C.muted)),
            for (var i = 0; i < ranking.length && i < 20; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Box(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 26,
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(fontWeight: FontWeight.w800, color: C.muted),
                        ),
                      ),
                      Avatar(url: ranking[i]['avatar'] as String?, name: '${ranking[i]['name']}', size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${ranking[i]['name']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${ranking[i]['stay']} se quedan', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${ranking[i]['joins']} entradas · ${ranking[i]['leaves']} salidas', style: const TextStyle(color: C.muted, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            SectionTitle(staff ? 'Enlaces (ves los códigos porque eres del equipo)' : 'Enlaces'),
            for (final x in invites)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Box(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      x['avatar'] != null ? Avatar(url: x['avatar'] as String?, name: '${x['label']}', size: 34) : Icon(LucideIcons.link, color: C.pink),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${x['label']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            if (staff)
                              Text(
                                [
                                  if ('${x['code'] ?? ''}'.isNotEmpty) 'discord.gg/${x['code']}',
                                  if (x['creator'] != null) 'de ${x['creator']}',
                                  if (x['expires_at'] != null) 'caduca ${_fecha('${x['expires_at']}')}' else 'no caduca',
                                  if (_i(x['max_uses']) > 0) 'máx. ${x['max_uses']} usos',
                                ].join(' · '),
                                style: const TextStyle(color: C.muted, fontSize: 12),
                              ),
                          ],
                        ),
                      ),
                      Text('${x['uses']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                      const Text(' usos', style: TextStyle(color: C.muted, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            if (ads.isNotEmpty) ...[
              const SectionTitle('Desde la publicidad'),
              for (final a in ads)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Box(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        Icon(LucideIcons.megaphone, color: C.pink),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${a['name']}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              Text('${a['net']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                            ],
                          ),
                        ),
                        Text('${a['clicks']} visitas · ${a['signups']} cuentas · ${a['joins']} al Discord', style: const TextStyle(color: C.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
            ],
            if (d['updated'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text('Actualizado ${ago(DateTime.fromMillisecondsSinceEpoch(_i(d['updated'])).toIso8601String())}', style: const TextStyle(color: C.muted, fontSize: 12)),
              ),
          ],
        );
      },
    ),
  );
}

/// Barras de entradas (y salidas) de los últimos 30 días.
class _Barras extends StatelessWidget {
  const _Barras({required this.days});
  final List<Map<String, dynamic>> days;
  @override
  Widget build(BuildContext context) {
    final max = days.fold<int>(1, (m, d) => _i(d['in']) > m ? _i(d['in']) : m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 120,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final d in days)
                Expanded(
                  child: Tooltip(
                    message: '${_fecha('${d['day']}')}: ${d['in']} entradas, ${d['out']} salidas',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: 2 + 108 * _i(d['in']) / max,
                            decoration: BoxDecoration(
                              color: _i(d['in']) > 0 ? C.pink : C.line,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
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
        const SizedBox(height: 8),
        Row(
          children: [
            Text('Máximo: $max en un día', style: const TextStyle(color: C.muted, fontSize: 12)),
            const Spacer(),
            if (days.isNotEmpty) Text('${_fecha('${days.first['day']}')} a hoy', style: const TextStyle(color: C.muted, fontSize: 12)),
          ],
        ),
      ],
    );
  }
}
