import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import 'bots.dart';
import 'discord_ui.dart';
import '../i18n.dart';

/// Los otros bots en la app (1.3.0, 2026-12-17): Cinammon Music, Live y Security en cada servidor (como el dashboard
/// de bot.cinammon.net) y sus webs: musica., live., security. y shards.cinammon.net.

String mmss(num? ms) {
  if (ms == null) return 'en directo';
  final t = (ms / 1000).round(), h = t ~/ 3600, m = t % 3600 ~/ 60, s = t % 60;
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}' : '$m:${s.toString().padLeft(2, '0')}';
}

int _sum(List<Map<String, dynamic>> days, String k, [int from = 0]) => days.skip(from).fold(0, (a, x) => a + ((x[k] as num?)?.toInt() ?? 0));

class _Tiles extends StatelessWidget {
  const _Tiles(this.items);
  final List<(IconData, String, num, String)> items;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = (box.maxWidth - 8) / 2;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (i, l, v, s) in items)
            SizedBox(
              width: w,
              child: Box(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(i, size: 14, color: C.pink),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: C.muted, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(fmt(v), style: orbitron(size: 20, weight: 800)),
                    Text(s, style: const TextStyle(color: C.muted, fontSize: 11.5)),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _Sel extends StatelessWidget {
  const _Sel(this.label, this.value, this.onTap, {this.enabled = true});
  final String label, value;
  final VoidCallback onTap;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: InkWell(
      onTap: enabled ? onTap : null,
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700, color: enabled ? C.text : C.muted),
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

Future<String?> _elegir(BuildContext context, String title, List<(String, String)> opts, String? current, {String? none}) async {
  final r = await pickOptions(
    context,
    title: title,
    canNone: none != null,
    options: [for (final (v, l) in opts) DOpt(v, l, on: v == current)],
  );
  if (r == null) return current;
  return r.isEmpty ? null : r.first;
}

/* ================================================================ un bot en un servidor */

class OtroBotScreen extends StatefulWidget {
  const OtroBotScreen({super.key, required this.g, required this.b, required this.title});
  final String g, b, title;
  @override
  State<OtroBotScreen> createState() => _OtroBotScreenState();
}

class _OtroBotScreenState extends State<OtroBotScreen> {
  Map<String, dynamic>? r;
  Map<String, dynamic>? draft;
  String? error;
  bool busy = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    load();
    // Lo que suena cambia solo: se refresca cada 15 s mientras se mira
    if (widget.b == 'musica' || widget.b == 'noticias') timer = Timer.periodic(const Duration(seconds: 15), (_) => load(quiet: true));
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> load({bool quiet = false}) async {
    try {
      final d = await Api.i.get('/bot/otro?g=${widget.g}&b=${widget.b}');
      if (d['link'] == true) throw ApiError('Vincula tu Discord en Cuenta.');
      if (!mounted) return;
      setState(() {
        r = d;
        error = null;
        final cfg = dm(dm(d['info'])['cfg']);
        if (draft == null && cfg.isNotEmpty) draft = {...cfg};
      });
    } catch (e) {
      if (mounted && !quiet) setState(() => error = '$e');
    }
  }

  Future<void> act(Map<String, dynamic> body) async {
    setState(() => busy = true);
    final res = await botPost(context, '/bot/otro', {'g': widget.g, 'b': widget.b, ...body}, okMsg: 'Hecho.');
    if (!mounted) return;
    if (res != null && body['accion'] == 'guardar') draft = null;
    await load();
    if (mounted) setState(() => busy = false);
  }

  bool get dirty => draft != null && draft.toString() != dm(dm(r?['info'])['cfg']).toString();

  @override
  Widget build(BuildContext context) {
    final d = r;
    Widget body;
    if (d == null) {
      body = Center(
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
      );
    } else if (d['error'] != null && d['down'] != true) {
      body = ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            '${d['error']}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: C.muted),
          ),
        ],
      );
    } else {
      body = RefreshIndicator(
        color: C.pink,
        onRefresh: load,
        child: AbsorbPointer(
          absorbing: busy,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: switch (widget.b) {
              'nela' => _nela(dm(d['nela'])),
              'minecraft' => _mc(dm(d['minecraft'])),
              _ when d['down'] == true => [_nota(LucideIcons.triangleAlert, '${d['name'] ?? widget.title} no responde ahora mismo (puede que se esté reiniciando). Prueba en un minuto.')],
              _ when dm(d['info'])['inGuild'] != true => _noEsta(d),
              'musica' => _musica(d),
              'noticias' => _live(d),
              _ => _security(d),
            },
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: body,
    );
  }

  Widget _nota(IconData i, String t) => Box(
    color: C.tint,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(i, size: 18, color: C.pink),
        const SizedBox(width: 10),
        Expanded(child: Text(t)),
      ],
    ),
  );

  List<Widget> _noEsta(Map<String, dynamic> d) => [
    Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${d['name'] ?? widget.title} no está en este servidor', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 6),
          Text(switch (widget.b) {
            'musica' => 'Añádelo para poner música y radio en tus canales de voz con /poner y /radio, y controlarlo desde aquí.',
            'noticias' => 'Añádelo para escuchar las noticias y el fútbol de cada país en tus canales de voz con /noticias y /futbol.',
            _ => 'Añádelo para frenar ataques, raids, spam y estafas, y para pedir verificación al entrar.',
          }, style: const TextStyle(color: C.muted)),
          const SizedBox(height: 12),
          if (d['invite'] != null)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(onPressed: () => openUrl(context, '${d['invite']}', external: true), icon: const Icon(LucideIcons.plus, size: 18), label: Text('Añadir ${d['name'] ?? ''}')),
                OutlinedButton.icon(onPressed: load, icon: const Icon(LucideIcons.rotateCcw, size: 16), label: const Text('Ya lo he añadido')),
              ],
            ),
        ],
      ),
    ),
  ];

  /* ---------------------------------------------------------------- Music */

  List<(String, String)> _voz(Map<String, dynamic> d) => [
    for (final c in dl(d['channels'])) ('${c['id']}', '${c['stage'] == true ? 'Escenario · ' : ''}${c['name']}${(c['category'] ?? '') != '' ? ' (${c['category']})' : ''}'),
  ];

  List<Widget> _musica(Map<String, dynamic> d) {
    final i = dm(d['info']), s = i['session'] == null ? null : dm(i['session']), c = draft ?? {};
    final stations = dl(i['stations']);
    final st = dm(i['stats']), days = dl(st['days']);
    final rd = s == null || s['radio'] == null ? null : dm(s['radio']);
    final t = s == null || s['now'] == null ? null : dm(s['now']);
    final official = i['official'] == true;
    String stName(String? k) => '${stations.firstWhere((x) => x['key'] == k, orElse: () => {'name': rd != null && rd['key'] == k ? rd['name'] : (k ?? '—')})['name']}';
    return [
      const SectionTitle('Ahora'),
      Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s == null)
              Text('No está en ningún canal de voz. Entra en uno y escribe /poner o /radio${official ? '.' : ', o pon un canal de radio 24/7 en Ajustes.'}', style: const TextStyle(color: C.muted))
            else ...[
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: t?['art'] != null
                        ? Image.network('${t!['art']}', width: 64, height: 64, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox(width: 64, height: 64))
                        : Container(
                            width: 64,
                            height: 64,
                            color: C.tintStrong,
                            child: Icon(rd != null ? LucideIcons.radio : LucideIcons.music, color: C.pink, size: 30),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rd != null ? '${rd['name']}' : (t != null ? '${t['title']}' : 'Sin canción'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                        Text(
                          rd != null
                              ? '${rd['is247'] == true ? 'Radio 24/7' : 'Radio'}${rd['sleeping'] == true ? ' · en pausa hasta que entre alguien' : (rd['live'] != null ? ' · ${rd['live']}' : '')}'
                              : (t != null ? '${t['author']} · ${mmss(t['length'] as num?)}${t['byName'] != null ? ' · pedida por ${t['byName']}' : ''}' : ''),
                          style: const TextStyle(color: C.muted, fontSize: 12.5),
                        ),
                        Text('${dm(s['channel'])['name']} · ${fmt(s['listeners'])} escuchando${s['paused'] == true ? ' · en pausa' : ''}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (rd == null) ...[
                    s['paused'] == true ? _btn(LucideIcons.play, 'Seguir', () => act({'accion': 'seguir'})) : _btn(LucideIcons.pause, 'Pausa', () => act({'accion': 'pausa'})),
                    _btn(LucideIcons.skipForward, 'Saltar', () => act({'accion': 'saltar'})),
                    _btn(LucideIcons.repeat, 'Repetir: ${const {'no': 'no', 'cancion': 'canción', 'cola': 'cola'}[s['loop']] ?? 'no'}', () => act({'accion': 'repetir'})),
                    _btn(LucideIcons.shuffle, 'Mezclar', ((s['queueLen'] as num?) ?? 0) < 2 ? null : () => act({'accion': 'mezclar'})),
                    _btn(LucideIcons.trash2, 'Vaciar cola', ((s['queueLen'] as num?) ?? 0) == 0 ? null : () => act({'accion': 'vaciar'})),
                  ],
                  if (!(rd != null && rd['is247'] == true))
                    _btn(LucideIcons.circleStop, 'Parar y sacarlo', () async {
                      if (await _confirm('¿Parar y sacar el bot del canal?')) act({'accion': 'parar'});
                    }),
                ],
              ),
              const SizedBox(height: 6),
              _Volumen(value: ((s['volume'] as num?) ?? 80).toDouble(), onEnd: (v) => act({'accion': 'volumen', 'nivel': v.round()})),
              if (rd == null && dl(s['queue']).isNotEmpty) ...[
                Text('En cola · ${fmt(s['queueLen'])} canciones · ${mmss(s['total'] as num?)}', style: const TextStyle(color: C.muted, fontSize: 12)),
                for (final (k, q) in dl(s['queue']).take(15).indexed)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: SizedBox(
                      width: 22,
                      child: Text('${k + 1}', style: const TextStyle(color: C.muted)),
                    ),
                    title: Text('${q['title']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(mmss(q['length'] as num?), style: const TextStyle(color: C.muted, fontSize: 11.5)),
                    trailing: IconButton(icon: const Icon(LucideIcons.x, size: 17), onPressed: () => act({'accion': 'quitar', 'pos': k + 1})),
                  ),
              ],
            ],
            const SizedBox(height: 10),
            _Sel('Poner una radio', rd != null ? '${rd['name']}' : 'Elige una emisora', () async {
              final k = await _elegir(context, 'Emisora', [for (final x in stations) ('${x['key']}', '${x['name']}${x['rd'] == true ? ' · República Dominicana' : ''}')], rd?['key'] as String?);
              if (k != null && k != rd?['key']) act({'accion': 'radio', 'emisora': k});
            }),
            const Text('Las canciones se piden con /poner en Discord o desde Música en la app.', style: TextStyle(color: C.muted, fontSize: 12)),
          ],
        ),
      ),
      const SectionTitle('Ajustes'),
      Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Volumen al empezar a sonar: ${c['volume'] ?? 80} %', style: const TextStyle(fontWeight: FontWeight.w700)),
            Slider(value: (((c['volume'] as num?) ?? 80).toDouble()).clamp(1, 150), min: 1, max: 150, activeColor: C.pink, onChanged: (v) => setState(() => c['volume'] = v.round())),
            if (!official) ...[
              _Sel(
                'Rol DJ',
                c['dj'] == null ? 'Sin rol DJ: todos pueden controlar la música' : '@${dl(d['roles']).firstWhere((x) => x['id'] == c['dj'], orElse: () => {'name': 'rol'})['name']}',
                () async {
                  final v = await _elegir(context, 'Rol DJ', [for (final x in dl(d['roles'])) ('${x['id']}', '@${x['name']}')], c['dj'] as String?, none: 'Sin rol DJ');
                  setState(() => c['dj'] = v);
                },
              ),
              const Text(
                'Con rol DJ, pausar, saltar, parar, el volumen y la radio son solo para quien lo tiene y para quien administra el servidor. Pedir canciones sigue abierto a todos.',
                style: TextStyle(color: C.muted, fontSize: 12),
              ),
              const SizedBox(height: 10),
              _Sel(
                'Radio 24/7',
                c['ch247'] == null
                    ? 'Apagada'
                    : (c['ch247'] == '__new' ? 'Crear un canal nuevo: «Radio 24/7»' : _voz(d).firstWhere((x) => x.$1 == c['ch247'], orElse: () => ('', 'Canal actual (el bot no lo ve)')).$2),
                () async {
                  final v = await _elegir(context, 'Canal de la radio 24/7', [('__new', '+ Crear un canal nuevo: «Radio 24/7»'), ..._voz(d)], c['ch247'] as String?, none: 'Apagada');
                  setState(() => c['ch247'] = v);
                },
              ),
            ] else
              const Text('En Cinammon la radio 24/7 vive en su escenario; aquí eliges su emisora.', style: TextStyle(color: C.muted, fontSize: 12)),
            if (c['ch247'] != null || official)
              _Sel('Emisora de la radio 24/7', stName(c['st247'] as String?), () async {
                final v = await _elegir(context, 'Emisora 24/7', [for (final x in stations) ('${x['key']}', '${x['name']}')], c['st247'] as String?);
                setState(() => c['st247'] = v);
              }),
            const SizedBox(height: 6),
            _guardar(),
          ],
        ),
      ),
      const SectionTitle('Estadísticas'),
      _Tiles([
        (LucideIcons.music, 'Canciones · 30 días', _sum(days, 'p'), '${fmt(_sum(days, 'p', 23))} en 7 días'),
        (LucideIcons.clock, 'Minutos de música', _sum(days, 'min'), '30 días'),
        (LucideIcons.radio, 'Radios puestas', _sum(days, 'r'), '30 días'),
        (LucideIcons.terminal, 'Comandos', _sum(days, 'c'), '30 días'),
      ]),
      const SizedBox(height: 10),
      Box(
        child: Barras(values: [for (final x in days) ((x['p'] as num?) ?? 0).toDouble()], labels: [for (final x in days) '${x['d']}']),
      ),
      if (dl(st['top']).isNotEmpty) ...[
        const SectionTitle('Las más pedidas'),
        Box(
          child: Column(
            children: [
              for (final x in dl(st['top']))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text('${x['t']}', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      Text(fmt(x['n'] as num?), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    ];
  }

  Widget _guardar() => Align(
    alignment: Alignment.centerLeft,
    child: FilledButton.icon(onPressed: dirty ? () => act({'accion': 'guardar', 'cfg': draft}) : null, icon: const Icon(LucideIcons.save, size: 17), label: const Text('Guardar')),
  );

  Widget _btn(IconData i, String l, VoidCallback? f) => OutlinedButton.icon(onPressed: f, icon: Icon(i, size: 16), label: Text(l));

  Future<bool> _confirm(String q) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: C.card,
          content: Text(q),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sí')),
          ],
        ),
      ) ==
      true;

  /* ---------------------------------------------------------------- Live */

  List<(String, String)> _paises(Map<String, dynamic> i) => [
    for (final c in dl(i['countries'])) ('${c['k']}', '${c['name']}${c['local'] != null && c['local'] != c['name'] ? ' · ${c['local']}' : ''}${c['world'] == true ? ' (resto del mundo)' : ''}'),
  ];

  String? _pais, _modo;

  List<Widget> _live(Map<String, dynamic> d) {
    final i = dm(d['info']), s = i['session'] == null ? null : dm(i['session']), c = draft ?? {};
    final st = dm(i['stats']), days = dl(st['days']);
    final official = i['official'] == true;
    final paises = _paises(i);
    String pName(String? k) => paises.firstWhere((x) => x.$1 == k, orElse: () => ('', k ?? '')).$2;
    _pais ??= s?['country'] as String?;
    _modo ??= s?['mode'] == 'futbol' ? 'futbol' : 'live';
    return [
      const SectionTitle('Ahora'),
      Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s == null)
              Text('No está en ningún canal de voz. Entra en uno y escribe /noticias directo o /futbol${official ? '.' : ', o pon un canal fijo en Ajustes.'}', style: const TextStyle(color: C.muted))
            else ...[
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: C.tintStrong, borderRadius: BorderRadius.circular(12)),
                    child: Icon(s['mode'] == 'futbol' ? LucideIcons.goal : (s['mode'] == 'brief' ? LucideIcons.newspaper : LucideIcons.radio), color: C.pink),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s['sleeping'] == true ? 'Esperando a que entre alguien' : '${s['station'] ?? 'Cargando la emisora'}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        Text(
                          s['sleeping'] == true
                              ? 'En el canal fijo suena en cuanto entra alguien.'
                              : '${const {'futbol': 'Fútbol', 'brief': 'Resumen de titulares', 'live': 'Noticias'}[s['mode']] ?? 'Noticias'} de ${s['countryName']}',
                          style: const TextStyle(color: C.muted, fontSize: 12.5),
                        ),
                        Text('${s['channelName']}${s['fixed'] == true ? ' (canal fijo)' : ''} · ${fmt(s['listeners'])} escuchando', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
              if (s['sleeping'] != true) ...[
                const SizedBox(height: 12),
                _Sel('País', pName(_pais), () async {
                  final v = await _elegir(context, 'País', paises, _pais);
                  setState(() => _pais = v);
                }),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'live', label: Text('Noticias'), icon: Icon(LucideIcons.radio, size: 16)),
                    ButtonSegment(value: 'futbol', label: Text('Fútbol'), icon: Icon(LucideIcons.goal, size: 16)),
                  ],
                  selected: {_modo!},
                  onSelectionChanged: (v) => setState(() => _modo = v.first),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(onPressed: () => act({'accion': 'poner', 'country': _pais, 'modo': _modo}), icon: const Icon(LucideIcons.play, size: 16), label: const Text('Poner')),
                    _btn(LucideIcons.skipForward, 'Otra emisora', ((s['stations'] as num?) ?? 0) < 2 ? null : () => act({'accion': 'siguiente'})),
                    if (s['fixed'] != true)
                      _btn(LucideIcons.circleStop, 'Parar y sacarlo', () async {
                        if (await _confirm('¿Parar y sacar el bot del canal?')) act({'accion': 'parar'});
                      }),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
      const SectionTitle('Ajustes'),
      Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Sel('País del servidor', c['country'] == null ? 'El de cada persona (su /pais)' : pName(c['country'] as String?), () async {
              final v = await _elegir(context, 'País del servidor', paises, c['country'] as String?, none: 'El de cada persona');
              setState(() => c['country'] = v);
            }),
            const Text('Con país del servidor, /noticias y /futbol ponen ese país si no se elige otro.', style: TextStyle(color: C.muted, fontSize: 12)),
            const SizedBox(height: 10),
            if (!official) ...[
              _Sel(
                'Canal fijo',
                c['ch'] == null
                    ? 'Sin canal fijo'
                    : (c['ch'] == '__new' ? 'Crear un canal nuevo: «Cinammon Live»' : _voz(d).firstWhere((x) => x.$1 == c['ch'], orElse: () => ('', 'Canal actual (el bot no lo ve)')).$2),
                () async {
                  final v = await _elegir(context, 'Canal fijo', [('__new', '+ Crear un canal nuevo: «Cinammon Live»'), ..._voz(d)], c['ch'] as String?, none: 'Sin canal fijo');
                  setState(() => c['ch'] = v);
                },
              ),
              const Text('El bot se queda siempre en ese canal: suena en cuanto entra alguien y se calla cuando se vacía. Mejor si es un escenario.', style: TextStyle(color: C.muted, fontSize: 12)),
            ] else
              const Text('En Cinammon el canal fijo es su escenario de noticias y fútbol.', style: TextStyle(color: C.muted, fontSize: 12)),
            const SizedBox(height: 10),
            _guardar(),
          ],
        ),
      ),
      const SectionTitle('Estadísticas'),
      _Tiles([
        (LucideIcons.radio, 'Noticias puestas', _sum(days, 'n'), '30 días'),
        (LucideIcons.goal, 'Fútbol puesto', _sum(days, 'f'), '30 días'),
        (LucideIcons.newspaper, 'Resúmenes leídos', _sum(days, 'b'), '30 días'),
        (LucideIcons.terminal, 'Comandos', _sum(days, 'c'), '30 días'),
      ]),
      const SizedBox(height: 10),
      Box(
        child: Barras(values: [for (final x in days) (((x['n'] as num?) ?? 0) + ((x['f'] as num?) ?? 0) + ((x['b'] as num?) ?? 0)).toDouble()], labels: [for (final x in days) '${x['d']}']),
      ),
      for (final (k, title, key) in [('countries', 'Países más oídos', 'name'), ('stations', 'Emisoras más oídas', 'n')])
        if (dl(st[k]).isNotEmpty) ...[
          SectionTitle(title),
          Box(
            child: Column(
              children: [
                for (final x in dl(st[k]))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(child: Text('${x[key]}', maxLines: 1, overflow: TextOverflow.ellipsis)),
                        Text(fmt(x['v'] as num?), style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
    ];
  }

  /* ---------------------------------------------------------------- Security */

  static const _guards = [
    ('nuke', 'Antiataques', 'Frena a quien borra canales o roles, banea o expulsa en masa, y recupera lo borrado.'),
    ('raid', 'Antirraid', 'Si entran muchas cuentas de golpe, pausa las invitaciones y las aísla una hora.'),
    ('spam', 'Antispam', 'Mensajes seguidos, repetidos o con demasiadas menciones.'),
    ('scam', 'Estafas', 'Borra al momento los enlaces que imitan a Discord o Steam.'),
    ('invites', 'Invitaciones', 'Borra las invitaciones a otros servidores.'),
  ];

  List<Widget> _security(Map<String, dynamic> d) {
    final i = dm(d['info']), c = draft ?? {}, ro = i['canEdit'] != true;
    final st = dm(i['stats']), days = dl(st['days']);
    final chans = [for (final x in dl(i['channels'])) ('${x['id']}', '#${x['name']}${x['category'] != null ? ' (${x['category']})' : ''}')];
    final roles = [for (final x in dl(i['roles'])) ('${x['id']}', '@${x['name']}')];
    String lab(List<(String, String)> l, dynamic v, String none) => v == null || '$v' == '' ? none : l.firstWhere((x) => x.$1 == '$v', orElse: () => ('', '$v')).$2;
    Future<void> pick(String key, String title, List<(String, String)> l, {String? none, bool number = false}) async {
      final v = await _elegir(context, title, l, c[key] == null ? null : '${c[key]}', none: none);
      setState(() => c[key] = number ? int.tryParse(v ?? '0') : v);
    }

    const levels = [('suave', 'Suave: deja más margen'), ('normal', 'Normal'), ('estricto', 'Estricto: frena antes')];
    const bots = [('off', 'No hacer nada'), ('alert', 'Solo avisar'), ('verified', 'Expulsar los que Discord no ha verificado'), ('block', 'Expulsar todos')];
    const ages = [('0', 'Sin edad mínima'), ('1', '1 día'), ('3', '3 días'), ('7', '7 días'), ('30', '30 días')];
    const vModes = [('off', 'Apagada: entra todo el mundo directo'), ('button', 'Botón: pulsar «Verificarme»'), ('captcha', 'Captcha: escribir el código de una imagen')];
    const vWho = [('0', 'Todas las cuentas que entren'), ('7', 'Solo cuentas de menos de 7 días'), ('30', 'Solo cuentas de menos de 30 días'), ('90', 'Solo cuentas de menos de 90 días')];
    const vKick = [('0', 'Se queda sin ver nada'), ('1', 'Expulsar a la hora (puede volver)'), ('24', 'Expulsar a las 24 horas (puede volver)')];
    final v = dm(i['verify']);
    return [
      if (ro) ...[
        _nota(LucideIcons.lock, 'Puedes verlo, pero solo el dueño del servidor y sus personas de confianza cambian los ajustes de Security. El dueño te añade con /confianza poner.'),
        const SizedBox(height: 10),
      ],
      for (final w in (i['warn'] as List? ?? [])) ...[_nota(LucideIcons.triangleAlert, '$w'), const SizedBox(height: 10)],
      const SectionTitle('Protecciones'),
      Box(
        child: Column(
          children: [
            for (final (k, t, s) in _guards)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(s, style: const TextStyle(color: C.muted, fontSize: 12.5)),
                value: c[k] == true,
                activeThumbColor: C.pink,
                onChanged: ro ? null : (x) => setState(() => c[k] = x),
              ),
          ],
        ),
      ),
      const SectionTitle('Ajustes'),
      Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Sel('Canal de avisos', lab(chans, c['log'], 'Sin canal: los ataques se avisan al dueño por privado'), () => pick('log', 'Canal de avisos', chans, none: 'Sin canal'), enabled: !ro),
            _Sel('Nivel', lab(levels, c['level'], 'Normal'), () => pick('level', 'Nivel', levels), enabled: !ro),
            _Sel('Bots nuevos', lab(bots, c['bots'], 'No hacer nada'), () => pick('bots', 'Bots nuevos', bots), enabled: !ro),
            _Sel('Edad mínima de la cuenta', lab(ages, c['age'] ?? 0, 'Sin edad mínima'), () => pick('age', 'Edad mínima', ages, number: true), enabled: !ro),
            Text(
              'Con edad mínima, las cuentas de Discord más nuevas salen del servidor al entrar y reciben un aviso por privado. Canal trampa: ${i['trap'] != null ? 'puesto' : 'ninguno'} (se cambia con /trampa). Personas de confianza: ${fmt(i['trust'] as num?)}.',
              style: const TextStyle(color: C.muted, fontSize: 12),
            ),
          ],
        ),
      ),
      if (i['official'] != true) ...[
        const SectionTitle('Verificación al entrar'),
        Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Quien entra no ve el servidor hasta verificarse; los que ya están no cambian. También con /verificacion.', style: TextStyle(color: C.muted, fontSize: 12.5)),
              const SizedBox(height: 10),
              _Sel('Modo', lab(vModes, c['vMode'] ?? 'off', 'Apagada'), () => pick('vMode', 'Verificación', vModes), enabled: !ro),
              if ((c['vMode'] ?? 'off') != 'off') ...[
                _Sel('Para quién', lab(vWho, c['vWho'] ?? 0, 'Todas'), () => pick('vWho', 'Para quién', vWho, number: true), enabled: !ro),
                _Sel('Si no se verifica', lab(vKick, c['vKick'] ?? 0, 'Se queda sin ver nada'), () => pick('vKick', 'Si no se verifica', vKick, number: true), enabled: !ro),
                _Sel('Rol al verificarse', lab(roles, c['vGive'], 'Ninguno: solo se quita «Sin verificar»'), () => pick('vGive', 'Rol al verificarse', roles, none: 'Ninguno'), enabled: !ro),
              ],
              if (dm(i['cfg'])['vMode'] != null && dm(i['cfg'])['vMode'] != 'off')
                Text(
                  'Canal: ${v['channel'] != null ? 'puesto' : 'borrado'} · rol: ${v['role'] != null ? '@${dm(v['role'])['name']}' : 'borrado'} · ${fmt(v['pending'] as num?)} sin verificar ahora.',
                  style: const TextStyle(color: C.muted, fontSize: 12),
                ),
              if (!ro && dm(i['cfg'])['vMode'] != null && dm(i['cfg'])['vMode'] != 'off')
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => act({
                      'accion': 'guardar',
                      'cfg': {'vFix': true},
                    }),
                    icon: const Icon(LucideIcons.rotateCcw, size: 15),
                    label: const Text('Rehacer canal y rol'),
                  ),
                ),
            ],
          ),
        ),
      ],
      if (!ro) ...[
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: dirty
              ? () async {
                  if (c['vMode'] == 'off' &&
                      dm(i['cfg'])['vMode'] != 'off' &&
                      dm(i['cfg'])['vMode'] != null &&
                      !await _confirm('¿Apagar la verificación? Se borran el rol «Sin verificar» y el canal de verificación.')) {
                    return;
                  }
                  act({'accion': 'guardar', 'cfg': draft});
                }
              : null,
          icon: const Icon(LucideIcons.save, size: 17),
          label: const Text('Guardar'),
        ),
      ],
      const SectionTitle('Lo que ha frenado'),
      _Tiles([
        (LucideIcons.siren, 'Ataques frenados', _sum(days, 'a'), '30 días'),
        (LucideIcons.users, 'Raids', _sum(days, 'r'), '30 días'),
        (LucideIcons.messageSquareX, 'Spam y estafas', _sum(days, 's'), '${fmt(_sum(days, 's', 23))} en 7 días'),
        (LucideIcons.userPlus, 'Verificados', _sum(days, 'v'), '30 días'),
      ]),
      const SizedBox(height: 10),
      Box(
        child: Barras(values: [for (final x in days) (((x['a'] as num?) ?? 0) + ((x['r'] as num?) ?? 0) + ((x['s'] as num?) ?? 0)).toDouble()], labels: [for (final x in days) '${x['d']}']),
      ),
    ];
  }

  /* ---------------------------------------------------------------- Nela y Crónicas (solo en Cinammon) */

  List<Widget> _nela(Map<String, dynamic> n) => [
    _Tiles([
      (LucideIcons.users, 'En el canal', (n['inside'] as num?) ?? 0, 'personas ahora'),
      (LucideIcons.messageCircle, 'Preguntas hoy', (n['today'] as num?) ?? 0, 'hasta ${fmt(n['perDay'] as num?)} por persona'),
    ]),
    const SizedBox(height: 10),
    Box(
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: n['online'] == true ? C.green : C.muted, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(n['online'] == true ? 'Conectada' : 'Desconectada', style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(n['connected'] == true ? ' · dentro del canal de voz' : ' · fuera del canal', style: const TextStyle(color: C.muted)),
        ],
      ),
    ),
    const SizedBox(height: 10),
    _nota(
      LucideIcons.info,
      'Nela atiende por voz en «soporte vip» a los rangos VIP: te escucha, contesta en voz alta y escribe debajo lo que dice. Solo está en Cinammon y no tiene ajustes por servidor.',
    ),
  ];

  List<Widget> _mc(Map<String, dynamic> m) {
    Widget box(String title, Map<String, dynamic> x, {String? extra}) => Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.pickaxe, size: 17),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: x['online'] == true ? C.green : C.muted, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(x['online'] == true ? 'Encendido' : 'No responde'),
              Text(' · ${fmt(x['count'] as num?)} jugando · mc.cinammon.net', style: const TextStyle(color: C.muted)),
            ],
          ),
          if (extra != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(extra, style: const TextStyle(color: C.muted, fontSize: 12.5)),
            ),
          if ((x['players'] as List?)?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final p in x['players'] as List) Kicker('$p')]),
          ],
        ],
      ),
    );
    return [
      box('Minijuegos', dm(m['mini'])),
      box('Crónicas de Cinammon', dm(m['cronicas']), extra: dm(m['cronicas'])['whitelist'] == true ? 'En obra con lista blanca: abre a todo el mundo el 21 de diciembre.' : null),
      _nota(LucideIcons.info, '${m['name'] ?? 'Cinammon Crónicas'} publica las novedades de Minecraft y responde a /mc (estado, ip, vincular, temporada). Solo está en Cinammon.'),
    ];
  }
}

class _Volumen extends StatefulWidget {
  const _Volumen({required this.value, required this.onEnd});
  final double value;
  final ValueChanged<double> onEnd;
  @override
  State<_Volumen> createState() => _VolumenState();
}

class _VolumenState extends State<_Volumen> {
  double? v;
  @override
  Widget build(BuildContext context) {
    final x = (v ?? widget.value).clamp(1, 150).toDouble();
    return Row(
      children: [
        const Icon(LucideIcons.volume2, size: 18, color: C.muted),
        Expanded(
          child: Slider(
            value: x,
            min: 1,
            max: 150,
            activeColor: C.pink,
            onChanged: (n) => setState(() => v = n),
            onChangeEnd: (n) {
              widget.onEnd(n);
              v = null;
            },
          ),
        ),
        SizedBox(
          width: 48,
          child: Text(
            '${x.round()} %',
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/* ================================================================ Música (musica.cinammon.net) */

class MusicaScreen extends StatefulWidget {
  const MusicaScreen({super.key});
  @override
  State<MusicaScreen> createState() => _MusicaScreenState();
}

class _MusicaScreenState extends State<MusicaScreen> {
  Map<String, dynamic>? d;
  List<Map<String, dynamic>> results = [];
  final q = TextEditingController();
  bool searching = false, busy = false;
  String? error;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    load();
    timer = Timer.periodic(const Duration(seconds: 10), (_) => load());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final r = await Api.i.get('/bot/musica');
      if (mounted) {
        setState(() {
          d = r;
          error = null;
        });
      }
    } catch (e) {
      if (mounted && d == null) setState(() => error = '$e');
    }
  }

  Future<Map<String, dynamic>?> act(Map<String, dynamic> body, {bool quiet = false}) async {
    setState(() => busy = true);
    try {
      final r = await Api.i.post('/bot/musica', body);
      if (!mounted) return r;
      if (r['error'] != null) {
        toast(context, '${r['error']}');
        return null;
      }
      if (!quiet) toast(context, r['ok'] is String ? '${r['ok']}' : (r['message'] is String ? '${r['message']}' : 'Hecho.'));
      return r;
    } catch (e) {
      if (mounted) toast(context, '$e');
      return null;
    } finally {
      if (mounted) setState(() => busy = false);
      load();
    }
  }

  Future<void> buscar() async {
    final t = q.text.trim();
    if (t.isEmpty) return;
    setState(() => searching = true);
    final r = await act({'accion': 'buscar', 'q': t}, quiet: true);
    if (mounted) {
      setState(() {
        results = dl(r?['results']);
        searching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = d;
    return Scaffold(
      appBar: AppBar(title: const Text('Música')),
      body: data == null
          ? Center(
              child: error == null ? CircularProgressIndicator(color: C.pink) : Text(error!, style: const TextStyle(color: C.muted)),
            )
          : RefreshIndicator(
              color: C.pink,
              onRefresh: load,
              child: AbsorbPointer(absorbing: busy && !searching, child: _body(data)),
            ),
    );
  }

  Widget _body(Map<String, dynamic> d) {
    final bot = dm(d['bot']), me = dm(d['me']), voice = me['voice'] == null ? null : dm(me['voice']);
    final user = dm(d['user']);
    final sessions = dl(d['sessions']);
    final mine = sessions.where((s) => dm(s['guild'])['id'] == me['sessionGuild']).firstOrNull;
    final stations = dl(d['stations']);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        Row(
          children: [
            Avatar(url: bot['avatar'] as String?, name: '${bot['name'] ?? 'Cinammon Music'}', size: 50),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${bot['name'] ?? 'Cinammon Music'}', style: orbitron(size: 17, weight: 800)),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(color: d['online'] == true ? C.green : C.muted, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        d['online'] == true ? (d['lavalink'] == true ? 'En línea' : 'En línea, sin reproductor ahora mismo') : 'Sin conexión',
                        style: const TextStyle(color: C.muted, fontSize: 12.5),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (user['discord'] == false)
          Box(color: C.tint, child: const Text('Vincula tu Discord en Cuenta para pedir canciones y controlar la música.'))
        else
          Box(
            color: voice != null ? C.tint : null,
            child: Row(
              children: [
                Icon(voice != null ? LucideIcons.headphones : LucideIcons.micOff, color: voice != null ? C.pink : C.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    voice != null
                        ? 'Estás en ${voice['channelName']} · ${voice['guildName']}${me['inBotChannel'] == true ? ', con el bot.' : '.'}'
                        : 'Entra en un canal de voz en Discord para pedir canciones y la radio: el bot va a tu canal.',
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ),
              ],
            ),
          ),
        const SectionTitle('Pedir una canción'),
        TextField(
          controller: q,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => buscar(),
          decoration: InputDecoration(
            hintText: tr('Canción, artista o enlace'),
            prefixIcon: const Icon(LucideIcons.search, size: 18),
            suffixIcon: searching
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : IconButton(onPressed: buscar, icon: const Icon(LucideIcons.arrowRight)),
          ),
        ),
        const SizedBox(height: 8),
        for (final t in results.take(10))
          Box(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network('${t['art']}', width: 64, height: 40, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox(width: 64, height: 40)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${t['title']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                      Text(
                        '${t['author']} · ${mmss(t['length'] as num?)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: C.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: tr('Poner'),
                  onPressed: voice == null ? () => toast(context, 'Entra antes en un canal de voz en Discord.') : () => act({'accion': 'poner', 'q': '${t['uri'] ?? t['id']}'}),
                  icon: Icon(LucideIcons.circlePlay, color: C.pink),
                ),
              ],
            ),
          ),
        if (mine != null) ...[const SectionTitle('Sonando en tu servidor'), _Sesion(s: mine, act: act)],
        for (final s in sessions.where((s) => s != mine)) ...[SectionTitle('${dm(s['guild'])['name']}'), _Sesion(s: s, act: act, readOnly: true)],
        const SectionTitle('Radios'),
        Text('Hay ${fmt((d['rdCount'] as num? ?? 0) + stations.length)} emisoras; las de cada país se buscan en Discord con /radio emisora.', style: const TextStyle(color: C.muted, fontSize: 12.5)),
        const SizedBox(height: 8),
        for (final s in stations)
          Box(
            padding: const EdgeInsets.all(12),
            onTap: voice == null ? () => toast(context, 'Entra antes en un canal de voz en Discord.') : () => act({'accion': 'radio', 'emisora': '${s['key']}'}),
            child: Row(
              children: [
                const IconTile(LucideIcons.radio, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${s['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('${s['desc'] ?? ''}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                    ],
                  ),
                ),
                Icon(LucideIcons.play, color: C.pink, size: 18),
              ],
            ),
          ),
      ],
    );
  }
}

class _Sesion extends StatelessWidget {
  const _Sesion({required this.s, required this.act, this.readOnly = false});
  final Map<String, dynamic> s;
  final Future<Map<String, dynamic>?> Function(Map<String, dynamic>, {bool quiet}) act;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final rd = s['radio'] == null ? null : dm(s['radio']);
    final t = s['now'] == null ? null : dm(s['now']);
    final queue = dl(s['queue']);
    return Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: t?['art'] != null
                    ? Image.network('${t!['art']}', width: 60, height: 60, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox(width: 60, height: 60))
                    : Container(
                        width: 60,
                        height: 60,
                        color: C.tintStrong,
                        child: Icon(rd != null ? LucideIcons.radio : LucideIcons.music, color: C.pink),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rd != null ? '${rd['name']}' : (t != null ? '${t['title']}' : 'Sin canción'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      rd != null
                          ? (rd['sleeping'] == true ? 'Radio 24/7 · en pausa hasta que entre alguien' : (rd['live'] != null ? '${rd['live']}' : 'Radio'))
                          : (t != null ? '${t['author']} · ${mmss(t['length'] as num?)}' : ''),
                      maxLines: 2,
                      style: const TextStyle(color: C.muted, fontSize: 12.5),
                    ),
                    Text('${dm(s['channel'])['name']} · ${fmt(s['listeners'])} escuchando', style: const TextStyle(color: C.muted, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          if (!readOnly && rd == null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(tooltip: tr('Mezclar'), onPressed: () => act({'accion': 'mezclar'}), icon: const Icon(LucideIcons.shuffle)),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: C.pink),
                  onPressed: () => act({'accion': s['paused'] == true ? 'seguir' : 'pausa'}),
                  icon: Icon(s['paused'] == true ? LucideIcons.play : LucideIcons.pause, color: Colors.white),
                ),
                IconButton(tooltip: tr('Saltar'), onPressed: () => act({'accion': 'saltar'}), icon: const Icon(LucideIcons.skipForward)),
                IconButton(
                  tooltip: tr('Repetir'),
                  onPressed: () => act({'accion': 'repetir'}),
                  icon: Icon(s['loop'] == 'cancion' ? LucideIcons.repeat1 : LucideIcons.repeat, color: s['loop'] != 'no' ? C.pink : null),
                ),
                IconButton(tooltip: tr('Parar'), onPressed: () => act({'accion': 'parar'}), icon: const Icon(LucideIcons.circleStop)),
              ],
            ),
            _Volumen(value: ((s['volume'] as num?) ?? 80).toDouble(), onEnd: (v) => act({'accion': 'volumen', 'nivel': v.round()}, quiet: true)),
          ],
          if (rd == null && queue.isNotEmpty) ...[
            Text('En cola · ${fmt(s['queueLen'])}', style: const TextStyle(color: C.muted, fontSize: 12)),
            for (final (k, x) in queue.take(10).indexed)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: SizedBox(
                  width: 22,
                  child: Text('${k + 1}', style: const TextStyle(color: C.muted)),
                ),
                title: Text('${x['title']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: readOnly ? null : IconButton(icon: const Icon(LucideIcons.x, size: 16), onPressed: () => act({'accion': 'quitar', 'pos': k + 1})),
              ),
          ],
        ],
      ),
    );
  }
}

/* ================================================================ Live (live.cinammon.net) */

class LiveScreen extends StatelessWidget {
  const LiveScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cinammon Live')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/bot/live'),
      builder: (context, d, reload) {
        final cs = dl(d['countries']);
        final now = d['now'] == null ? null : dm(d['now']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Noticias y fútbol',
              icon: LucideIcons.radio,
              title: 'Cinammon Live',
              sub: 'Las emisoras de noticias y el fútbol de cada país, en directo en tus canales de voz con /noticias y /futbol.',
            ),
            const SizedBox(height: 10),
            Box(
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: d['online'] == true ? C.green : C.muted, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(d['online'] == true ? 'En línea · ${cs.length} países' : 'Sin conexión ahora mismo', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            if (now != null) ...[
              const SectionTitle('Sonando en Cinammon'),
              Box(
                child: Text('${now['station'] ?? now['name'] ?? ''}${now['countryName'] != null ? ' · ${now['countryName']}' : ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => openUrl(context, '${d['invite']}', external: true),
              icon: const Icon(LucideIcons.plus, size: 18),
              label: const Text('Añadir Cinammon Live a un servidor'),
            ),
            const SectionTitle('Países'),
            for (final c in cs)
              Box(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${c['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          if (c['local'] != null && c['local'] != c['name']) Text('${c['local']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    Kicker('${fmt(c['radio'] as num?)} radios', icon: LucideIcons.radio),
                    const SizedBox(width: 6),
                    Kicker('${fmt(c['sport'] as num?)} fútbol', icon: LucideIcons.goal, color: C.green),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}

/* ================================================================ Security (security.cinammon.net) */

class SecurityScreen extends StatelessWidget {
  const SecurityScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cinammon Security')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/bot/security'),
      builder: (context, d, reload) {
        final s = dm(d['sec']), tot = dm(s['total']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Protección',
              icon: LucideIcons.shield,
              title: 'Cinammon Security',
              sub: 'Frena ataques, raids, spam y estafas, y pide verificación al entrar. Se ajusta con /seguridad y /verificacion, o desde Tus servidores.',
            ),
            const SizedBox(height: 10),
            _Tiles([
              (LucideIcons.server, 'Servidores protegidos', (s['servers'] as num?) ?? 0, s['online'] == true ? 'en línea' : 'sin conexión'),
              (LucideIcons.siren, 'Ataques frenados', (tot['a'] as num?) ?? 0, 'en total'),
              (LucideIcons.users, 'Raids frenados', (tot['r'] as num?) ?? 0, 'en total'),
              (LucideIcons.messageSquareX, 'Spam y estafas', (tot['s'] as num?) ?? 0, 'borrados'),
            ]),
            const SectionTitle('Qué hace'),
            for (final (i, t, x) in const [
              (LucideIcons.shieldCheck, 'Antiataques', 'Frena a quien borra canales o roles, banea o expulsa en masa, y recupera lo borrado.'),
              (LucideIcons.users, 'Antirraid', 'Si entran muchas cuentas de golpe, pausa las invitaciones y las aísla una hora.'),
              (LucideIcons.messageSquareX, 'Antispam', 'Mensajes seguidos, repetidos o con demasiadas menciones.'),
              (LucideIcons.link, 'Estafas', 'Borra al momento los enlaces que imitan a Discord o Steam.'),
              (LucideIcons.userPlus, 'Verificación', 'Botón o captcha al entrar, con expulsión si no se verifica.'),
            ])
              Box(
                child: Row(
                  children: [
                    IconTile(i, size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t, style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(x, style: const TextStyle(color: C.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => openUrl(context, '${d['invite']}', external: true),
              icon: const Icon(LucideIcons.plus, size: 18),
              label: const Text('Añadir Cinammon Security a un servidor'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => irA(context, const ServidoresBotScreen()),
              icon: const Icon(LucideIcons.slidersHorizontal, size: 18),
              label: const Text('Ajustarlo en tus servidores'),
            ),
          ],
        );
      },
    ),
  );
}

/* ================================================================ Shards (shards.cinammon.net) */

class ShardsScreen extends StatelessWidget {
  const ShardsScreen({super.key});

  String _desde(num? ms) {
    if (ms == null) return '';
    final d = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms.toInt()));
    if (d.inDays > 0) return '${d.inDays} d ${d.inHours % 24} h';
    if (d.inHours > 0) return '${d.inHours} h ${d.inMinutes % 60} min';
    return '${d.inMinutes} min';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Shards')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/bot/shards'),
      builder: (context, d, reload) {
        final bots = dl(d['bots']);
        final servers = dl(d['servers']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Estado de los bots',
              icon: LucideIcons.activity,
              title: 'Shards',
              sub: 'Cada bot de Cinammon, sus conexiones a Discord (shards), el ping y en cuántos servidores está.',
            ),
            const SizedBox(height: 10),
            for (final b in bots)
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Avatar(url: b['avatar'] as String?, name: '${b['name']}', size: 40),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('${b['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        ),
                        Kicker(b['ok'] == true && b['stale'] != true ? 'En línea' : 'Sin datos', color: b['ok'] == true && b['stale'] != true ? C.green : C.muted),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _dato(LucideIcons.server, '${fmt(b['guilds'] as num?)} servidores'),
                        _dato(LucideIcons.users, '${fmt(b['members'] as num?)} miembros'),
                        _dato(LucideIcons.gauge, '${b['ping']} ms'),
                        _dato(LucideIcons.memoryStick, '${b['memory_mb']} MB'),
                        _dato(LucideIcons.clock, 'encendido hace ${_desde(b['process_since'] as num?)}'),
                      ],
                    ),
                    for (final s in dl(b['shards']))
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(color: s['status'] == 'online' ? C.green : C.amber, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 6),
                            Text('Shard ${s['id']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                            Text(' · ${s['ping']} ms · ${fmt(s['guilds'] as num?)} servidores', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            if (servers.isNotEmpty) ...[
              const SectionTitle('Servidores con el bot'),
              for (final s in servers)
                Box(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: s['icon'] != null
                            ? Image.network(
                                'https://cdn.discordapp.com/icons/${s['id']}/${s['icon']}.png?size=64',
                                width: 36,
                                height: 36,
                                errorBuilder: (_, _, _) => Container(width: 36, height: 36, color: C.tintStrong, alignment: Alignment.center, child: Text('${s['name']}'.characters.first)),
                              )
                            : Container(width: 36, height: 36, color: C.tintStrong, alignment: Alignment.center, child: Text('${s['name']}'.characters.first)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${s['name']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text('${fmt(s['members'] as num?)} miembros', style: const TextStyle(color: C.muted, fontSize: 12)),
                    ],
                  ),
                ),
            ],
          ],
        );
      },
    ),
  );

  Widget _dato(IconData i, String t) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(i, size: 14, color: C.pink),
      const SizedBox(width: 4),
      Text(t, style: const TextStyle(fontSize: 12.5)),
    ],
  );
}
