import 'dart:async';

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:qr_flutter/qr_flutter.dart';

import '../api.dart';
import '../ui.dart';
import 'secciones.dart';
import '../i18n.dart';

/// Secciones que solo salen en algunos servidores, igual que en la web (2026-12-17): Jugadores y Ajustes del juego
/// (Minecraft), Plugins y mods, Aplicaciones, lo de GTA (MTA / SA-MP / FiveM / RageMP), WhatsApp y Publicidad.

const _rojo = Color(0xFFEF4444);
const _verde = Color(0xFF22C55E);

/* ------------------------------------------------------------------ Jugadores (Minecraft) */

class JugadoresSeccion extends StatelessWidget {
  const JugadoresSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  Future<void> _accion(BuildContext c, String action, {String? target, String? reason, Future<void> Function()? reload}) async {
    await act(c, () => Api.i.post('/servers/$id/players', {'action': action, 'target': ?target, 'reason': ?reason}));
    if (reload != null) {
      await Future<void>.delayed(const Duration(milliseconds: 900)); // el servidor tarda un poco en guardar las listas
      await reload();
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Jugadores', style: TextStyle(fontWeight: FontWeight.w800)),
        bottom: TabBar(
          indicatorColor: C.pink,
          labelColor: C.pink,
          unselectedLabelColor: C.muted,
          tabs: const [Tab(text: 'Conectados'), Tab(text: 'Todos'), Tab(text: 'Listas')],
        ),
      ),
      body: TabBarView(
        children: [
          Loader<Map<String, dynamic>>(
            load: () => Api.i.get('/servers/$id/players/online'),
            builder: (c, d, reload) {
              final pl = (d['players'] as List? ?? const []);
              return lista([
                Box(
                  child: Row(
                    children: [
                      Icon(d['reachable'] == true ? LucideIcons.wifi : LucideIcons.wifiOff, color: d['reachable'] == true ? _verde : _rojo),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d['reachable'] == true ? '${d['online']} de ${d['max']} conectados' : 'El servidor no contesta', style: const TextStyle(fontWeight: FontWeight.w800)),
                            if (d['version'] != null) Text('${d['version']}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (pl.isEmpty) vacio(LucideIcons.users, 'No hay nadie jugando ahora.'),
                for (final p in pl)
                  _Persona(
                    name: p is Map ? '${p['name']}' : '$p',
                    sub: 'Conectado',
                    online: true,
                    actions: const {'kick': 'Echar', 'ban': 'Banear', 'op': 'Dar OP'},
                    onAction: (a) => _pedirMotivo(c, a, p is Map ? '${p['name']}' : '$p', reload),
                  ),
              ]);
            },
          ),
          Loader<Map<String, dynamic>>(
            load: () => Api.i.get('/servers/$id/players/roster'),
            builder: (c, d, reload) {
              final pl = ll(d['players']);
              return lista([
                if (pl.isEmpty) vacio(LucideIcons.users, 'Todavía no ha entrado nadie.'),
                for (final p in pl)
                  _Persona(
                    name: '${p['name']}',
                    sub: [
                      p['online'] == true ? 'Conectado' : 'Visto ${fecha(p['last_seen'])}',
                      if (mm(p['stats'])['play_ticks'] != null) '${((mm(p['stats'])['play_ticks'] as num) / 72000).toStringAsFixed(1)} h jugadas',
                    ].join(' · '),
                    online: p['online'] == true,
                    tags: [if (p['op'] == true) ('OP', C.amber), if (p['whitelisted'] == true) ('En la lista blanca', _verde), if (p['banned'] == true) ('Baneado', _rojo)],
                    actions: {
                      p['op'] == true ? 'deop' : 'op': p['op'] == true ? 'Quitar OP' : 'Dar OP',
                      p['whitelisted'] == true ? 'whitelist_remove' : 'whitelist_add': p['whitelisted'] == true ? 'Quitar de la lista blanca' : 'Añadir a la lista blanca',
                      p['banned'] == true ? 'pardon' : 'ban': p['banned'] == true ? 'Quitar el ban' : 'Banear',
                    },
                    onAction: (a) => _pedirMotivo(c, a, '${p['name']}', reload),
                  ),
              ]);
            },
          ),
          Loader<Map<String, dynamic>>(
            load: () => Api.i.get('/servers/$id/players'),
            builder: (c, d, reload) => lista([
              Box(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: d['whitelist_enabled'] == true,
                  onChanged: (v) => _accion(c, v ? 'whitelist_on' : 'whitelist_off', reload: reload),
                  title: const Text('Lista blanca', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Si está activada, solo entran los de la lista.'),
                ),
              ),
              _Lista(
                title: 'Lista blanca',
                items: ll(d['whitelist']).map((e) => '${e['name']}').toList(),
                onAdd: () async {
                  final v = await pedir(c, 'Añadir a la lista blanca', [('n', 'Nombre en Minecraft', 'Steve')], yes: 'Añadir');
                  if (v != null && v['n']!.isNotEmpty && c.mounted) await _accion(c, 'whitelist_add', target: v['n'], reload: reload);
                },
                onRemove: (n) => _accion(c, 'whitelist_remove', target: n, reload: reload),
              ),
              _Lista(
                title: 'Operadores (OP)',
                items: {for (final e in ll(d['ops'])) '${e['name']}'}.toList(),
                onAdd: () async {
                  final v = await pedir(c, 'Dar OP', [('n', 'Nombre en Minecraft', 'Steve')], yes: 'Dar OP');
                  if (v != null && v['n']!.isNotEmpty && c.mounted) await _accion(c, 'op', target: v['n'], reload: reload);
                },
                onRemove: (n) => _accion(c, 'deop', target: n, reload: reload),
              ),
              _Lista(
                title: 'Baneados',
                items: ll(d['banned']).map((e) => '${e['name']}').toList(),
                onAdd: () async {
                  final v = await pedir(c, 'Banear', [('n', 'Nombre en Minecraft', 'Steve'), ('r', 'Motivo (opcional)', 'Hacer trampas')], yes: 'Banear');
                  if (v != null && v['n']!.isNotEmpty && c.mounted) await _accion(c, 'ban', target: v['n'], reason: v['r']!.isEmpty ? null : v['r'], reload: reload);
                },
                onRemove: (n) => _accion(c, 'pardon', target: n, reload: reload),
              ),
              _Lista(
                title: 'IP baneadas',
                items: ll(d['banned_ips']).map((e) => '${e['ip'] ?? e['name']}').toList(),
                onAdd: () async {
                  final v = await pedir(c, 'Banear una IP', [('n', 'IP o nombre', '83.45.120.7')], yes: 'Banear');
                  if (v != null && v['n']!.isNotEmpty && c.mounted) await _accion(c, 'ban_ip', target: v['n'], reload: reload);
                },
                onRemove: (n) => _accion(c, 'pardon_ip', target: n, reload: reload),
              ),
            ]),
          ),
        ],
      ),
    ),
  );

  Future<void> _pedirMotivo(BuildContext c, String a, String name, Future<void> Function() reload) async {
    String? reason;
    if (a == 'ban' || a == 'kick') {
      final v = await pedir(c, a == 'ban' ? 'Banear a $name' : 'Echar a $name', [('r', 'Motivo (opcional)', 'Hacer trampas')], yes: a == 'ban' ? 'Banear' : 'Echar');
      if (v == null) return;
      reason = v['r']!.isEmpty ? null : v['r'];
    }
    if (c.mounted) await _accion(c, a, target: name, reason: reason, reload: reload);
  }
}

class _Persona extends StatelessWidget {
  const _Persona({required this.name, required this.sub, required this.online, required this.actions, required this.onAction, this.tags = const []});
  final String name, sub;
  final bool online;
  final Map<String, String> actions;
  final void Function(String) onAction;
  final List<(String, Color)> tags;
  @override
  Widget build(BuildContext context) => Box(
    padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
    child: Row(
      children: [
        Stack(
          children: [
            Avatar(name: name, size: 38),
            if (online) Positioned(right: 0, bottom: 0, child: Container(width: 11, height: 11, decoration: BoxDecoration(color: _verde, shape: BoxShape.circle, border: Border.all(color: C.card, width: 2)))),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(sub, style: const TextStyle(color: C.muted, fontSize: 12)),
              if (tags.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Wrap(spacing: 4, runSpacing: 4, children: [for (final t in tags) pill(t.$1, t.$2)])),
            ],
          ),
        ),
        PopupMenuButton<String>(onSelected: onAction, itemBuilder: (_) => [for (final e in actions.entries) PopupMenuItem(value: e.key, child: Text(e.value))]),
      ],
    ),
  );
}

class _Lista extends StatelessWidget {
  const _Lista({required this.title, required this.items, required this.onAdd, required this.onRemove});
  final String title;
  final List<String> items;
  final VoidCallback onAdd;
  final void Function(String) onRemove;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(title, trailing: TextButton.icon(onPressed: onAdd, icon: const Icon(LucideIcons.plus, size: 16), label: const Text('Añadir'))),
      if (items.isEmpty) const Padding(padding: EdgeInsets.only(left: 4, bottom: 6), child: Text('Nadie.', style: TextStyle(color: C.muted))),
      if (items.isNotEmpty)
        Box(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Column(
            children: [
              for (final n in items)
                ListTile(dense: true, title: Text(n), trailing: IconButton(onPressed: () => onRemove(n), icon: const Icon(LucideIcons.x, size: 18))),
            ],
          ),
        ),
    ],
  );
}

/* ------------------------------------------------------------------ Ajustes del juego (server.properties) */

class JuegoSeccion extends StatelessWidget {
  const JuegoSeccion({super.key, required this.server});
  final Map<String, dynamic> server;

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Ajustes del juego',
    load: (_) async {
      final r = await Future.wait([Api.i.get('/servers/${server['id']}/game/settings'), Api.i.get('/servers/${server['id']}/game/schedule')]);
      return {'s': r[0], 'h': r[1]};
    },
    builder: (c, d, reload) => _Juego(id: server['id'] as int, d: mm(d['s']), h: mm(d['h']), reload: reload),
  );
}

class _Juego extends StatefulWidget {
  const _Juego({required this.id, required this.d, required this.h, required this.reload});
  final int id;
  final Map<String, dynamic> d, h;
  final Future<void> Function() reload;
  @override
  State<_Juego> createState() => _JuegoState();
}

class _JuegoState extends State<_Juego> {
  late final fields = ll(widget.d['fields']);
  late final Map<String, dynamic> vals = {for (final f in fields) '${f['key']}': f['value']};
  late final ctrls = {for (final f in fields) if (f['type'] != 'bool' && f['type'] != 'enum') '${f['key']}': TextEditingController(text: '${f['value'] ?? ''}')};
  late bool rOn = widget.h['enabled'] == true, rWarn = widget.h['warn'] != false;
  late String rTime = '${widget.h['time'] ?? '05:00'}';
  late Set<int> rDays = {for (final x in (widget.h['days'] as List? ?? const [])) (x as num).toInt()};

  static const _grupos = {'general': 'General', 'juego': 'Juego', 'mundo': 'Mundo', 'chat': 'Chat', 'rendimiento': 'Rendimiento'};

  Future<void> _guardar() async {
    final out = <String, dynamic>{};
    for (final f in fields) {
      final k = '${f['key']}';
      final v = ctrls.containsKey(k) ? ctrls[k]!.text : vals[k];
      out[k] = f['type'] == 'int' ? (int.tryParse('$v') ?? v) : v;
    }
    await act(context, () => Api.i.put('/servers/${widget.id}/game/settings', {'values': out}), ok: 'Guardado. Reinicia el servidor para aplicarlo.');
    widget.reload();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.d['exists'] == false) return lista([vacio(LucideIcons.settings, 'Todavía no existe server.properties. Enciende el servidor una vez y vuelve.')]);
    final grupos = <String, List<Map<String, dynamic>>>{};
    for (final f in fields) {
      grupos.putIfAbsent('${f['group']}', () => []).add(f);
    }
    return lista([
      for (final g in grupos.entries) ...[
        SectionTitle(_grupos[g.key] ?? g.key),
        Box(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final f in g.value)
                switch ('${f['type']}') {
                  'bool' => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${f['label']}'),
                    subtitle: f['help'] != null ? Text('${f['help']}') : null,
                    value: vals['${f['key']}'] == true,
                    onChanged: (v) => setState(() => vals['${f['key']}'] = v),
                  ),
                  'enum' => Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: DropdownButtonFormField<String>(
                      initialValue: mm(f['options']).containsKey('${vals['${f['key']}']}') ? '${vals['${f['key']}']}' : null,
                      decoration: InputDecoration(labelText: '${f['label']}'),
                      items: [for (final o in mm(f['options']).entries) DropdownMenuItem(value: o.key, child: Text('${o.value}'))],
                      onChanged: (v) => setState(() => vals['${f['key']}'] = v),
                    ),
                  ),
                  _ => Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: TextField(
                      controller: ctrls['${f['key']}'],
                      keyboardType: f['type'] == 'int' ? TextInputType.number : TextInputType.text,
                      decoration: InputDecoration(labelText: '${f['label']}', helperText: f['help'] as String?, helperMaxLines: 3),
                    ),
                  ),
                },
            ],
          ),
        ),
      ],
      const SizedBox(height: 10),
      FilledButton.icon(onPressed: _guardar, icon: const Icon(LucideIcons.save, size: 16), label: const Text('Guardar ajustes')),
      const SectionTitle('Reinicio automático'),
      Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(contentPadding: EdgeInsets.zero, value: rOn, onChanged: (v) => setState(() => rOn = v), title: const Text('Reiniciar solo cada día', style: TextStyle(fontWeight: FontWeight.w700))),
            if (rOn) ...[
              Wrap(
                spacing: 6,
                children: [for (var i = 0; i < 7; i++) FilterChip(label: Text(const ['D', 'L', 'M', 'X', 'J', 'V', 'S'][i]), selected: rDays.contains(i), onSelected: (v) => setState(() => v ? rDays.add(i) : rDays.remove(i)))],
              ),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final p = rTime.split(':');
                      final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.tryParse(p[0]) ?? 5, minute: int.tryParse(p.last) ?? 0));
                      if (t != null) setState(() => rTime = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
                    },
                    icon: const Icon(LucideIcons.clock, size: 16),
                    label: Text(rTime),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: CheckboxListTile(contentPadding: EdgeInsets.zero, value: rWarn, onChanged: (v) => setState(() => rWarn = v ?? true), title: const Text('Avisar antes en el chat', style: TextStyle(fontSize: 13)))),
                ],
              ),
            ],
            FilledButton(
              onPressed: () async {
                await act(context, () => Api.i.put('/servers/${widget.id}/game/schedule', {'enabled': rOn, 'time': rTime, 'days': rDays.toList()..sort(), 'warn': rWarn}), ok: 'Guardado.');
                widget.reload();
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    ]);
  }
}

/* ------------------------------------------------------------------ Plugins y mods */

class AddonsSeccion extends StatelessWidget {
  const AddonsSeccion({super.key, required this.server, required this.kind});
  final Map<String, dynamic> server;
  final String kind;
  int get id => server['id'] as int;
  String get titulo => kind == 'plugins' ? 'Plugins' : (kind == 'mods' ? 'Mods' : 'Plugins y mods');

  @override
  Widget build(BuildContext context) => Seccion(
    title: titulo,
    load: (_) => Api.i.get('/servers/$id/addons/list'),
    fab: (c, reload) => FloatingActionButton.extended(
      onPressed: () async {
        final l = await Api.i.get('/servers/$id/addons/list');
        final folder = mm(l['folders']).keys.isEmpty ? (kind == 'mods' ? 'mods' : 'plugins') : mm(l['folders']).keys.first;
        if (!c.mounted) return;
        await Navigator.push(c, MaterialPageRoute(builder: (_) => _Buscar(id: id, folder: folder, titulo: titulo)));
        reload();
      },
      icon: const Icon(LucideIcons.search),
      label: const Text('Buscar e instalar'),
    ),
    builder: (c, d, reload) {
      final folders = mm(d['folders']);
      return lista([
        if (folders.values.every((v) => (v as List).isEmpty)) vacio(LucideIcons.puzzle, 'No tienes ninguno. Búscalos con «Buscar e instalar».'),
        for (final f in folders.entries) ...[
          if (folders.length > 1) SectionTitle(f.key),
          for (final a in ll(f.value))
            Box(
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: a['icon'] != null && '${a['icon']}'.startsWith('http')
                        ? Image.network('${a['icon']}', width: 36, height: 36, errorBuilder: (_, _, _) => const IconTile(LucideIcons.puzzle, size: 36))
                        : const IconTile(LucideIcons.puzzle, size: 36),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${a['name'] ?? a['file']}', style: TextStyle(fontWeight: FontWeight.w800, color: a['enabled'] == true ? null : C.muted)),
                        Text([if (a['version'] != null) 'v${a['version']}', tam(a['size'] as num?), if (a['enabled'] != true) 'desactivado'].join(' · '), style: const TextStyle(color: C.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                  Switch(
                    value: a['enabled'] == true,
                    onChanged: (_) async {
                      await act(c, () => Api.i.post('/servers/$id/addons/toggle', {'folder': f.key, 'file': a['file']}), ok: a['enabled'] == true ? 'Desactivado. Reinicia para aplicarlo.' : 'Activado. Reinicia para aplicarlo.');
                      reload();
                    },
                  ),
                  PopupMenuButton<String>(
                    onSelected: (x) async {
                      if (x == 'update') {
                        await act(c, () => Api.i.post('/servers/$id/addons/update', {'folder': f.key, 'file': a['file']}), ok: 'Actualizado.');
                      } else {
                        if (!await confirmar(c, '¿Borrar ${a['name'] ?? a['file']}?', 'Se borra el archivo del servidor.', yes: 'Borrar', danger: true)) return;
                        if (!c.mounted) return;
                        await act(c, () => Api.i.post('/servers/$id/addons/delete', {'folder': f.key, 'file': a['file']}), ok: 'Borrado.');
                      }
                      reload();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'update', child: Text('Buscar actualización')),
                      PopupMenuItem(value: 'delete', child: Text('Borrar', style: TextStyle(color: _rojo))),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ]);
    },
  );
}

class _Buscar extends StatefulWidget {
  const _Buscar({required this.id, required this.folder, required this.titulo});
  final int id;
  final String folder, titulo;
  @override
  State<_Buscar> createState() => _BuscarState();
}

class _BuscarState extends State<_Buscar> {
  final q = TextEditingController();
  List<Map<String, dynamic>>? hits;
  String? error;
  Timer? _t;
  final busy = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.i.get('/servers/${widget.id}/addons/browse?folder=${Uri.encodeQueryComponent(widget.folder)}&q=${Uri.encodeQueryComponent(q.text)}');
      if (mounted) setState(() {hits = ll(r['hits']); error = r['supported'] == false ? 'Este servidor no admite instalar desde aquí.' : null;});
    } on ApiError catch (e) {
      if (mounted) setState(() {hits = []; error = e.message;});
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: TextField(
        controller: q,
        autofocus: false,
        decoration: InputDecoration(hintText: 'Buscar ${widget.titulo.toLowerCase()}…', border: InputBorder.none),
        onChanged: (_) {
          _t?.cancel();
          _t = Timer(const Duration(milliseconds: 450), _load);
        },
      ),
    ),
    body: hits == null
        ? const Center(child: CircularProgressIndicator())
        : lista([
            if (error != null) vacio(LucideIcons.cloudOff, error!),
            for (final h in hits!)
              Box(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: h['icon'] != null ? Image.network('${h['icon']}', width: 44, height: 44, errorBuilder: (_, _, _) => const IconTile(LucideIcons.puzzle, size: 44)) : const IconTile(LucideIcons.puzzle, size: 44),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${h['title']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('de ${h['author']} · ${_n(h['downloads'])} descargas', style: const TextStyle(color: C.muted, fontSize: 12)),
                          const SizedBox(height: 3),
                          Text('${h['description'] ?? ''}', maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                          Align(
                            alignment: Alignment.centerRight,
                            child: busy.contains('${h['id']}')
                                ? const Padding(padding: EdgeInsets.all(10), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))
                                : TextButton.icon(
                                    onPressed: () async {
                                      setState(() => busy.add('${h['id']}'));
                                      await act(context, () => Api.i.post('/servers/${widget.id}/addons/install', {'project': h['id'], 'folder': widget.folder}), ok: '${h['title']} instalado. Reinicia para usarlo.');
                                      if (mounted) setState(() => busy.remove('${h['id']}'));
                                    },
                                    icon: const Icon(LucideIcons.download, size: 16),
                                    label: const Text('Instalar'),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ]),
  );

  static String _n(dynamic v) {
    final n = (v as num? ?? 0).toDouble();
    if (n >= 1e6) return '${(n / 1e6).toStringAsFixed(1)} M';
    if (n >= 1e3) return '${(n / 1e3).toStringAsFixed(0)} mil';
    return n.toStringAsFixed(0);
  }
}

/* ------------------------------------------------------------------ Aplicaciones (WordPress y demás) */

class AppsSeccion extends StatelessWidget {
  const AppsSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Aplicaciones',
    load: (_) async {
      final r = await Future.wait([Api.i.get('/servers/$id/apps'), Api.i.get('/servers/$id/apps/status')]);
      return {'p': props(r[0]), 's': r[1]};
    },
    builder: (c, d, reload) {
      final p = mm(d['p']);
      final s = mm(d['s']);
      final installed = s['state'] == 'installed' || s['app'] != null && s['state'] != 'empty';
      final web = 'https://panel.cinammon.net/servers/$id/apps';
      return lista([
        if (installed)
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [const IconTile(LucideIcons.appWindow, color: _verde), const SizedBox(width: 12), Expanded(child: Text('${s['name'] ?? s['app'] ?? 'Aplicación'} instalada', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)))]),
                const SizedBox(height: 10),
                if (s['url'] != null || p['site'] != null) Dato('Tu web', '${s['url'] ?? p['site']}'),
                if (s['admin_url'] != null) Dato('Panel de administración', '${s['admin_url']}'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    if (s['url'] != null || p['site'] != null) FilledButton.icon(onPressed: () => openUrl(c, '${s['url'] ?? p['site']}', external: true), icon: const Icon(LucideIcons.externalLink, size: 16), label: const Text('Abrir la web')),
                    if (s['admin_url'] != null) OutlinedButton(onPressed: () => openUrl(c, '${s['admin_url']}', external: true), child: const Text('Administrar')),
                  ],
                ),
              ],
            ),
          )
        else ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 4, 4, 10),
            child: Text('Instala una web lista para usar en tu servidor, sin tocar archivos.', style: TextStyle(color: C.muted)),
          ),
          if (p['available'] == false) Box(child: const Text('Para instalar aplicaciones, el servidor necesita su dirección web. Escríbenos por un ticket.', style: TextStyle(color: C.muted))),
          for (final a in ll(p['apps']))
            Box(
              onTap: p['available'] == false ? null : () => openUrl(c, web),
              child: Row(
                children: [
                  const IconTile(LucideIcons.appWindow, size: 38),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${a['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text(a['db'] == true ? 'Con base de datos incluida' : 'Sin base de datos', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  if (p['available'] != false) const Text('Instalar', style: TextStyle(fontWeight: FontWeight.w700)),
                  const Icon(LucideIcons.chevronRight, size: 18, color: C.muted),
                ],
              ),
            ),
        ],
      ]);
    },
  );
}

/* ------------------------------------------------------------------ GTA (MTA, SA-MP, FiveM, RageMP) */

class GtaJugadoresSeccion extends StatelessWidget {
  const GtaJugadoresSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Jugadores',
    load: (_) => Api.i.get('/servers/$id/gta/online'),
    builder: (c, d, reload) {
      final pl = ll(d['players']);
      final actions = {for (final a in (d['actions'] as List? ?? const [])) '$a': a == 'kick' ? 'Echar' : 'Banear'};
      return lista([
        Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${d['hostname'] ?? 'Servidor'}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              Text(d['reachable'] == true ? '${d['online']} de ${d['max']} conectados' : 'El servidor no contesta', style: TextStyle(color: d['reachable'] == true ? _verde : _rojo, fontWeight: FontWeight.w700)),
              Text([d['gamemode'], d['map'], d['version']].where((x) => x != null && '$x'.isNotEmpty).join(' · '), style: const TextStyle(color: C.muted, fontSize: 12.5)),
            ],
          ),
        ),
        if (pl.isEmpty) vacio(LucideIcons.users, 'No hay nadie jugando ahora.'),
        for (final p in pl)
          _Persona(
            name: '${p['name']}',
            sub: [if (p['id'] != null) 'ID ${p['id']}', if (p['ping'] != null) '${p['ping']} ms', if (p['score'] != null) '${p['score']} puntos'].join(' · '),
            online: true,
            actions: actions,
            onAction: (a) async {
              final v = await pedir(c, a == 'ban' ? 'Banear a ${p['name']}' : 'Echar a ${p['name']}', [('r', 'Motivo (opcional)', '')], yes: a == 'ban' ? 'Banear' : 'Echar');
              if (v == null || !c.mounted) return;
              await act(c, () => Api.i.post('/servers/$id/gta/players', {'action': a, 'name': p['name'], 'id': ?p['id'], if (v['r']!.isNotEmpty) 'reason': v['r']}));
              reload();
            },
          ),
      ]);
    },
  );
}

class GtaModsSeccion extends StatelessWidget {
  const GtaModsSeccion({super.key, required this.server, required this.title});
  final Map<String, dynamic> server;
  final String title;
  int get id => server['id'] as int;

  @override
  Widget build(BuildContext context) => Seccion(
    title: title,
    load: (_) => Api.i.get('/servers/$id/gta/mods'),
    builder: (c, d, reload) {
      final items = ll(d['items']);
      final on = items.where((i) => i['enabled'] == true).length;
      return ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 30),
        itemCount: items.length + 1,
        itemBuilder: (_, i) {
          if (i == 0) {
            return Padding(padding: const EdgeInsets.fromLTRB(4, 4, 4, 8), child: Text('${items.length} en total · $on activados', style: const TextStyle(color: C.muted)));
          }
          final m = items[i - 1];
          return Box(
            padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
            child: Row(
              children: [
                Icon(m['type'] == 'folder' ? LucideIcons.folder : LucideIcons.fileCode, size: 18, color: m['enabled'] == true ? C.pink : C.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${m['title'] ?? m['name']}', style: TextStyle(fontWeight: FontWeight.w700, color: m['enabled'] == true ? null : C.muted)),
                      if (m['description'] != null || m['author'] != null) Text('${m['description'] ?? 'de ${m['author']}'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 12)),
                    ],
                  ),
                ),
                if (m['toggleable'] == true)
                  Switch(
                    value: m['enabled'] == true,
                    onChanged: (v) async {
                      await act(c, () => Api.i.post('/servers/$id/gta/mods/toggle', {'path': m['path'], 'section': m['section'], 'enabled': v}), ok: v ? 'Activado. Reinicia para aplicarlo.' : 'Desactivado. Reinicia para aplicarlo.');
                      reload();
                    },
                  ),
                IconButton(
                  onPressed: () async {
                    if (!await confirmar(c, '¿Borrar ${m['name']}?', 'Se borra del servidor. No se puede deshacer.', yes: 'Borrar', danger: true)) return;
                    if (!c.mounted) return;
                    await act(c, () => Api.i.post('/servers/$id/gta/mods/delete', {'path': m['path']}), ok: 'Borrado.');
                    reload();
                  },
                  icon: const Icon(LucideIcons.trash2, size: 17, color: _rojo),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

class GtaModosSeccion extends StatelessWidget {
  const GtaModosSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Modalidades y ajustes',
    load: (_) async {
      final r = await Future.wait([Api.i.get('/servers/$id/gta/gamemodes'), Api.i.get('/servers/$id/gta/settings'), Api.i.get('/servers/$id/gta-gamemodes')]);
      return {'g': r[0], 's': r[1], 'p': props(r[2])};
    },
    builder: (c, d, reload) {
      final modes = ll(mm(d['g'])['gamemodes']);
      final dbs = ll(mm(d['p'])['databases']);
      return lista([
        const SectionTitle('Ajustes'),
        _GtaAjustes(id: id, s: mm(mm(d['s'])['settings']), reload: reload),
        const SectionTitle('Modalidades'),
        for (final g in modes)
          Box(
            color: g['active'] == true ? C.pink.withValues(alpha: .06) : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('${g['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                    if (g['active'] == true) pill('Puesta', _verde) else if (g['badge'] != null) pill('${g['badge']}', C.amber),
                  ],
                ),
                Text('${g['category'] ?? ''}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                const SizedBox(height: 4),
                Text('${g['description'] ?? ''}', style: const TextStyle(fontSize: 13)),
                for (final f in (g['features'] as List? ?? const []).take(4)) Text('· $f', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                if (g['active'] != true)
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonal(
                      onPressed: () async {
                        int? db;
                        if (g['requiresDatabase'] == true) {
                          if (dbs.isEmpty) return toast(c, 'Esta modalidad necesita una base de datos: créala en «Bases de datos».');
                          db = dbs.first['id'] as int;
                        }
                        if (!await confirmar(c, '¿Poner ${g['name']}?', 'Se cambia la modalidad del servidor${db != null ? ' y se conecta a la base de datos ${dbs.first['name']}' : ''}. Reinícialo después.', yes: 'Poner')) return;
                        if (!c.mounted) return;
                        await act(c, () => Api.i.post('/servers/$id/gta/gamemodes/install', {'gamemode': g['id'], 'database_id': ?db, 'import_schema': db != null}));
                        reload();
                      },
                      child: const Text('Poner esta'),
                    ),
                  ),
              ],
            ),
          ),
      ]);
    },
  );
}

class _GtaAjustes extends StatefulWidget {
  const _GtaAjustes({required this.id, required this.s, required this.reload});
  final int id;
  final Map<String, dynamic> s;
  final Future<void> Function() reload;
  @override
  State<_GtaAjustes> createState() => _GtaAjustesState();
}

class _GtaAjustesState extends State<_GtaAjustes> {
  late final name = TextEditingController(text: '${widget.s['servername'] ?? ''}');
  late final max = TextEditingController(text: '${widget.s['maxplayers'] ?? 32}');
  late final pass = TextEditingController(text: '${widget.s['password'] ?? ''}');
  late final fps = TextEditingController(text: '${widget.s['fpslimit'] ?? 36}');
  late bool voice = widget.s['voice'] == true, hidden = widget.s['donotbroadcastserver'] == true;

  @override
  Widget build(BuildContext context) {
    if (widget.s.isEmpty) return Box(child: const Text('Este servidor no tiene ajustes que cambiar desde aquí.', style: TextStyle(color: C.muted)));
    return Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: name, decoration: InputDecoration(labelText: tr('Nombre del servidor'))),
          Row(
            children: [
              Expanded(child: TextField(controller: max, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr('Máx. jugadores')))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: fps, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr('Límite de FPS')))),
            ],
          ),
          TextField(controller: pass, decoration: InputDecoration(labelText: tr('Contraseña para entrar (vacía = sin contraseña)'))),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: voice, onChanged: (v) => setState(() => voice = v), title: const Text('Chat de voz')),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: hidden, onChanged: (v) => setState(() => hidden = v), title: const Text('Ocultar de la lista pública')),
          FilledButton(
            onPressed: () async {
              await act(context, () => Api.i.put('/servers/${widget.id}/gta/settings', {
                ...widget.s,
                'servername': name.text.trim(),
                'maxplayers': int.tryParse(max.text) ?? widget.s['maxplayers'],
                'fpslimit': int.tryParse(fps.text) ?? widget.s['fpslimit'],
                'password': pass.text,
                'voice': voice,
                'donotbroadcastserver': hidden,
              }), ok: 'Guardado. Reinicia el servidor para aplicarlo.');
              widget.reload();
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}

/* ------------------------------------------------------------------ WhatsApp */

class WhatsappSeccion extends StatefulWidget {
  const WhatsappSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  @override
  State<WhatsappSeccion> createState() => _WhatsappSeccionState();
}

class _WhatsappSeccionState extends State<WhatsappSeccion> {
  Map<String, dynamic>? d;
  Timer? _t;
  int get id => widget.server['id'] as int;

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 4), (_) => _load()); // el código y el QR cambian solos
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await Api.i.get('/servers/$id/whatsapp/status');
      if (mounted) setState(() => d = r);
    } catch (_) {}
  }

  static const _estados = {
    'conectado': ('Conectado', _verde),
    'codigo': ('Esperando el código', C.amber),
    'qr': ('Esperando el QR', C.amber),
    'iniciando': ('Arrancando…', C.amber),
    'reconectando': ('Reconectando…', C.amber),
    'cerrado': ('Sesión cerrada', _rojo),
    'error': ('Con error', _rojo),
  };

  @override
  Widget build(BuildContext context) {
    final x = d;
    return Scaffold(
      appBar: AppBar(title: const Text('WhatsApp', style: TextStyle(fontWeight: FontWeight.w800))),
      body: x == null
          ? const Center(child: CircularProgressIndicator())
          : lista([
              Box(
                child: Row(
                  children: [
                    IconTile(LucideIcons.messageCircle, color: (_estados[x['estado']]?.$2) ?? C.muted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_estados[x['estado']]?.$1 ?? (x['running'] == true ? 'Encendido' : 'Apagado'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          if (x['nombre'] != null || x['usuario'] != null) Text('${x['nombre'] ?? ''} ${x['usuario'] ?? ''}'.trim(), style: const TextStyle(color: C.muted)),
                          if (x['numero'] != null) Text('Número: +${x['numero']}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (x['codigo'] != null)
                Box(
                  child: Column(
                    children: [
                      const Text('En WhatsApp: Dispositivos vinculados → Vincular con número de teléfono, y escribe:', textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
                      const SizedBox(height: 10),
                      SelectableText('${x['codigo']}', style: orbitron(size: 28, weight: 800, spacing: 3)),
                      TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: '${x['codigo']}'.replaceAll('-', '')));
                          toast(context, 'Código copiado');
                        },
                        icon: const Icon(LucideIcons.copy, size: 16),
                        label: const Text('Copiar'),
                      ),
                    ],
                  ),
                ),
              if (x['qr'] != null)
                Box(
                  child: Column(
                    children: [
                      const Text('Escanéalo con WhatsApp: Dispositivos vinculados → Vincular un dispositivo.', textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
                      const SizedBox(height: 10),
                      Container(color: Colors.white, padding: const EdgeInsets.all(10), child: QrImageView(data: '${x['qr']}', size: 220)),
                    ],
                  ),
                ),
              if (x['error'] != null) Box(child: Text('${x['error']}', style: const TextStyle(color: _rojo))),
              const SectionTitle('Número del bot'),
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('El número de WhatsApp que usará el bot, con el prefijo del país y sin el +. Ejemplo: 34600111222.', style: TextStyle(color: C.muted, fontSize: 13)),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () async {
                        final v = await pedir(context, 'Número del bot', [('n', 'Número', '34600111222')], yes: 'Guardar');
                        if (v == null || !mounted) return;
                        await act(context, () => Api.i.post('/servers/$id/whatsapp/number', {'number': v['n']}));
                        _load();
                      },
                      icon: const Icon(LucideIcons.phone, size: 16),
                      label: Text(x['numero'] == null ? 'Poner el número' : 'Cambiar el número'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (x['running'] != true) OutlinedButton.icon(onPressed: () => _accion('start'), icon: const Icon(LucideIcons.play, size: 16), label: const Text('Encender')),
                  OutlinedButton.icon(onPressed: () => _accion('restart'), icon: const Icon(LucideIcons.rotateCw, size: 16), label: const Text('Reiniciar')),
                  OutlinedButton.icon(
                    onPressed: () async {
                      if (!await confirmar(context, '¿Vincular de nuevo?', 'Se cierra la sesión de WhatsApp del bot y tendrás que vincularlo otra vez.', yes: 'Vincular de nuevo', danger: true)) return;
                      _accion('relink');
                    },
                    icon: const Icon(LucideIcons.link, size: 16),
                    label: const Text('Vincular de nuevo'),
                  ),
                ],
              ),
              if ((x['consola'] as List? ?? const []).isNotEmpty) ...[
                const SectionTitle('Lo último de la consola'),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: .35), borderRadius: BorderRadius.circular(10)),
                  child: Text((x['consola'] as List).join('\n'), style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5)),
                ),
              ],
            ]),
    );
  }

  Future<void> _accion(String a) async {
    await act(context, () => Api.i.post('/servers/$id/whatsapp/action', {'action': a}));
    _load();
  }
}

/* ------------------------------------------------------------------ Publicidad / Partner */

class PublicidadSeccion extends StatelessWidget {
  const PublicidadSeccion({super.key, required this.server});
  final Map<String, dynamic> server;

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Publicidad',
    load: (_) => Api.i.get('/servers/${server['id']}/publicidad'),
    builder: (c, d, r) {
      final ads = mm(d['ads']);
      final p = mm(d['partner']);
      return lista([
        if (ads.isNotEmpty) ...[
          const SectionTitle('Servidor gratis por anunciar'),
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('${ads['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                    pill('${ads['label'] ?? ads['status']}', ads['state'] == 'ok' ? _verde : (ads['state'] == 'late' ? _rojo : C.amber)),
                  ],
                ),
                Text('En ${ads['network']}${ads['tier'] != null ? ' · plan ${ads['tier']}' : ''}', style: const TextStyle(color: C.muted)),
                const SizedBox(height: 8),
                if (ads['due'] != null) Dato('Próximo anuncio', '${fecha(ads['due'])}${ads['days_left'] != null ? ' (${ads['days_left']} días)' : ''}', mono: false),
                if (ads['link'] != null) Dato('Tu enlace', '${ads['link']}'),
                Text('${ads['clicks'] ?? 0} visitas · ${ads['signups'] ?? 0} registros', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                if (ads['manage'] != null)
                  Padding(padding: const EdgeInsets.only(top: 8), child: FilledButton(onPressed: () => openUrl(c, '${ads['manage']}'), child: const Text('Subir la captura'))),
              ],
            ),
          ),
        ],
        if (p.isNotEmpty) ...[
          const SectionTitle('Partner'),
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('${p['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                    pill('${p['level']}', DiscordColor.hex('${p['color']}') ?? C.pink),
                  ],
                ),
                const SizedBox(height: 8),
                Text('${p['points']} puntos${mm(p['next']).isNotEmpty ? ' · faltan ${mm(p['next'])['missing']} para ${mm(p['next'])['name']}' : ''}', style: const TextStyle(color: C.muted)),
                const SizedBox(height: 6),
                ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: ((p['progress'] as num? ?? 0) / 100).toDouble(), minHeight: 6, color: C.pink, backgroundColor: C.line)),
                const SizedBox(height: 10),
                if (p['link'] != null) Dato('Tu enlace', '${p['link']}'),
                Text('${p['clicks'] ?? 0} visitas · ${p['signups'] ?? 0} registros', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                if (p['manage'] != null) Padding(padding: const EdgeInsets.only(top: 8), child: FilledButton(onPressed: () => openUrl(c, '${p['manage']}'), child: const Text('Mi comunidad'))),
              ],
            ),
          ),
        ],
        if (ads.isEmpty && p.isEmpty) vacio(LucideIcons.megaphone, 'Este servidor no tiene publicidad ni es de un partner.'),
      ]);
    },
  );
}

/// Color #rrggbb → Color.
class DiscordColor {
  static Color? hex(String s) {
    final m = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(s.trim());
    return m == null ? null : Color(int.parse('FF${m.group(1)}', radix: 16));
  }
}
