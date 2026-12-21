import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import 'servidores.dart';
import '../i18n.dart';
import '../nieve.dart';

/// Patrocinio y Publicidad con pantallas propias (1.1.2): servidor a cambio de promoción. Portada con los
/// paquetes, la solicitud, y Mi patrocinio / Mi publicidad con el enlace, los textos, las capturas semanales y el nivel.

int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};

String _n(num n) {
  final s = n.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '$b';
}

Color _hex(String? h, [Color def = const Color(0xFFEC4899)]) {
  final v = int.tryParse((h ?? '').replaceAll('#', ''), radix: 16);
  return v == null ? def : Color(0xFF000000 | v);
}

/// «captura de el anuncio» → «captura del anuncio».
String _de(dynamic t) => 'de $t'.replaceFirst(RegExp(r'^de el '), 'del ');

String _fecha(String? iso) {
  final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  return d == null ? '' : '${d.day}/${d.month}/${d.year}';
}

Color _estadoColor(String s) => switch (s) {
  'active' => C.green,
  'approved' || 'awaiting' || 'pending' => C.amber,
  'warned' => const Color(0xFFF97316),
  'paused' || 'rejected' || 'ended' => const Color(0xFFEF4444),
  _ => C.muted,
};

class _Estado extends StatelessWidget {
  const _Estado(this.status, this.label);
  final String status, label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: _estadoColor(status).withValues(alpha: .15), borderRadius: BorderRadius.circular(99)),
    child: Text(
      label,
      style: TextStyle(color: _estadoColor(status), fontWeight: FontWeight.w700, fontSize: 12),
    ),
  );
}

/// Textos listos para copiar.
List<Widget> _textos(BuildContext context, List<Map<String, dynamic>> texts) => [
  for (final k in texts)
    Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${k['label']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                IconButton(
                  tooltip: tr('Copiar'),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: '${k['text']}'));
                    toast(context, 'Copiado.');
                  },
                  icon: const Icon(LucideIcons.copy, size: 18),
                ),
              ],
            ),
            if (k['hint'] != null) Text('${k['hint']}', style: const TextStyle(color: C.muted, fontSize: 12)),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(10)),
              child: SelectableText('${k['text']}', style: const TextStyle(fontSize: 13)),
            ),
          ],
        ),
      ),
    ),
];

Widget _enlace(BuildContext context, String link, int clicks, int signups) => Box(
  color: C.tint,
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Tu enlace', style: TextStyle(color: C.muted, fontSize: 12)),
      const SizedBox(height: 2),
      SelectableText(link, style: const TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(child: _dato(_n(clicks), 'visitas')),
          Expanded(child: _dato(_n(signups), 'registros')),
          FilledButton.tonalIcon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: link));
              toast(context, 'Enlace copiado.');
            },
            icon: const Icon(LucideIcons.copy, size: 16),
            label: const Text('Copiar'),
          ),
        ],
      ),
    ],
  ),
);

Widget _dato(String v, String l) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(v, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
    Text(l, style: const TextStyle(color: C.muted, fontSize: 12)),
  ],
);

/// Elegir una imagen y subirla como captura.
Future<bool> _subirCaptura(BuildContext context, String path, Map<String, String> fields) async {
  final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 90);
  if (x == null || !context.mounted) return false;
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(child: Cargando()),
  );
  try {
    final r = await Api.i.multipart(path, fields, fileField: 'proof', files: [File(x.path)]);
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      toast(context, '${r['message'] ?? 'Captura enviada.'}');
    }
    return true;
  } on ApiError catch (e) {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      toast(context, e.message);
    }
  } catch (_) {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      toast(context, 'Sin conexión. Prueba otra vez.');
    }
  }
  return false;
}

Widget _capturas(List<Map<String, dynamic>> proofs, String Function(Map<String, dynamic>) titulo) => Box(
  child: Column(
    children: [
      for (final p in proofs)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Icon(
                switch ('${p['status']}') {
                  'approved' => LucideIcons.circleCheck,
                  'rejected' => LucideIcons.circleX,
                  _ => LucideIcons.clock,
                },
                color: _estadoColor(p['status'] == 'approved' ? 'active' : (p['status'] == 'rejected' ? 'rejected' : 'pending')),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo(p), style: const TextStyle(fontWeight: FontWeight.w600)),
                    if ((p['note'] ?? '').toString().isNotEmpty) Text('${p['note']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                  ],
                ),
              ),
              Text(ago('${p['at']}'), style: const TextStyle(color: C.muted, fontSize: 12)),
            ],
          ),
        ),
    ],
  ),
);

/* ================================================================== patrocinio */

class PatrocinioScreen extends StatelessWidget {
  const PatrocinioScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Patrocinio', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/patrocinio'),
      builder: (context, d, reload) {
        final mine = _l(d['mine']);
        Future<void> ir(Widget w) async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
          await reload();
        }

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
                      Icon(LucideIcons.sparkles, color: C.pink, size: 30),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text('Tu servidor, a cambio de hablar de Cinammon', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Para series de Minecraft, streamers, creadores y comunidades grandes. Te damos el servidor y tú anuncias Cinammon cada semana. Quien entra por tu enlace se lleva ${d['welcome_coins']} cinetas de regalo.',
                    style: const TextStyle(color: C.muted),
                  ),
                ],
              ),
            ),
            if (mine.isNotEmpty) ...[
              const SectionTitle('Mis patrocinios'),
              for (final s in mine)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Box(
                    onTap: () => ir(MiPatrocinioScreen(id: _i(s['id']))),
                    child: Row(
                      children: [
                        Icon(LucideIcons.star, color: C.amber),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('${s['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        ),
                        _Estado('${s['status']}', '${s['label']}'),
                        const Icon(LucideIcons.chevronRight, color: C.muted),
                      ],
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 12),
            if (d['can_apply'] == true)
              FilledButton.icon(
                onPressed: () => ir(SolicitarPatrocinioScreen(data: d)),
                icon: const Icon(LucideIcons.send),
                label: const Text('Pedir un patrocinio'),
              )
            else
              const Text('Ya tienes el máximo de patrocinios abiertos.', style: TextStyle(color: C.muted)),
            const SectionTitle('Paquetes'),
            for (final t in _l(d['tiers']))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  child: Row(
                    children: [
                      Icon(LucideIcons.server, color: C.cyan),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${t['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text('${t['spec']} · ${t['players']} jugadores', style: const TextStyle(color: C.muted, fontSize: 13)),
                          ],
                        ),
                      ),
                      Text(_i(t['min_audience']) == 0 ? 'para empezar' : 'desde ${_n(_i(t['min_audience']))}', style: const TextStyle(color: C.muted, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Text('La cifra es tu audiencia: tus seguidores con el peso de cada red. El equipo puede ajustar el paquete al aprobar.', style: TextStyle(color: C.muted, fontSize: 12)),
            ),
            const SectionTitle('Qué pedimos a cambio'),
            for (final x in _l(d['duties']))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${x['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('${x['how']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                    ],
                  ),
                ),
              ),
            if (_l(d['sponsors']).isNotEmpty) ...[
              const SectionTitle('Ya patrocinamos a'),
              Box(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in _l(d['sponsors']))
                      Chip(
                        avatar: Icon(LucideIcons.star, size: 14, color: C.amber),
                        label: Text('${s['name']}'),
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
}

class MiPatrocinioScreen extends StatelessWidget {
  const MiPatrocinioScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mi patrocinio', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/patrocinio/$id'),
      builder: (context, d, reload) {
        final sp = _m(d['sp']);
        final live = ['approved', 'active', 'warned', 'paused'].contains(sp['status']);
        final chart = d['chart'] == null ? null : _l(d['chart']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Box(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('${sp['name']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                      ),
                      _Estado('${sp['status']}', '${sp['label']}'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${sp['kind']}${sp['tier'] != null ? ' · paquete ${sp['tier']}' : ''}', style: const TextStyle(color: C.muted)),
                  const SizedBox(height: 4),
                  Text('${sp['spec']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                  if (sp['ends_at'] != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Del ${sp['starts_at'] == null ? '—' : _fecha('${sp['starts_at']}')} al ${_fecha('${sp['ends_at']}')}${sp['days_left'] != null && _i(sp['days_left']) >= 0 ? ' · quedan ${sp['days_left']} días' : ''}',
                      style: const TextStyle(color: C.muted, fontSize: 13),
                    ),
                  ],
                  if ((sp['reject_reason'] ?? '').toString().isNotEmpty) ...[const SizedBox(height: 8), Text('Motivo: ${sp['reject_reason']}', style: const TextStyle(color: Color(0xFFEF4444)))],
                ],
              ),
            ),
            if (sp['server'] != null) ...[
              const SizedBox(height: 8),
              Box(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ServidoresScreen())),
                child: Row(
                  children: [
                    const Icon(LucideIcons.server, color: C.cyan),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('Tu servidor: ${_m(sp['server'])['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    const Text('En Servidores', style: TextStyle(color: C.muted, fontSize: 12)),
                  ],
                ),
              ),
            ],
            if (sp['link_works'] == true) ...[const SizedBox(height: 8), _enlace(context, '${sp['link']}', _i(sp['clicks']), _i(sp['signups']))],
            if (chart != null && chart.isNotEmpty) ...[const SectionTitle('Últimos 14 días'), Box(child: _Barras(chart))],
            if (live && _l(d['duties']).isNotEmpty) ...[
              const SectionTitle('Capturas de cada semana'),
              for (final x in _l(d['duties']))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Box(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text('${x['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            ),
                            if (x['due'] != null)
                              Text(
                                'antes del ${_fecha('${x['due']}')}',
                                style: TextStyle(color: DateTime.tryParse('${x['due']}')?.isBefore(DateTime.now()) == true ? const Color(0xFFEF4444) : C.muted, fontSize: 12),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('Sube una captura ${_de(x['proof'])}.', style: const TextStyle(color: C.muted, fontSize: 13)),
                        const SizedBox(height: 10),
                        FilledButton.tonalIcon(
                          onPressed: () async {
                            if (await _subirCaptura(context, '/patrocinio/$id/captura', {'kind': '${x['key']}'})) await reload();
                          },
                          icon: const Icon(LucideIcons.imageUp, size: 18),
                          label: const Text('Subir captura'),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            if (_l(d['texts']).isNotEmpty) ...[const SectionTitle('Textos para tu anuncio'), ..._textos(context, _l(d['texts']))],
            if (_l(d['proofs']).isNotEmpty) ...[const SectionTitle('Capturas enviadas'), _capturas(_l(d['proofs']), (p) => '${p['kind_name']}')],
          ],
        );
      },
    ),
  );
}

class _Barras extends StatelessWidget {
  const _Barras(this.d);
  final List<Map<String, dynamic>> d;
  @override
  Widget build(BuildContext context) {
    final max = d.fold<int>(1, (a, x) => [a, _i(x['visits']), _i(x['signups'])].reduce((p, q) => p > q ? p : q));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 10, height: 10, color: C.cyan),
            const Text(' visitas   ', style: TextStyle(color: C.muted, fontSize: 12)),
            Container(width: 10, height: 10, color: C.pink),
            const Text(' registros', style: TextStyle(color: C.muted, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 90,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final x in d)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Container(
                            height: 2 + 85 * _i(x['visits']) / max,
                            decoration: BoxDecoration(color: C.cyan, borderRadius: BorderRadius.circular(3)),
                          ),
                        ),
                        const SizedBox(width: 1),
                        Expanded(
                          child: Container(
                            height: 2 + 85 * _i(x['signups']) / max,
                            decoration: BoxDecoration(color: C.pink, borderRadius: BorderRadius.circular(3)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class SolicitarPatrocinioScreen extends StatefulWidget {
  const SolicitarPatrocinioScreen({super.key, required this.data});
  final Map<String, dynamic> data;
  @override
  State<SolicitarPatrocinioScreen> createState() => _SolicitarPatrocinioScreenState();
}

class _Red {
  String? key;
  final url = TextEditingController();
  final count = TextEditingController();
}

class _SolicitarPatrocinioScreenState extends State<SolicitarPatrocinioScreen> {
  final name = TextEditingController(), desc = TextEditingController(), offer = TextEditingController(), discord = TextEditingController();
  final players = TextEditingController(text: '10'), plugins = TextEditingController(), server = TextEditingController();
  late String kind = _m(widget.data['kinds']).keys.first;
  int? egg;
  bool accept = false, busy = false;
  final redes = [_Red()];

  @override
  Widget build(BuildContext context) {
    final nets = _l(widget.data['networks']);
    final eggs = _l(widget.data['eggs']);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pedir un patrocinio', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          TextField(
            controller: name,
            decoration: InputDecoration(labelText: tr('Nombre del proyecto'), hintText: tr('Tu serie, canal o comunidad')),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: kind,
            decoration: InputDecoration(labelText: tr('Tipo')),
            items: [for (final e in _m(widget.data['kinds']).entries) DropdownMenuItem(value: e.key, child: Text('${e.value}'))],
            onChanged: (s) => setState(() => kind = s ?? kind),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: desc,
            minLines: 3,
            maxLines: 6,
            maxLength: 2000,
            decoration: InputDecoration(labelText: tr('Cuéntanos tu proyecto'), alignLabelWithHint: true),
          ),
          TextField(
            controller: offer,
            minLines: 2,
            maxLines: 5,
            maxLength: 1500,
            decoration: InputDecoration(labelText: tr('Qué harías para anunciar Cinammon'), alignLabelWithHint: true),
          ),
          const SectionTitle('Tus redes'),
          for (final r in redes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Box(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: r.key,
                            isExpanded: true,
                            decoration: InputDecoration(labelText: tr('Red'), isDense: true),
                            items: [for (final n in nets) DropdownMenuItem(value: '${n['key']}', child: Text('${n['name']}'))],
                            onChanged: (s) => setState(() => r.key = s),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 120,
                          child: TextField(
                            controller: r.count,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(labelText: tr('Seguidores'), isDense: true),
                          ),
                        ),
                        if (redes.length > 1) IconButton(onPressed: () => setState(() => redes.remove(r)), icon: const Icon(LucideIcons.x, size: 18)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: r.url,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: tr('Enlace'),
                        isDense: true,
                        hintText: '${nets.firstWhere((n) => n['key'] == r.key, orElse: () => {})['link_hint'] ?? 'https://…'}',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (redes.length < 8) TextButton.icon(onPressed: () => setState(() => redes.add(_Red())), icon: const Icon(LucideIcons.plus), label: const Text('Añadir otra red')),
          const SizedBox(height: 8),
          TextField(
            controller: discord,
            decoration: InputDecoration(labelText: tr('Invitación de tu Discord (opcional)'), hintText: tr('https://discord.gg/…')),
          ),
          const SectionTitle('Tu servidor'),
          TextField(
            controller: server,
            maxLength: 40,
            decoration: InputDecoration(labelText: tr('Nombre del servidor')),
          ),
          DropdownButtonFormField<int>(
            initialValue: egg,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr('Qué instalamos')),
            items: [
              for (final e in eggs)
                DropdownMenuItem(
                  value: _i(e['id']),
                  child: Text('${e['name']}', overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => egg = v),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: players,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: tr('Jugadores a la vez')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: plugins,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: tr('Plugins o mods (aprox.)')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          CheckboxListTile(
            value: accept,
            onChanged: (v) => setState(() => accept = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Acepto subir una captura cada semana de cada obligación. Si no, el servidor se pausa.', style: TextStyle(fontSize: 14)),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: busy ? null : _enviar, icon: const Icon(LucideIcons.send), label: const Text('Enviar solicitud')),
        ],
      ),
    );
  }

  Future<void> _enviar() async {
    String? falta;
    final rows = redes.where((r) => r.key != null && (int.tryParse(r.count.text.trim()) ?? 0) > 0).toList();
    if (name.text.trim().length < 2) falta = 'Pon el nombre del proyecto.';
    if (falta == null && desc.text.trim().length < 20) falta = 'Cuéntanos un poco más de tu proyecto (20 letras como mínimo).';
    if (falta == null && offer.text.trim().length < 10) falta = 'Di qué harías para anunciar Cinammon.';
    if (falta == null && rows.isEmpty) falta = 'Añade al menos una red con tus seguidores.';
    if (falta == null && server.text.trim().length < 3) falta = 'Ponle un nombre a tu servidor.';
    if (falta == null && egg == null) falta = 'Elige qué instalamos en tu servidor.';
    if (falta == null && !accept) falta = 'Tienes que aceptar las capturas semanales.';
    if (falta != null) {
      toast(context, falta);
      return;
    }
    setState(() => busy = true);
    try {
      final r = await Api.i.post('/patrocinio', {
        'name': name.text.trim(),
        'kind': kind,
        'description': desc.text.trim(),
        'offer': offer.text.trim(),
        'networks': [
          for (final x in rows) {'key': x.key, 'url': x.url.text.trim().isEmpty ? null : x.url.text.trim(), 'count': int.parse(x.count.text.trim())},
        ],
        if (discord.text.trim().isNotEmpty) 'discord_invite': discord.text.trim(),
        'players': int.tryParse(players.text.trim()) ?? 10,
        if (plugins.text.trim().isNotEmpty) 'plugins': int.tryParse(plugins.text.trim()) ?? 0,
        'egg_id': egg,
        'server_name': server.text.trim(),
        'accept': true,
      });
      if (mounted) {
        toast(context, '${r['message']}');
        Navigator.pop(context);
      }
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
    if (mounted) setState(() => busy = false);
  }
}

/* ================================================================== publicidad */

class PublicidadScreen extends StatelessWidget {
  const PublicidadScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Publicidad', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/publicidad'),
      builder: (context, d, reload) {
        final mine = _l(d['mine']);
        final nets = _l(d['networks']);
        final byKey = {for (final n in nets) '${n['key']}': n};
        Future<void> ir(Widget w) async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
          await reload();
        }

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
                      Icon(LucideIcons.megaphone, color: C.pink, size: 30),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text('Anuncia Cinammon y gana un servidor', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tienes un grupo, canal o perfil: publica nuestro anuncio una vez cada ${d['every']} días y te damos un servidor según tus miembros. Ya lo hacen ${d['count']} comunidades.',
                    style: const TextStyle(color: C.muted),
                  ),
                ],
              ),
            ),
            if (mine.isNotEmpty) ...[
              const SectionTitle('Mis grupos y perfiles'),
              for (final c in mine)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Box(
                    onTap: () => ir(MiAnuncioScreen(id: _i(c['id']))),
                    child: Row(
                      children: [
                        Icon(LucideIcons.messageCircle, color: _hex(byKey['${c['network']}']?['color'] as String?)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${c['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text('${byKey['${c['network']}']?['name'] ?? c['network']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                            ],
                          ),
                        ),
                        _Estado('${c['status']}', '${c['label']}'),
                        const Icon(LucideIcons.chevronRight, color: C.muted),
                      ],
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 12),
            if (mine.length < _i(d['per_user']))
              FilledButton.icon(
                onPressed: () => ir(SolicitarPublicidadScreen(data: d)),
                icon: const Icon(LucideIcons.plus),
                label: const Text('Apuntar un grupo o perfil'),
              )
            else
              const Text('Ya tienes el máximo de grupos y perfiles.', style: TextStyle(color: C.muted)),
            const SectionTitle('Redes'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final n in nets)
                  Chip(
                    avatar: CircleAvatar(backgroundColor: _hex(n['color'] as String?), radius: 6),
                    label: Text('${n['name']} · desde ${_n(_i(n['min']))} ${n['unit']}'),
                  ),
              ],
            ),
            const SectionTitle('Niveles'),
            for (final t in _l(d['tiers']))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Box(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.server, color: C.cyan, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('${t['ram']} · ${t['cpu_pct']} % CPU · ${t['disk_gb']} GB', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      Text('desde ${_n(_i(t['min_members']))} miembros', style: const TextStyle(color: C.muted, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            const Text('En redes de seguidores (TikTok, Instagram…) hacen falta más: cada red tiene su peso.', style: TextStyle(color: C.muted, fontSize: 12)),
            if (_l(d['promoters']).isNotEmpty) ...[
              const SectionTitle('Quién nos anuncia'),
              Box(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in _l(d['promoters']).take(30))
                      Chip(
                        avatar: CircleAvatar(backgroundColor: _hex(byKey['${p['network']}']?['color'] as String?), radius: 6),
                        label: Text('${p['name']}'),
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
}

class MiAnuncioScreen extends StatelessWidget {
  const MiAnuncioScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mi publicidad', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/publicidad/$id'),
      builder: (context, d, reload) {
        final c = _m(d['c']);
        final t = d['tier'] == null ? null : _m(d['tier']);
        final color = _hex(c['color'] as String?);
        final due = c['next_ad_due'] == null ? null : DateTime.tryParse('${c['next_ad_due']}')?.toLocal();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Box(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.messageCircle, color: color, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('${c['name']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                      ),
                      _Estado('${c['status']}', '${c['label']}'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${c['network_name']} · ${_n(_i(c['members_verified'] ?? c['members_reported']))} ${c['unit']}${c['members_verified'] == null ? ' (sin comprobar)' : ''}',
                    style: const TextStyle(color: C.muted),
                  ),
                  if (t != null) Text('Servidor: ${t['ram']} · ${t['cpu_pct']} % CPU · ${t['disk_gb']} GB', style: const TextStyle(color: C.muted, fontSize: 13)),
                  if ((c['staff_note'] ?? '').toString().isNotEmpty) ...[const SizedBox(height: 6), Text('Nota del equipo: ${c['staff_note']}', style: const TextStyle(color: C.amber, fontSize: 13))],
                ],
              ),
            ),
            if (c['server'] != null) ...[
              const SizedBox(height: 8),
              Box(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ServidoresScreen())),
                child: Row(
                  children: [
                    const Icon(LucideIcons.server, color: C.cyan),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('Tu servidor: ${_m(c['server'])['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    const Text('En Servidores', style: TextStyle(color: C.muted, fontSize: 12)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            _enlace(context, '${c['link']}', _i(c['clicks']), _i(c['signups'])),
            if (c['status'] != 'rejected' && c['status'] != 'pending') ...[
              const SectionTitle('Captura del anuncio'),
              Box(
                color: c['status'] == 'warned' ? const Color(0x22F97316) : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      due == null
                          ? 'Publica el anuncio en tu ${c['network_name']} y sube la captura: con eso se crea tu servidor.'
                          : (due.isBefore(DateTime.now())
                                ? 'Toca subir la captura del anuncio. Si no, el servidor se pausa.'
                                : 'La siguiente, antes del ${due.day}/${due.month}. Cada ${d['every']} días.'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text('Captura ${_de(c['proof_ad'])}.', style: const TextStyle(color: C.muted, fontSize: 13)),
                    const SizedBox(height: 10),
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        if (await _subirCaptura(context, '/publicidad/$id/captura', {'kind': 'ad'})) await reload();
                      },
                      icon: const Icon(LucideIcons.imageUp, size: 18),
                      label: const Text('Subir captura del anuncio'),
                    ),
                  ],
                ),
              ),
            ],
            if (c['members_blocked'] == null) ...[
              const SectionTitle('Captura de miembros'),
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Captura ${_de(c['proof_members'])}.', style: const TextStyle(color: C.muted, fontSize: 13)),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        if (await _subirCaptura(context, '/publicidad/$id/captura', {'kind': 'members'})) await reload();
                      },
                      icon: const Icon(LucideIcons.users, size: 18),
                      label: const Text('Subir captura de miembros'),
                    ),
                  ],
                ),
              ),
            ],
            if (_l(d['tiers']).where((x) => x['can'] == true).length > 1) ...[
              const SectionTitle('Nivel del servidor'),
              Box(
                child: Column(
                  children: [
                    for (final x in _l(d['tiers']).where((x) => x['can'] == true))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(x['current'] == true ? LucideIcons.circleCheck : LucideIcons.circle, color: x['current'] == true ? C.green : C.muted),
                        title: Text('${x['ram']}'),
                        subtitle: Text('${x['label']}'),
                        onTap: x['current'] == true
                            ? null
                            : () async {
                                try {
                                  final r = await Api.i.post('/publicidad/$id/nivel', {'tier_id': x['id']});
                                  if (context.mounted) toast(context, '${r['message']}');
                                  await reload();
                                } on ApiError catch (e) {
                                  if (context.mounted) toast(context, e.message);
                                }
                              },
                      ),
                  ],
                ),
              ),
            ],
            if (_l(d['texts']).isNotEmpty) ...[const SectionTitle('El anuncio para copiar'), ..._textos(context, _l(d['texts']))],
            if (_l(d['proofs']).isNotEmpty) ...[
              const SectionTitle('Capturas enviadas'),
              _capturas(_l(d['proofs']), (p) => p['kind'] == 'ad' ? 'Anuncio' : 'Miembros${p['members'] != null ? ': ${_n(_i(p['members']))}' : ''}'),
            ],
          ],
        );
      },
    ),
  );
}

class SolicitarPublicidadScreen extends StatefulWidget {
  const SolicitarPublicidadScreen({super.key, required this.data});
  final Map<String, dynamic> data;
  @override
  State<SolicitarPublicidadScreen> createState() => _SolicitarPublicidadScreenState();
}

class _SolicitarPublicidadScreenState extends State<SolicitarPublicidadScreen> {
  String? net;
  final name = TextEditingController(), members = TextEditingController(), link = TextEditingController(), server = TextEditingController();
  int? egg;
  File? proof;
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final nets = _l(widget.data['networks']);
    final n = nets.firstWhere((x) => x['key'] == net, orElse: () => {});
    final eggs = _l(widget.data['eggs']);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Apuntar un grupo o perfil', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const Text('¿Dónde vas a anunciar Cinammon?', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final x in nets)
                ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: _hex(x['color'] as String?), radius: 6),
                  label: Text('${x['name']}'),
                  selected: net == x['key'],
                  onSelected: (_) => setState(() => net = '${x['key']}'),
                ),
            ],
          ),
          if (net != null) ...[
            const SizedBox(height: 16),
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: 'Nombre de tu ${n['what'] ?? 'grupo'}'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: members,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: '¿Cuántos ${n['unit']} tienes?', helperText: 'Mínimo ${_n(_i(n['min']))}.'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: link,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(labelText: n['chat'] == true ? 'Enlace de invitación (opcional)' : 'Enlace de tu perfil o canal', hintText: '${n['link_hint'] ?? ''}'),
            ),
            const SectionTitle('Tu servidor'),
            TextField(
              controller: server,
              maxLength: 40,
              decoration: InputDecoration(labelText: tr('Nombre del servidor')),
            ),
            DropdownButtonFormField<int>(
              initialValue: egg,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr('Qué instalamos')),
              items: [
                for (final e in eggs)
                  DropdownMenuItem(
                    value: _i(e['id']),
                    child: Text('${e['name']}', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => egg = v),
            ),
            const SectionTitle('Captura'),
            Text('Sube una captura ${_de(n['proof_members'])}.', style: const TextStyle(color: C.muted)),
            const SizedBox(height: 10),
            if (proof != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(proof!, height: 180, fit: BoxFit.cover),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 90);
                if (x != null) setState(() => proof = File(x.path));
              },
              icon: const Icon(LucideIcons.imageUp),
              label: Text(proof == null ? 'Elegir captura' : 'Cambiar captura'),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(onPressed: busy ? null : () => _enviar(n), icon: const Icon(LucideIcons.send), label: const Text('Enviar')),
          ],
        ],
      ),
    );
  }

  Future<void> _enviar(Map<String, dynamic> n) async {
    String? falta;
    if (name.text.trim().length < 2) falta = 'Pon el nombre.';
    if (falta == null && (int.tryParse(members.text.trim()) ?? 0) < _i(n['min'])) falta = 'En ${n['name']} hacen falta al menos ${n['min']} ${n['unit']}.';
    if (falta == null && n['chat'] != true && link.text.trim().isEmpty) falta = 'Pon el enlace de tu perfil o canal.';
    if (falta == null && server.text.trim().length < 3) falta = 'Ponle un nombre a tu servidor.';
    if (falta == null && egg == null) falta = 'Elige qué instalamos en tu servidor.';
    if (falta == null && proof == null) falta = 'Sube la captura.';
    if (falta != null) {
      toast(context, falta);
      return;
    }
    setState(() => busy = true);
    try {
      final r = await Api.i.multipart(
        '/publicidad',
        {
          'network': net!,
          'name': name.text.trim(),
          'members': members.text.trim(),
          if (link.text.trim().isNotEmpty) 'invite_link': link.text.trim(),
          'egg_id': '$egg',
          'server_name': server.text.trim(),
        },
        fileField: 'proof',
        files: [proof!],
      );
      if (mounted) {
        toast(context, '${r['message']}');
        Navigator.pop(context);
      }
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    }
    if (mounted) setState(() => busy = false);
  }
}
