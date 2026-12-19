import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import 'tickets.dart';
import '../i18n.dart';

/// Partners de Cinammon con pantallas propias (1.1.1): directorio, página de cada comunidad, unirse,
/// pasaporte, Mi comunidad (anuncio, kit, servidor, pagos) y la solicitud para hacerse partner.

int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};

/// Quita el formato de Discord para leerlo en la app (negritas, títulos y citas).
String _plano(String s) => s
    .replaceAll('**', '')
    .replaceAll('__', '')
    .replaceAll('`', '')
    .split('\n')
    .map((l) => l.replaceFirst(RegExp(r'^#{1,3}\s+'), '').replaceFirst(RegExp(r'^>\s?'), ''))
    .join('\n')
    .replaceAllMapped(RegExp(r'<a?:(\w+):\d+>'), (m) => '')
    .trim();

Color levelColor(String k) => switch (k) {
  'brote' => const Color(0xFFCD7F32),
  'rama' => const Color(0xFFCBD5E1),
  'arbol' => C.amber,
  'platino' => const Color(0xFFA5F3FC),
  'bosque' => const Color(0xFF38BDF8),
  'obsidiana' => C.purple,
  _ => C.pink,
};

class CommunityAvatar extends StatelessWidget {
  const CommunityAvatar(this.url, {super.key, this.size = 52, this.color});
  final String? url;
  final double size;
  final String? color;
  @override
  Widget build(BuildContext context) {
    final c = int.tryParse((color ?? '').replaceAll('#', ''), radix: 16);
    final fondo = c == null ? C.pink : Color(0xFF000000 | c);
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .27),
      child: url != null && url!.isNotEmpty
          ? Image.network(
              url!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(width: size, height: size, color: fondo),
            )
          : Container(
              width: size,
              height: size,
              color: fondo,
              child: Icon(LucideIcons.users, color: Colors.white, size: size * .45),
            ),
    );
  }
}

class _Nivel extends StatelessWidget {
  const _Nivel(this.lvl, {this.sap});
  final Map<String, dynamic> lvl;
  final int? sap;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(LucideIcons.award, size: 15, color: levelColor('${lvl['key']}')),
      const SizedBox(width: 4),
      Text('${lvl['name'] ?? ''}${sap != null ? ' · $sap ${sap == 1 ? 'punto' : 'puntos'}' : ''}', style: const TextStyle(color: C.muted, fontSize: 13)),
    ],
  );
}

Future<bool> _accion(BuildContext context, Future<Map<String, dynamic>> Function() f) async {
  try {
    final r = await f();
    if (context.mounted && r['message'] != null) toast(context, '${r['message']}');
    return true;
  } on ApiError catch (e) {
    if (context.mounted) toast(context, e.message);
  } catch (_) {
    if (context.mounted) toast(context, 'Sin conexión. Prueba otra vez.');
  }
  return false;
}

/* ------------------------------------------------------------------ directorio */

class PartnersScreen extends StatefulWidget {
  const PartnersScreen({super.key});
  @override
  State<PartnersScreen> createState() => _PartnersScreenState();
}

class _PartnersScreenState extends State<PartnersScreen> {
  String q = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Partners de Cinammon', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/partners'),
      builder: (context, d, reload) {
        final all = _l(d['partners']);
        final list = q.isEmpty ? all : all.where((p) => '${p['name']} ${p['description'] ?? ''}'.toLowerCase().contains(q.toLowerCase())).toList();
        final duel = d['duel'] == null ? null : _m(d['duel']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            const Text('Comunidades que se han unido a Cinammon. Únete a las que te gusten: sellas tu pasaporte y les das puntos.', style: TextStyle(color: C.muted)),
            const SizedBox(height: 12),
            if (duel != null && duel['name'] != null) ...[
              Box(
                color: C.tint,
                onTap: duel['slug'] == null ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartnerScreen(slug: '${duel['slug']}'))),
                child: Row(
                  children: [
                    Icon(LucideIcons.swords, color: C.pink, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Comunidad del duelo', style: TextStyle(color: C.muted, fontSize: 12)),
                          Text('${duel['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('-${duel['discount']}% para quien llegue por su enlace', style: const TextStyle(color: C.muted, fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_l(d['standings']).isNotEmpty) ...[
              const SectionTitle('Más puntos este mes'),
              Box(
                child: Column(
                  children: [
                    for (final (i, s) in _l(d['standings']).indexed)
                      InkWell(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartnerScreen(slug: '${s['slug']}'))),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 28,
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(fontWeight: FontWeight.w900, color: i == 0 ? C.amber : C.muted),
                                ),
                              ),
                              CommunityAvatar(s['avatar_url'] as String?, size: 32, color: s['color'] as String?),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${s['name']}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              Text('${s['sap']} ${s['sap'] == 1 ? 'punto' : 'puntos'}', style: const TextStyle(color: C.muted, fontSize: 13)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            SectionTitle(
              'Comunidades',
              trailing: Text('${all.length}', style: const TextStyle(color: C.muted)),
            ),
            TextField(
              onChanged: (s) => setState(() => q = s.trim()),
              decoration: InputDecoration(hintText: tr('Buscar comunidad'), prefixIcon: Icon(LucideIcons.search, size: 18), isDense: true),
            ),
            const SizedBox(height: 10),
            for (final p in list) _PartnerTile(p: p, onBack: reload),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'No hay ninguna con ese nombre.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: C.muted),
                ),
              ),
            if (_l(d['uploaders']).isNotEmpty) ...[
              const SectionTitle('Gracias por traer alianzas'),
              Box(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final u in _l(d['uploaders'])) Chip(avatar: const Icon(LucideIcons.heart, size: 14), label: Text('${u['name']} · ${u['total']}'))],
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class _PartnerTile extends StatelessWidget {
  const _PartnerTile({required this.p, required this.onBack});
  final Map<String, dynamic> p;
  final Future<void> Function() onBack;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Box(
      padding: const EdgeInsets.all(12),
      onTap: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => PartnerScreen(slug: '${p['slug']}')));
        await onBack();
      },
      child: Row(
        children: [
          CommunityAvatar(p['avatar_url'] as String?, size: 48, color: p['color'] as String?),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${p['name']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    _Nivel(_m(p['level'])),
                    if (p['member_count'] != null) Text('  ·  ${p['member_count']} ${p['type'] == 'creator' ? 'seguidores' : 'miembros'}', style: const TextStyle(color: C.muted, fontSize: 13)),
                  ],
                ),
              ],
            ),
          ),
          if (p['joined'] == true) const Icon(LucideIcons.badgeCheck, color: C.green, size: 20) else const Icon(LucideIcons.chevronRight, color: C.muted),
        ],
      ),
    ),
  );
}

/* ------------------------------------------------------------------ página de un partner */

class PartnerScreen extends StatelessWidget {
  const PartnerScreen({super.key, required this.slug});
  final String slug;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Comunidad partner', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/partners/$slug'),
      builder: (context, d, reload) {
        final p = _m(d['partner']);
        final lvl = _m(p['level']);
        final st = d['stamp'] == null ? null : _m(d['stamp']);
        final ad = d['ad'] == null ? null : _m(d['ad']);
        final next = st?['next_at'] == null ? null : DateTime.tryParse('${st!['next_at']}')?.toLocal();
        final puede = d['own'] != true && (st == null || st['active'] != true || (next != null && next.isBefore(DateTime.now())));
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
                      CommunityAvatar(p['avatar_url'] as String?, size: 64, color: p['color'] as String?),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${p['name']}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 4),
                            _Nivel(lvl, sap: _i(p['sap'])),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if ((p['description'] ?? '').toString().isNotEmpty) ...[const SizedBox(height: 12), Text(_plano('${p['description']}'))],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _dato('${p['member_count'] ?? '—'}', p['type'] == 'creator' ? 'seguidores' : 'en su Discord'),
                      _dato('${p['members'] ?? 0}', 'unidos en Cinammon'),
                      _dato('${p['month_sap'] ?? 0}', 'puntos este mes'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (d['own'] == true)
              const Box(
                child: Text('Es tu comunidad: la gestionas desde Mi comunidad.', style: TextStyle(color: C.muted)),
              )
            else ...[
              if (st != null && st['active'] == true)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Te uniste ${_i(st['joins']) > 1 ? '${st['joins']} veces' : ''}${next != null && next.isAfter(DateTime.now()) ? '. Puedes volver a unirte el ${next.day}/${next.month}.' : '.'}',
                    style: const TextStyle(color: C.green),
                  ),
                ),
              FilledButton.icon(
                onPressed: puede
                    ? () async {
                        if (await _accion(context, () => Api.i.post('/partners/$slug/unirme', {}))) await reload();
                      }
                    : null,
                icon: const Icon(LucideIcons.stamp),
                label: Text(st == null ? 'Unirme y sellar mi pasaporte' : 'Volver a unirme'),
              ),
              if (_i(p['welcome_discount']) > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Si es tu primera compra en Cinammon, al unirte tienes -${p['welcome_discount']}%.', style: const TextStyle(color: C.muted, fontSize: 13)),
                ),
            ],
            if (d['discord'] != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => openUrl(context, '${d['discord']}', external: true),
                icon: const Icon(LucideIcons.messageCircle),
                label: Text(p['type'] == 'creator' ? 'Ver su canal' : 'Entrar en su Discord'),
              ),
            ],
            if (ad != null && (ad['text'] ?? '').toString().isNotEmpty) ...[
              const SectionTitle('Su anuncio'),
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(_plano('${ad['text']}')),
                    for (final m in _l(ad['media']).where((m) => m['video'] != true))
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network('${m['url']}', width: double.infinity, fit: BoxFit.fitWidth),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    ),
  );

  Widget _dato(String v, String l) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(v, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        Text(l, style: const TextStyle(color: C.muted, fontSize: 12)),
      ],
    ),
  );
}

/* ------------------------------------------------------------------ pasaporte */

class PasaporteScreen extends StatelessWidget {
  const PasaporteScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mi pasaporte', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/partners/pasaporte'),
      builder: (context, d, reload) {
        final stamps = _l(d['stamps']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Box(
              color: C.tint,
              child: Row(
                children: [
                  Icon(LucideIcons.bookMarked, color: C.pink, size: 38),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${d['count']} comunidades', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                        Text('${d['joins']} sellos · puedes volver a unirte a cada una cada ${d['rejoin_days']} días', style: const TextStyle(color: C.muted, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_l(d['milestones']).isNotEmpty) ...[
              const SectionTitle('Premios del pasaporte'),
              Box(
                child: Column(
                  children: [
                    for (final m in _l(d['milestones']))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Icon(
                              m['done'] == true ? LucideIcons.circleCheck : (m['reached'] == true ? LucideIcons.gift : LucideIcons.circle),
                              color: m['done'] == true ? C.green : (m['reached'] == true ? C.amber : C.muted),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${m['label']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                  Text('${m['need']} · llevas ${m['progress']}', style: const TextStyle(color: C.muted, fontSize: 12)),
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
            const SectionTitle('Sellos'),
            if (stamps.isEmpty)
              Box(
                child: Column(
                  children: [
                    const Text('Aún no te has unido a ninguna comunidad.', style: TextStyle(color: C.muted)),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PartnersScreen())),
                      child: const Text('Ver comunidades'),
                    ),
                  ],
                ),
              )
            else
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisExtent: 150, mainAxisSpacing: 8, crossAxisSpacing: 8),
                children: [
                  for (final s in stamps)
                    Box(
                      padding: const EdgeInsets.all(10),
                      onTap: _m(s['partner'])['slug'] == null || s['open'] != true
                          ? null
                          : () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartnerScreen(slug: '${_m(s['partner'])['slug']}'))),
                      child: Column(
                        children: [
                          Opacity(
                            opacity: s['active'] == true ? 1 : .4,
                            child: CommunityAvatar(_m(s['partner'])['avatar_url'] as String?, size: 56, color: _m(s['partner'])['color'] as String?),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${_m(s['partner'])['name']}',
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          const Spacer(),
                          Text(
                            s['active'] == true ? (_i(s['joins']) > 1 ? '${s['joins']} sellos' : 'Sellado') : 'Pendiente',
                            style: TextStyle(color: s['active'] == true ? C.green : C.amber, fontSize: 12),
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

/* ------------------------------------------------------------------ mi comunidad */

class MiComunidadScreen extends StatefulWidget {
  const MiComunidadScreen({super.key, this.slug});
  final String? slug;
  @override
  State<MiComunidadScreen> createState() => _MiComunidadScreenState();
}

class _MiComunidadScreenState extends State<MiComunidadScreen> {
  late String? slug = widget.slug;
  int v = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mi comunidad', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      key: ValueKey('$slug|$v'),
      load: () => Api.i.get('/partners/mia${slug == null ? '' : '?c=$slug'}'),
      builder: (context, d, reload) {
        if (d['partner'] == null) {
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Icon(LucideIcons.users, size: 56, color: C.muted),
              const SizedBox(height: 10),
              const Text(
                'Aún no tienes una comunidad partner',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SolicitarScreen())),
                child: const Text('Hacerme partner'),
              ),
            ],
          );
        }
        final p = _m(d['partner']);
        final lvl = _m(p['level']);
        final next = lvl['next'] == null ? null : _m(lvl['next']);
        final choices = _l(d['choices']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            if (choices.length > 1) ...[
              DropdownButtonFormField<String>(
                initialValue: '${p['slug']}',
                isExpanded: true,
                decoration: InputDecoration(labelText: tr('Comunidad'), isDense: true),
                items: [
                  for (final c in choices)
                    DropdownMenuItem(
                      value: '${c['slug']}',
                      child: Text('${c['name']}${c['own'] == true ? '' : ' (subida por ti)'}', overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (s) => setState(() => slug = s),
              ),
              const SizedBox(height: 12),
            ],
            Box(
              color: C.tint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CommunityAvatar(p['avatar_url'] as String?, size: 60, color: p['color'] as String?),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${p['name']}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(height: 4),
                            _Nivel(lvl, sap: _i(p['sap'])),
                          ],
                        ),
                      ),
                      if (d['rank'] != null)
                        Text(
                          '#${d['rank']}',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: C.amber),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(value: (_i(lvl['progress']) / 100).clamp(0, 1).toDouble(), minHeight: 9, backgroundColor: C.line, color: levelColor('${lvl['key']}')),
                  ),
                  const SizedBox(height: 6),
                  Text(next == null ? 'Nivel máximo' : 'Faltan ${next['missing']} puntos para ${next['name']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                  const SizedBox(height: 12),
                  Row(children: [_dato('${p['members'] ?? 0}', 'unidos'), _dato('${p['month_sap'] ?? 0}', 'puntos este mes'), _dato('-${p['welcome_discount']}%', 'para los que llegan')]),
                  if (p['status'] != 'active') ...[
                    const SizedBox(height: 10),
                    Text(p['status'] == 'pending' ? 'Solicitud en revisión: el staff la mira pronto.' : 'Pausada: ahora no suma puntos.', style: const TextStyle(color: C.amber)),
                  ],
                  if (p['invite_ok'] == false) ...[
                    const SizedBox(height: 6),
                    const Text('La invitación de tu Discord no funciona. Cámbiala para no quedarte en pausa.', style: TextStyle(color: C.amber, fontSize: 13)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: '${p['url']}'));
                      toast(context, 'Enlace copiado.');
                    },
                    icon: const Icon(LucideIcons.link, size: 18),
                    label: const Text('Copiar enlace'),
                  ),
                ),
                const SizedBox(width: 8),
                if (p['listed'] == true)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartnerScreen(slug: '${p['slug']}'))),
                      icon: const Icon(LucideIcons.eye, size: 18),
                      label: const Text('Ver tu página'),
                    ),
                  ),
              ],
            ),
            ..._pagos(context, _l(d['payouts']), reload),
            if (d['ad'] != null) ..._anuncio(context, _m(d['ad']), '${p['slug']}', reload),
            ..._servidor(context, d, '${p['slug']}', reload),
            if (_l(d['kit']).isNotEmpty) ...[
              const SectionTitle('Textos para anunciar Cinammon'),
              for (final k in _l(d['kit']))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Box(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text('${k['title']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            ),
                            IconButton(
                              tooltip: tr('Copiar'),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: '${k['text']}'));
                                toast(context, 'Copiado. Pégalo en tu comunidad.');
                              },
                              icon: const Icon(LucideIcons.copy, size: 18),
                            ),
                          ],
                        ),
                        Text('${k['hint']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(10)),
                          child: Text('${k['text']}', style: const TextStyle(fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            if (_l(d['recent']).isNotEmpty) ...[
              const SectionTitle('Últimos puntos'),
              Box(
                child: Column(
                  children: [
                    for (final e in _l(d['recent']))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Text(
                              '${_i(e['amount']) >= 0 ? '+' : ''}${e['amount']}',
                              style: TextStyle(fontWeight: FontWeight.w900, color: _i(e['amount']) >= 0 ? C.green : C.pink),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text('${e['detail'] ?? e['kind']}')),
                            Text(ago('${e['created_at']}'), style: const TextStyle(color: C.muted, fontSize: 12)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SectionTitle('Niveles'),
            for (final l in _l(d['levels']))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  color: l['key'] == lvl['key'] ? C.tintStrong : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(LucideIcons.award, color: levelColor('${l['key']}')),
                          const SizedBox(width: 8),
                          Text('${l['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          const Spacer(),
                          Text('desde ${l['min']} puntos', style: const TextStyle(color: C.muted, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final x in (l['perks'] as List? ?? [])) Text('· $x', style: const TextStyle(color: C.muted, fontSize: 13)),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );

  Widget _dato(String v, String l) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(v, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
        Text(l, style: const TextStyle(color: C.muted, fontSize: 12)),
      ],
    ),
  );

  List<Widget> _pagos(BuildContext context, List<Map<String, dynamic>> pagos, Future<void> Function() reload) {
    if (pagos.isEmpty) return [];
    return [
      const SectionTitle('Tus pagos de partner'),
      for (final x in pagos)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.wallet, color: C.amber),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('${x['amount']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    Text('${x['status_label']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                  ],
                ),
                if ((x['reason'] ?? '').toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('${x['reason']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                  ),
                if (x['method_label'] != null) Text('Cómo: ${x['method_label']}${x['service_label'] != null ? ' · ${x['service_label']}' : ''}', style: const TextStyle(color: C.muted, fontSize: 13)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (x['status'] != 'paid' && x['status'] != 'cancelled')
                      FilledButton.tonalIcon(
                        onPressed: () async {
                          try {
                            final r = await Api.i.post('/partners/pagos/${x['id']}/ticket', {});
                            final t = _m(r['ticket']);
                            if (context.mounted)
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TicketChat(id: _i(t['id']), subject: '${t['subject'] ?? 'Pago de partner'}'),
                                ),
                              );
                            await reload();
                          } on ApiError catch (e) {
                            if (context.mounted) toast(context, e.message);
                          }
                        },
                        icon: const Icon(LucideIcons.headset, size: 18),
                        label: Text(x['ticket_open'] == true ? 'Ir al ticket' : 'Abrir ticket para cobrar'),
                      ),
                    if (x['services'] is Map && x['status'] != 'paid' && x['status'] != 'cancelled')
                      PopupMenuButton<String>(
                        onSelected: (s) async {
                          if (await _accion(context, () => Api.i.post('/partners/pagos/${x['id']}/servicio', {'service': s}))) await reload();
                        },
                        itemBuilder: (_) => [for (final e in (x['services'] as Map).entries) PopupMenuItem(value: '${e.key}', child: Text('${e.value}'))],
                        child: const Padding(
                          padding: EdgeInsets.all(10),
                          child: Text('Elegir servicio', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
    ];
  }

  List<Widget> _anuncio(BuildContext context, Map<String, dynamic> ad, String slug, Future<void> Function() reload) {
    final draft = _m(ad['draft']);
    final status = '${draft['status'] ?? ''}';
    return [
      SectionTitle(
        'Tu anuncio en Discord',
        trailing: Text(switch (status) {
          'approved' => 'Publicado',
          'pending' => 'En revisión',
          'rejected' => 'Rechazado',
          _ => 'Sin anuncio',
        }, style: TextStyle(color: status == 'approved' ? C.green : C.amber, fontSize: 13, fontWeight: FontWeight.w700)),
      ),
      Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if ((draft['note'] ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('Nota del staff: ${draft['note']}', style: const TextStyle(color: C.amber, fontSize: 13)),
              ),
            Text(
              (draft['text'] ?? '').toString().isEmpty ? 'Aún no has escrito tu anuncio.' : _plano('${draft['text']}'),
              maxLines: 8,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14),
            ),
            if (_l(draft['media']).isNotEmpty) ...[const SizedBox(height: 8), Text('${_l(draft['media']).length} archivos adjuntos', style: const TextStyle(color: C.muted, fontSize: 12))],
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => _AnuncioEditor(slug: slug, ad: ad),
                  ),
                );
                if (ok == true) await reload();
              },
              icon: const Icon(LucideIcons.pencil, size: 18),
              label: const Text('Editar anuncio'),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _servidor(BuildContext context, Map<String, dynamic> d, String slug, Future<void> Function() reload) {
    final s = d['server'] == null ? null : _m(d['server']);
    final res = d['server_resources'] == null ? null : _m(d['server_resources']);
    final eggs = _l(d['eggs']);
    if (s == null && (res == null || eggs.isEmpty)) return [];
    return [
      const SectionTitle('Servidor de la comunidad'),
      Box(
        child: s != null
            ? Row(
                children: [
                  const Icon(LucideIcons.server, color: C.cyan),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${s['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('${s['egg'] ?? ''} · ${(_i(s['memory']) / 1024).toStringAsFixed(0)} GB', style: const TextStyle(color: C.muted, fontSize: 13)),
                      ],
                    ),
                  ),
                  const Text('En Servidores', style: TextStyle(color: C.muted, fontSize: 12)),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tu nivel te da un servidor gratis de ${(_i(res!['memory']) / 1024).toStringAsFixed(0)} GB para tu comunidad.', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  FilledButton.icon(onPressed: () => _crear(context, slug, eggs, reload), icon: const Icon(LucideIcons.plus, size: 18), label: const Text('Crear servidor')),
                ],
              ),
      ),
    ];
  }

  Future<void> _crear(BuildContext context, String slug, List<Map<String, dynamic>> eggs, Future<void> Function() reload) async {
    final name = TextEditingController();
    int? egg = _i(eggs.first['id']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Servidor de la comunidad'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(labelText: tr('Nombre')),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: egg,
                isExpanded: true,
                decoration: InputDecoration(labelText: tr('Juego')),
                items: [
                  for (final e in eggs)
                    DropdownMenuItem(
                      value: _i(e['id']),
                      child: Text('${e['name']}', overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => set(() => egg = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Crear')),
          ],
        ),
      ),
    );
    if (ok == true && context.mounted) {
      if (await _accion(context, () => Api.i.post('/partners/mia/servidor', {'c': slug, 'name': name.text.trim(), 'egg_id': egg}))) await reload();
    }
  }
}

class _AnuncioEditor extends StatefulWidget {
  const _AnuncioEditor({required this.slug, required this.ad});
  final String slug;
  final Map<String, dynamic> ad;
  @override
  State<_AnuncioEditor> createState() => _AnuncioEditorState();
}

class _AnuncioEditorState extends State<_AnuncioEditor> {
  late final text = TextEditingController(text: '${_m(widget.ad['draft'])['text'] ?? ''}');
  final remove = <String>{};
  final nuevos = <File>[];
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final media = _l(_m(widget.ad['draft'])['media']).where((m) => !remove.contains(m['path'])).toList();
    final max = _i(widget.ad['max_text']);
    final maxFiles = _i(widget.ad['max_files']);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tu anuncio', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Sale en el canal de aliados del Discord de Cinammon. Si pasa el filtro se publica al momento; si no, lo revisa el staff.', style: TextStyle(color: C.muted)),
          const SizedBox(height: 12),
          TextField(
            controller: text,
            minLines: 8,
            maxLines: 20,
            maxLength: max > 0 ? max : null,
            decoration: InputDecoration(hintText: tr('Cuenta qué es tu comunidad y por qué merece la pena entrar.'), alignLabelWithHint: true),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in media)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: m['video'] == true
                          ? Container(
                              width: 96,
                              height: 96,
                              color: C.card,
                              child: const Icon(LucideIcons.video, color: C.muted),
                            )
                          : Image.network('${m['url']}', width: 96, height: 96, fit: BoxFit.cover),
                    ),
                    Positioned(
                      right: 2,
                      top: 2,
                      child: IconButton.filled(iconSize: 16, visualDensity: VisualDensity.compact, onPressed: () => setState(() => remove.add('${m['path']}')), icon: const Icon(LucideIcons.x)),
                    ),
                  ],
                ),
              for (final f in nuevos)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(f, width: 96, height: 96, fit: BoxFit.cover),
                    ),
                    Positioned(
                      right: 2,
                      top: 2,
                      child: IconButton.filled(iconSize: 16, visualDensity: VisualDensity.compact, onPressed: () => setState(() => nuevos.remove(f)), icon: const Icon(LucideIcons.x)),
                    ),
                  ],
                ),
              if (media.length + nuevos.length < maxFiles)
                InkWell(
                  onTap: () async {
                    final fs = await ImagePicker().pickMultiImage(imageQuality: 90, limit: maxFiles - media.length - nuevos.length);
                    setState(() => nuevos.addAll(fs.map((x) => File(x.path))));
                  },
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      border: Border.all(color: C.line),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(LucideIcons.imagePlus, color: C.muted),
                        Text('Añadir', style: TextStyle(color: C.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: busy
                ? null
                : () async {
                    setState(() => busy = true);
                    try {
                      final r = await Api.i.multipart('/partners/mia/anuncio', {'c': widget.slug, 'ad_text': text.text}, lists: {'remove': remove.toList()}, fileField: 'ad_files[]', files: nuevos);
                      if (context.mounted) {
                        toast(context, '${r['message'] ?? 'Guardado.'}');
                        Navigator.pop(context, true);
                      }
                    } on ApiError catch (e) {
                      if (context.mounted) toast(context, e.message);
                    } catch (_) {
                      if (context.mounted) toast(context, 'Sin conexión. Prueba otra vez.');
                    }
                    if (mounted) setState(() => busy = false);
                  },
            icon: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(LucideIcons.send),
            label: const Text('Guardar y publicar'),
          ),
        ],
      ),
    );
  }
}

/* ------------------------------------------------------------------ solicitar */

class SolicitarScreen extends StatefulWidget {
  const SolicitarScreen({super.key});
  @override
  State<SolicitarScreen> createState() => _SolicitarScreenState();
}

class _SolicitarScreenState extends State<SolicitarScreen> {
  String type = 'server';
  final link = TextEditingController(), name = TextEditingController(), desc = TextEditingController(), followers = TextEditingController(), ad = TextEditingController();
  bool busy = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Hacerme partner', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/partners/solicitar'),
      builder: (context, d, reload) {
        final req = _m(d['requirements']);
        if (d['pending'] == true) {
          return ListView(
            padding: const EdgeInsets.all(24),
            children: const [
              Icon(LucideIcons.hourglass, size: 52, color: C.amber),
              SizedBox(height: 10),
              Text(
                'Ya tienes una solicitud en revisión',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 6),
              Text(
                'El staff la mira pronto y el bot te avisa por privado en Discord.',
                textAlign: TextAlign.center,
                style: TextStyle(color: C.muted),
              ),
            ],
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Box(
              color: C.tint,
              child: Text(
                'Tu comunidad sale en partners.cinammon.net, quien llega por tu enlace tiene -${req['welcome_discount'] ?? 10}% en su primera compra y cada persona suma puntos para subir de nivel y conseguir un servidor gratis.',
                style: const TextStyle(fontSize: 14),
              ),
            ),
            if (d['linked'] != true) ...[
              const SizedBox(height: 10),
              const Box(
                child: Text('Antes vincula tu Discord en Cuenta: el bot te avisa por ahí de cómo va tu solicitud.', style: TextStyle(color: C.amber)),
              ),
            ],
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'server', icon: Icon(LucideIcons.messageCircle, size: 18), label: Text('Servidor de Discord')),
                ButtonSegment(value: 'creator', icon: Icon(LucideIcons.video, size: 18), label: Text('Creador')),
              ],
              selected: {type},
              onSelectionChanged: (s) => setState(() => type = s.first),
            ),
            const SizedBox(height: 14),
            if (type == 'server') ...[
              TextField(
                controller: link,
                decoration: InputDecoration(labelText: tr('Invitación de tu Discord'), hintText: tr('discord.gg/…'), helperText: 'Mínimo ${req['server_min_members'] ?? 30} miembros. Que no caduque.'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: name,
                decoration: InputDecoration(labelText: tr('Nombre (opcional)'), helperText: tr('Si lo dejas vacío, el de tu servidor.')),
              ),
            ] else ...[
              TextField(
                controller: name,
                decoration: InputDecoration(labelText: tr('Nombre de tu canal')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: link,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(labelText: tr('Enlace a tu canal'), hintText: tr('https://…')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: followers,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: tr('Seguidores')),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: desc,
              minLines: 3,
              maxLines: 6,
              maxLength: 600,
              decoration: InputDecoration(labelText: tr('Cuéntanos de tu comunidad'), alignLabelWithHint: true),
            ),
            TextField(
              controller: ad,
              minLines: 3,
              maxLines: 8,
              maxLength: _i(d['max_ad']) > 0 ? _i(d['max_ad']) : null,
              decoration: InputDecoration(labelText: tr('Tu anuncio para Discord (opcional)'), alignLabelWithHint: true),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: busy || d['linked'] != true
                  ? null
                  : () async {
                      setState(() => busy = true);
                      final ok = await _accion(
                        context,
                        () => Api.i.post('/partners/solicitar', {
                          'type': type,
                          'link': link.text.trim(),
                          if (name.text.trim().isNotEmpty) 'name': name.text.trim(),
                          'description': desc.text.trim(),
                          if (ad.text.trim().isNotEmpty) 'ad_text': ad.text.trim(),
                          if (type == 'creator') 'followers': int.tryParse(followers.text.trim()) ?? 0,
                        }),
                      );
                      if (mounted) setState(() => busy = false);
                      if (ok && context.mounted) Navigator.pop(context, true);
                    },
              icon: const Icon(LucideIcons.send),
              label: const Text('Enviar solicitud'),
            ),
          ],
        );
      },
    ),
  );
}
