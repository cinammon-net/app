import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../nombres.dart';
import '../ui.dart';
import 'secciones.dart';
import '../i18n.dart';

/// Segunda parte de las secciones del servidor (ver secciones.dart).

const _rojo = Color(0xFFEF4444);
const _verde = Color(0xFF22C55E);

/* ------------------------------------------------------------------ Bot */

class BotSeccion extends StatelessWidget {
  const BotSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Bot', style: TextStyle(fontWeight: FontWeight.w800)),
        bottom: TabBar(
          indicatorColor: C.pink,
          labelColor: C.pink,
          unselectedLabelColor: C.muted,
          tabs: const [Tab(text: 'Uso'), Tab(text: 'Comandos'), Tab(text: 'Registro')],
        ),
      ),
      body: TabBarView(children: [_BotUso(id: id), _BotComandos(id: id), _BotRegistro(id: id)]),
    ),
  );
}

class _BotUso extends StatelessWidget {
  const _BotUso({required this.id});
  final int id;
  @override
  Widget build(BuildContext context) => Loader<Map<String, dynamic>>(
    load: () => Api.i.get('/servers/$id/bot/usage'),
    builder: (c, d, r) {
      final cmds = ll(d['commands']);
      final top = cmds.isEmpty ? 1 : cmds.map((e) => (e['count'] as num?) ?? 0).reduce((a, b) => a > b ? a : b);
      return lista([
        Row(
          children: [
            _num('${d['total'] ?? 0}', 'comandos'),
            _num('${d['people'] ?? d['users'] ?? 0}', 'personas'),
            _num('${d['clicks'] ?? 0}', 'botones'),
          ],
        ),
        Padding(padding: const EdgeInsets.only(top: 6, left: 4), child: Text('Últimos ${d['days'] ?? 7} días', style: const TextStyle(color: C.muted, fontSize: 12))),
        const SectionTitle('Lo más usado'),
        if (cmds.isEmpty) vacio(LucideIcons.terminal, 'Todavía nadie ha usado el bot.'),
        for (final cm in cmds.take(12))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [Text('/${cm['cmd']}', style: const TextStyle(fontWeight: FontWeight.w700)), const Spacer(), Text('${cm['count']}', style: const TextStyle(color: C.muted))]),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: ((cm['count'] as num? ?? 0) / top).toDouble(), minHeight: 6, color: C.pink, backgroundColor: C.line),
                ),
              ],
            ),
          ),
        const SectionTitle('Lo último'),
        for (final e in ll(d['recent']).take(15))
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(e['type'] == 'boton' ? LucideIcons.mousePointerClick : LucideIcons.terminal, size: 18, color: C.pink),
            title: Text('/${e['cmd']} · ${e['user']}'),
            subtitle: Text('${e['guild'] ?? ''} · ${fecha(e['t'])}'),
          ),
      ]);
    },
  );

  Widget _num(String n, String l) => Expanded(
    child: Box(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(children: [Text(n, style: orbitron(size: 20, weight: 800)), Text(l, style: const TextStyle(color: C.muted, fontSize: 12))]),
    ),
  );
}

class _BotComandos extends StatelessWidget {
  const _BotComandos({required this.id});
  final int id;
  @override
  Widget build(BuildContext context) => Loader<Map<String, dynamic>>(
    load: () => Api.i.get('/servers/$id/bot/commands'),
    builder: (c, d, r) {
      final bot = mm(d['bot']);
      final cmds = ll(d['commands']);
      return lista([
        if (bot.isNotEmpty)
          Box(
            child: Row(
              children: [
                Avatar(url: bot['avatar'] as String?, name: '${bot['name']}', size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${bot['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      Text('${cmds.length} comandos · en ${d['guilds'] ?? 0} servidores', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                    ],
                  ),
                ),
                if (bot['invite'] != null) IconButton(tooltip: tr('Invitar'), onPressed: () => openUrl(c, '${bot['invite']}', external: true), icon: const Icon(LucideIcons.userPlus, size: 20)),
              ],
            ),
          ),
        if (d['error'] != null) Box(child: Text('${d['error']}', style: const TextStyle(color: C.muted))),
        for (final cm in cmds)
          Box(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(cm['kind'] == 'barra' ? '/${cm['name']}' : '${cm['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontFamily: 'monospace')),
                    const SizedBox(width: 8),
                    if (cm['admin_only'] == true) pill('Admin', C.amber),
                    if (cm['scope'] == 'guild') ...[const SizedBox(width: 4), pill('Solo un servidor', C.purple)],
                  ],
                ),
                if ('${cm['description'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text('${cm['description']}', style: const TextStyle(color: C.muted, fontSize: 13))),
                if (ll(cm['options']).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [for (final o in ll(cm['options'])) pill(o['sub'] == true ? '${o['name']}' : '${o['name']}${o['required'] == true ? '*' : ''}', o['sub'] == true ? C.pink : C.muted)],
                    ),
                  ),
              ],
            ),
          ),
      ]);
    },
  );
}

class _BotRegistro extends StatelessWidget {
  const _BotRegistro({required this.id});
  final int id;
  static final _col = {'error': _rojo, 'limite': C.amber, 'aviso': C.amber, 'comando': C.pink, 'conexion': _verde, 'sistema': C.purple};
  @override
  Widget build(BuildContext context) => Loader<Map<String, dynamic>>(
    load: () => Api.i.get('/servers/$id/bot/logs'),
    builder: (c, d, r) {
      final counts = mm(d['counts']);
      final labels = mm(d['labels']);
      final lines = ll(d['lines']).reversed.toList();
      return lista([
        Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(d['running'] == true ? LucideIcons.circleCheck : LucideIcons.circleStop, size: 18, color: d['running'] == true ? _verde : _rojo),
                  const SizedBox(width: 8),
                  Text(d['running'] == true ? 'Encendido desde ${fecha(d['started_at'])}' : 'Apagado', style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
              if (mm(d['previous'])['reason'] != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Último apagado: ${mm(d['previous'])['reason']}', style: const TextStyle(color: C.muted, fontSize: 12.5))),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final e in counts.entries) if ((e.value as num) > 0) pill('${labels[e.key] ?? e.key} ${e.value}', _col[e.key] ?? C.muted)]),
            ],
          ),
        ),
        for (final g in ll(d['groups']))
          Box(
            color: _rojo.withValues(alpha: .08),
            padding: const EdgeInsets.all(12),
            child: Text('${g['text']}${(g['count'] as num? ?? 1) > 1 ? '  ×${g['count']}' : ''}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: .35), borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final l in lines.take(200))
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text('${l['text']}', style: TextStyle(fontFamily: 'monospace', fontSize: 11.5, color: _col[l['kind']] == null || l['kind'] == 'comando' ? C.text : _col[l['kind']])),
                ),
            ],
          ),
        ),
      ]);
    },
  );
}

/* ------------------------------------------------------------------ Tareas */

class TareasSeccion extends StatelessWidget {
  const TareasSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  static const _acc = {'power': 'Encendido', 'command': 'Comando', 'backup': 'Copia'};
  static const _pow = {'start': 'Encender', 'stop': 'Apagar', 'restart': 'Reiniciar', 'kill': 'Forzar apagado'};

  static const _modelos = [
    ('Reiniciar cada día a las 5:00', '0', '5', '*', '*', '*', 'power', 'restart'),
    ('Reiniciar cada 6 horas', '0', '*/6', '*', '*', '*', 'power', 'restart'),
    ('Copia cada noche a las 4:00', '0', '4', '*', '*', '*', 'backup', ''),
    ('Copia los domingos a las 3:00', '0', '3', '*', '*', '0', 'backup', ''),
    ('Encender cada día a las 8:00', '0', '8', '*', '*', '*', 'power', 'start'),
  ];

  Future<void> _nueva(BuildContext c, Future<void> Function() reload) async {
    final m = await showModalBottomSheet<int>(
      context: c,
      backgroundColor: C.card,
      builder: (x) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(12),
        children: [
          const Padding(padding: EdgeInsets.all(8), child: Text('Nueva tarea', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
          for (var i = 0; i < _modelos.length; i++) ListTile(leading: Icon(LucideIcons.clock, color: C.pink), title: Text(_modelos[i].$1), onTap: () => Navigator.pop(x, i)),
          ListTile(leading: Icon(LucideIcons.terminal, color: C.pink), title: const Text('Comando a una hora (personalizada)'), onTap: () => Navigator.pop(x, -1)),
        ],
      ),
    );
    if (m == null || !c.mounted) return;
    Map<String, dynamic> body;
    if (m >= 0) {
      final t = _modelos[m];
      body = {
        'name': t.$1,
        'cron_minute': t.$2,
        'cron_hour': t.$3,
        'cron_day_of_month': t.$4,
        'cron_month': t.$5,
        'cron_day_of_week': t.$6,
        'is_active': true,
        'only_when_online': false,
        'tasks': [
          {'action': t.$7, 'payload': t.$8, 'time_offset': 0, 'continue_on_failure': false},
        ],
      };
    } else {
      final v = await pedir(c, 'Comando programado', [('name', 'Nombre', 'Aviso de reinicio'), ('hora', 'Hora (HH:MM)', '05:00'), ('cmd', 'Comando', 'say Reinicio en 5 minutos')], yes: 'Crear');
      if (v == null || !c.mounted) return;
      final h = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(v['hora']!);
      if (h == null) return toast(c, 'Escribe la hora así: 05:00');
      body = {
        'name': v['name']!.isEmpty ? 'Comando' : v['name'],
        'cron_minute': '${int.parse(h.group(2)!)}',
        'cron_hour': '${int.parse(h.group(1)!)}',
        'cron_day_of_month': '*',
        'cron_month': '*',
        'cron_day_of_week': '*',
        'is_active': true,
        'only_when_online': true,
        'tasks': [
          {'action': 'command', 'payload': v['cmd'], 'time_offset': 0, 'continue_on_failure': false},
        ],
      };
    }
    await act(c, () => Api.i.post('/servers/$id/tareas/lista', body), ok: 'Tarea creada.');
    reload();
  }

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Tareas',
    load: (_) => Api.i.get('/servers/$id/tareas/lista'),
    fab: (c, reload) => FloatingActionButton.extended(onPressed: () => _nueva(c, reload), icon: const Icon(LucideIcons.plus), label: const Text('Nueva')),
    builder: (c, d, reload) {
      final list = ll(d['schedules']);
      return lista([
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
          child: Text('Reinicios, comandos y copias que se hacen solos a la hora que elijas.', style: TextStyle(color: C.muted)),
        ),
        if (list.isEmpty) vacio(LucideIcons.clock, 'No tienes tareas. Crea una con «Nueva».'),
        for (final s in list)
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('${s['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                    Switch(
                      value: s['is_active'] == true,
                      onChanged: (v) async {
                        final cr = mm(s['cron']);
                        await act(
                          c,
                          () => Api.i.put('/servers/$id/tareas/lista/${s['id']}', {
                            'name': s['name'],
                            'cron_minute': cr['minute'],
                            'cron_hour': cr['hour'],
                            'cron_day_of_month': cr['day_of_month'],
                            'cron_month': cr['month'],
                            'cron_day_of_week': cr['day_of_week'],
                            'timezone': s['timezone'],
                            'is_active': v,
                            'only_when_online': s['only_when_online'] == true,
                          }),
                          ok: v ? 'Tarea activada.' : 'Tarea en pausa.',
                        );
                        reload();
                      },
                    ),
                  ],
                ),
                Text('${s['expression']}', style: const TextStyle(fontFamily: 'monospace', color: C.muted, fontSize: 12.5)),
                const SizedBox(height: 6),
                for (final t in ll(s['tasks']))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      children: [
                        Icon(t['action'] == 'power' ? LucideIcons.power : (t['action'] == 'backup' ? LucideIcons.archive : LucideIcons.terminal), size: 15, color: C.pink),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${_acc[t['action']] ?? t['action']}${t['action'] == 'power' ? ': ${_pow[t['payload']] ?? t['payload']}' : (t['action'] == 'command' ? ': ${t['payload']}' : '')}${(t['time_offset'] as num? ?? 0) > 0 ? ' (a los ${t['time_offset']} s)' : ''}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  [if (s['next_run_at'] != null) 'Próxima: ${fecha(s['next_run_at'])}', if (s['last_run_at'] != null) 'Última: ${fecha(s['last_run_at'])}${s['last_result'] == 'error' ? ' (falló)' : ''}'].join(' · '),
                  style: const TextStyle(color: C.muted, fontSize: 12),
                ),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () async {
                        await act(c, () => Api.i.post('/servers/$id/tareas/lista/${s['id']}/ejecutar', {}), ok: 'Ejecutando la tarea ahora.');
                        reload();
                      },
                      icon: const Icon(LucideIcons.play, size: 16),
                      label: const Text('Ejecutar ahora'),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () async {
                        if (!await confirmar(c, '¿Borrar la tarea?', '«${s['name']}» dejará de hacerse.', yes: 'Borrar', danger: true)) return;
                        if (!c.mounted) return;
                        await act(c, () => Api.i.delete('/servers/$id/tareas/lista/${s['id']}'), ok: 'Tarea borrada.');
                        reload();
                      },
                      icon: const Icon(LucideIcons.trash2, size: 18, color: _rojo),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ]);
    },
  );
}

/* ------------------------------------------------------------------ Errores */

class ErroresSeccion extends StatelessWidget {
  const ErroresSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Errores',
    load: (_) => Api.i.get('/servers/$id/errores'),
    builder: (c, d, reload) {
      final list = ll(d['errores']);
      return lista([
        if (list.isEmpty) vacio(LucideIcons.circleCheck, 'No hay errores en la consola. Todo en orden.'),
        for (final e in list)
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const IconTile(LucideIcons.triangleAlert, size: 34, color: _rojo),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${e['titulo']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                    pill('${e['veces']} veces', _rojo),
                  ],
                ),
                const SizedBox(height: 10),
                const Text('Qué pasa', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                Text('${e['que']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                const SizedBox(height: 8),
                const Text('Cómo arreglarlo', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                Text('${e['como']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                if (e['ejemplo'] != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .35), borderRadius: BorderRadius.circular(8)),
                    child: Text('${e['ejemplo']}', style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5)),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (e['ultima'] != null) Text('Última vez: ${fecha(DateTime.fromMillisecondsSinceEpoch(((e['ultima'] as num) * 1000).toInt()).toIso8601String())}', style: const TextStyle(color: C.muted, fontSize: 12)),
                    FilledButton.tonal(
                      onPressed: () async {
                        await act(c, () => Api.i.post('/servers/$id/errores/${e['id']}/arreglado', {}), ok: 'Marcado como arreglado. Si vuelve a salir, aparecerá otra vez.');
                        reload();
                      },
                      child: const Text('Ya está arreglado'),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ]);
    },
  );
}

/* ------------------------------------------------------------------ Lavalink */

class LavalinkSeccion extends StatelessWidget {
  const LavalinkSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Datos de conexión',
    load: (_) => Api.i.get('/servers/$id/lavalink'),
    builder: (c, d, reload) {
      final x = mm(d['datos']);
      final bots = ll(d['bots']);
      final env = 'LAVALINK_HOST=${x['host']}\nLAVALINK_PORT=${x['port']}\nLAVALINK_PASSWORD=${x['password']}\nLAVALINK_SECURE=${x['secure'] == true}';
      int? bot = bots.isEmpty ? null : bots.first['id'] as int?;
      return lista([
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 4, 4, 10),
          child: Text('Pon estos datos en tu bot de música para que use este Lavalink.', style: TextStyle(color: C.muted)),
        ),
        Dato('Servidor (host)', '${x['host'] ?? ''}'),
        Dato('Puerto', '${x['port'] ?? ''}'),
        Dato('Contraseña', '${x['password'] ?? ''}', secret: true),
        Dato('Seguro (SSL)', x['secure'] == true ? 'true' : 'false'),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: env));
            toast(c, 'Copiado para el .env');
          },
          icon: const Icon(LucideIcons.copy, size: 16),
          label: const Text('Copiar todo para el .env'),
        ),
        if (bots.isNotEmpty) ...[
          const SectionTitle('Conectar a mi bot'),
          StatefulBuilder(
            builder: (c2, set) => Box(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Escribimos estos datos en el .env de tu bot (guardamos una copia del anterior) y lo reiniciamos si estaba encendido.', style: TextStyle(color: C.muted, fontSize: 13)),
                  const SizedBox(height: 8),
                  DropdownButton<int>(
                    isExpanded: true,
                    value: bot,
                    items: [for (final b in bots) DropdownMenuItem(value: b['id'] as int, child: Text('${b['name']}'))],
                    onChanged: (v) => set(() => bot = v),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: bot == null
                        ? null
                        : () async {
                            final name = bots.firstWhere((b) => b['id'] == bot)['name'];
                            if (!await confirmar(c2, '¿Conectar a «$name»?', 'Se cambian las 4 líneas de Lavalink de su .env.', yes: 'Conectar')) return;
                            if (!c2.mounted) return;
                            await act(c2, () => Api.i.post('/servers/$id/lavalink/conectar', {'bot': bot}));
                          },
                    icon: const Icon(LucideIcons.plug, size: 16),
                    label: const Text('Conectar a mi bot'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ]);
    },
  );
}

/* ------------------------------------------------------------------ Dominios */

class DominiosSeccion extends StatelessWidget {
  const DominiosSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  static final _estado = {'active': ('Funcionando', _verde), 'pending': ('Esperando el DNS', C.amber), 'error': ('Con error', _rojo)};

  Future<void> _nuevo(BuildContext c, Map<String, dynamic> p, Future<void> Function() reload) async {
    final zones = ll(p['zones']);
    if (p['cloudflare'] != null && zones.isNotEmpty) {
      String zone = '${zones.first['id']}';
      final name = TextEditingController();
      final ok = await showDialog<bool>(
        context: c,
        builder: (x) => StatefulBuilder(
          builder: (x, set) => AlertDialog(
            backgroundColor: C.card,
            title: const Text('Añadir dominio'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButton<String>(isExpanded: true, value: zone, items: [for (final z in zones) DropdownMenuItem(value: '${z['id']}', child: Text('${z['name']}'))], onChanged: (v) => set(() => zone = v ?? zone)),
                TextField(controller: name, decoration: InputDecoration(labelText: tr('Delante (opcional)'), hintText: tr('play, mc, www…'))),
              ],
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(x, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(x, true), child: const Text('Añadir'))],
          ),
        ),
      );
      if (ok != true || !c.mounted) return;
      await act(c, () => Api.i.post('/servers/$id/subdomains', {'mode': 'cloudflare', 'zone_id': zone, 'name': name.text.trim()}));
    } else {
      final v = await pedir(c, 'Añadir dominio', [('domain', 'Dominio', 'play.midominio.com')], yes: 'Añadir', info: 'Después te decimos qué poner en el DNS de tu dominio.');
      if (v == null || !c.mounted) return;
      await act(c, () => Api.i.post('/servers/$id/subdomains', {'mode': 'manual', 'domain': v['domain']}));
    }
    reload();
  }

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Dominios',
    load: (_) => Api.i.get('/servers/$id/subdomains'),
    builder: (c, d, reload) {
      final p = props(d);
      final list = ll(p['domains']);
      if (p['allowed'] != true) {
        return lista([
          vacio(LucideIcons.globe, 'Los dominios propios son para servidores de pago.'),
          FilledButton(onPressed: () => openUrl(c, '${p['storeUrl']}'), child: const Text('Ver planes')),
        ]);
      }
      return lista([
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
          child: Text('Pon tu propio dominio a este servidor (hasta ${p['max'] ?? 5}).', style: const TextStyle(color: C.muted)),
        ),
        if (list.length < ((p['max'] as num?) ?? 5)) FilledButton.icon(onPressed: () => _nuevo(c, p, reload), icon: const Icon(LucideIcons.plus, size: 16), label: const Text('Añadir dominio')),
        const SizedBox(height: 8),
        if (list.isEmpty) vacio(LucideIcons.globe, 'Todavía no has puesto ningún dominio.'),
        for (final s in list)
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('${s['domain']}', style: const TextStyle(fontWeight: FontWeight.w800, fontFamily: 'monospace'))),
                    pill(_estado[s['status']]?.$1 ?? '${s['status']}', _estado[s['status']]?.$2 ?? C.muted),
                  ],
                ),
                if (s['address'] != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Para conectarse: ${s['address']}', style: const TextStyle(color: C.muted, fontSize: 12.5))),
                if (s['last_error'] != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${s['last_error']}', style: const TextStyle(color: _rojo, fontSize: 12.5))),
                if (s['provider'] == 'manual' && ll(s['records']).isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text('Pon esto en el DNS de tu dominio:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 4),
                  for (final r in ll(s['records'])) Dato('${r['type']} · ${r['name']}', '${r['value']}'),
                ],
                Row(
                  children: [
                    if (s['status'] != 'active')
                      TextButton.icon(
                        onPressed: () async {
                          await act(c, () => Api.i.post('/servers/$id/subdomains/${s['id']}/verify', {}));
                          reload();
                        },
                        icon: const Icon(LucideIcons.refreshCw, size: 16),
                        label: const Text('Comprobar'),
                      ),
                    const Spacer(),
                    if (s['can_delete'] == true)
                      IconButton(
                        onPressed: () async {
                          if (!await confirmar(c, '¿Quitar ${s['domain']}?', 'Dejará de llevar a tu servidor.', yes: 'Quitar', danger: true)) return;
                          if (!c.mounted) return;
                          await act(c, () => Api.i.delete('/servers/$id/subdomains/${s['id']}'));
                          reload();
                        },
                        icon: const Icon(LucideIcons.trash2, size: 18, color: _rojo),
                      ),
                  ],
                ),
              ],
            ),
          ),
      ]);
    },
  );
}

/* ------------------------------------------------------------------ Montajes */

class MontajesSeccion extends StatelessWidget {
  const MontajesSeccion({super.key, required this.server});
  final Map<String, dynamic> server;

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Puntos de montaje',
    load: (_) => Api.i.get('/servers/${server['id']}/mounts'),
    builder: (c, d, r) {
      final list = ll(props(d)['mounts']);
      return lista([
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
          child: Text('Carpetas del nodo que aparecen dentro de tu servidor.', style: TextStyle(color: C.muted)),
        ),
        if (list.isEmpty) vacio(LucideIcons.folderTree, 'Este servidor no tiene carpetas montadas.'),
        for (final m in list)
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('${m['name']}', style: const TextStyle(fontWeight: FontWeight.w800))),
                    pill(m['read_only'] == true ? 'Solo lectura' : 'Lectura y escritura', m['read_only'] == true ? C.amber : _verde),
                  ],
                ),
                if (m['description'] != null) Text('${m['description']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                const SizedBox(height: 6),
                Dato('Dentro del servidor', '${m['target']}'),
              ],
            ),
          ),
      ]);
    },
  );
}

/* ------------------------------------------------------------------ Webhooks */

class WebhooksSeccion extends StatelessWidget {
  const WebhooksSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  static const _ev = {
    'server:start': 'Encendido',
    'server:stop': 'Apagado',
    'server:crash': 'Caída',
    'server:backup.create': 'Copia hecha',
  };

  Future<void> _nuevo(BuildContext c, Future<void> Function() reload) async {
    final name = TextEditingController(), url = TextEditingController();
    final sel = {'server:start', 'server:stop', 'server:crash'};
    final ok = await showModalBottomSheet<bool>(
      context: c,
      isScrollControlled: true,
      backgroundColor: C.card,
      builder: (x) => StatefulBuilder(
        builder: (x, set) => Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + MediaQuery.of(x).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Nuevo webhook', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
              TextField(controller: name, decoration: InputDecoration(labelText: tr('Nombre'), hintText: tr('Avisos en Discord'))),
              TextField(controller: url, decoration: InputDecoration(labelText: tr('URL del webhook'), hintText: tr('https://discord.com/api/webhooks/…'))),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                children: [for (final e in _ev.entries) FilterChip(label: Text(e.value), selected: sel.contains(e.key), onSelected: (v) => set(() => v ? sel.add(e.key) : sel.remove(e.key)))],
              ),
              const SizedBox(height: 14),
              FilledButton(onPressed: () => Navigator.pop(x, true), child: const Text('Crear')),
            ],
          ),
        ),
      ),
    );
    if (ok != true || !c.mounted) return;
    await act(c, () => Api.i.post('/servers/$id/webhooks', {'name': name.text.trim(), 'url': url.text.trim(), 'events': sel.toList()}));
    reload();
  }

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Webhooks',
    load: (_) => Api.i.get('/servers/$id/webhooks'),
    fab: (c, reload) => FloatingActionButton.extended(onPressed: () => _nuevo(c, reload), icon: const Icon(LucideIcons.plus), label: const Text('Nuevo')),
    builder: (c, d, reload) {
      final list = ll(props(d)['webhooks']);
      return lista([
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
          child: Text('Avisos automáticos a Discord u otra web cuando tu servidor se enciende, se apaga o se cae.', style: TextStyle(color: C.muted)),
        ),
        if (list.isEmpty) vacio(LucideIcons.webhook, 'No tienes webhooks.'),
        for (final w in list)
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('${w['name']}', style: const TextStyle(fontWeight: FontWeight.w800))),
                    pill(w['enabled'] == true ? 'Activo' : 'Parado', w['enabled'] == true ? _verde : C.muted),
                  ],
                ),
                Text('${w['url']}'.replaceAll(RegExp(r'(?<=/webhooks/\d+/).+'), '••••'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'monospace', color: C.muted, fontSize: 12)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 4, children: [for (final e in (w['events'] as List? ?? const [])) pill(_ev['$e'] ?? '$e', C.pink)]),
                if (w['last_triggered_at'] != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Último aviso: ${fecha(w['last_triggered_at'])}', style: const TextStyle(color: C.muted, fontSize: 12))),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => act(c, () => Api.i.post('/servers/$id/webhooks/${w['id']}/test', {})),
                      icon: const Icon(LucideIcons.send, size: 16),
                      label: const Text('Probar'),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () async {
                        if (!await confirmar(c, '¿Borrar el webhook?', '«${w['name']}» dejará de avisar.', yes: 'Borrar', danger: true)) return;
                        if (!c.mounted) return;
                        await act(c, () => Api.i.delete('/servers/$id/webhooks/${w['id']}'));
                        reload();
                      },
                      icon: const Icon(LucideIcons.trash2, size: 18, color: _rojo),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ]);
    },
  );
}

/* ------------------------------------------------------------------ Actividad */

class ActividadSeccion extends StatelessWidget {
  const ActividadSeccion({super.key, required this.server});
  final Map<String, dynamic> server;

  static const _src = {'sftp': LucideIcons.keyRound, 'panel': LucideIcons.layoutDashboard, 'app': LucideIcons.smartphone, 'api': LucideIcons.code, 'system': LucideIcons.cpu};

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Actividad',
    load: (_) => Api.i.get('/servers/${server['id']}/activity'),
    builder: (c, d, r) {
      final list = ll(props(d)['activity']);
      return ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 30),
        itemCount: list.isEmpty ? 1 : list.length,
        itemBuilder: (_, i) {
          if (list.isEmpty) return vacio(LucideIcons.activity, 'Todavía no hay actividad.');
          final a = list[i];
          final u = mm(a['user']);
          return Box(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Avatar(url: u['avatar'] as String?, name: '${u['name'] ?? 'Sistema'}', size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: Nombre('${u['name'] ?? 'Sistema'}', foto: u['avatar'], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5))),
                          const SizedBox(width: 6),
                          Icon(_src[a['source']] ?? LucideIcons.circleDot, size: 13, color: C.muted),
                          const Spacer(),
                          Text(fecha(a['created_at']), style: const TextStyle(color: C.muted, fontSize: 11.5)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text('${a['description'] ?? a['action']}', style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/* ------------------------------------------------------------------ Inicio (variables de arranque) */

class InicioSeccion extends StatelessWidget {
  const InicioSeccion({super.key, required this.server});
  final Map<String, dynamic> server;

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Inicio',
    load: (_) => Api.i.get('/servers/${server['id']}/startup'),
    builder: (c, d, reload) => _Inicio(id: server['id'] as int, p: props(d), reload: reload),
  );
}

class _Inicio extends StatefulWidget {
  const _Inicio({required this.id, required this.p, required this.reload});
  final int id;
  final Map<String, dynamic> p;
  final Future<void> Function() reload;
  @override
  State<_Inicio> createState() => _InicioState();
}

class _InicioState extends State<_Inicio> {
  late final vars = ll(widget.p['variables']);
  late final ctrls = {for (final v in vars) '${v['env_variable']}': TextEditingController(text: '${v['value'] ?? ''}')};
  late String image = '${mm(widget.p['startup'])['image'] ?? ''}';

  @override
  Widget build(BuildContext context) {
    final st = mm(widget.p['startup']);
    final images = mm(st['images']);
    return lista([
      const SectionTitle('Comando de arranque'),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .35), borderRadius: BorderRadius.circular(10), border: Border.all(color: C.line)),
        child: SelectableText('${st['rendered'] ?? st['raw'] ?? ''}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
      ),
      if (images.length > 1) ...[
        const SectionTitle('Versión'),
        Box(
          child: Row(
            children: [
              Expanded(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: images.values.contains(image) ? image : null,
                  items: [for (final e in images.entries) DropdownMenuItem(value: '${e.value}', child: Text(e.key))],
                  onChanged: (v) => setState(() => image = v ?? image),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () async {
                  await act(context, () => Api.i.put('/servers/${widget.id}/startup/image', {'image': image}));
                  widget.reload();
                },
                child: const Text('Cambiar'),
              ),
            ],
          ),
        ),
      ],
      const SectionTitle('Variables'),
      for (final v in vars)
        Box(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${v['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
              if ('${v['description'] ?? ''}'.trim().isNotEmpty) Text('${v['description']}'.trim(), style: const TextStyle(color: C.muted, fontSize: 12.5)),
              const SizedBox(height: 6),
              '${v['rules']}'.contains('boolean')
                  ? SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${v['env_variable']}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, color: C.muted)),
                      value: ctrls['${v['env_variable']}']!.text == '1' || ctrls['${v['env_variable']}']!.text == 'true',
                      onChanged: v['editable'] == true ? (b) => setState(() => ctrls['${v['env_variable']}']!.text = b ? '1' : '0') : null,
                    )
                  : TextField(
                      controller: ctrls['${v['env_variable']}'],
                      enabled: v['editable'] == true,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                      decoration: InputDecoration(isDense: true, labelText: '${v['env_variable']}', hintText: '${v['default_value'] ?? ''}'),
                    ),
            ],
          ),
        ),
      const SizedBox(height: 8),
      FilledButton.icon(
        onPressed: () async {
          await act(context, () => Api.i.put('/servers/${widget.id}/startup/variables', {
            'variables': {for (final v in vars) if (v['editable'] == true) '${v['env_variable']}': ctrls['${v['env_variable']}']!.text},
          }));
          widget.reload();
        },
        icon: const Icon(LucideIcons.save, size: 16),
        label: const Text('Guardar variables'),
      ),
    ]);
  }
}

/* ------------------------------------------------------------------ Usuarios */

class UsuariosSeccion extends StatelessWidget {
  const UsuariosSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  static const _perms = [
    ('console.view', 'Ver la consola'),
    ('console.commands', 'Enviar comandos'),
    ('power.start', 'Encender'),
    ('power.stop', 'Apagar'),
    ('power.restart', 'Reiniciar'),
    ('files.read', 'Ver y descargar archivos'),
    ('files.write', 'Crear y editar archivos'),
  ];

  Future<Set<String>?> _elegir(BuildContext c, String title, Set<String> now) => showModalBottomSheet<Set<String>>(
    context: c,
    backgroundColor: C.card,
    isScrollControlled: true,
    builder: (x) {
      final sel = {...now};
      return StatefulBuilder(
        builder: (x, set) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(padding: const EdgeInsets.all(16), child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
              for (final p in _perms) CheckboxListTile(value: sel.contains(p.$1), title: Text(p.$2), onChanged: (v) => set(() => v == true ? sel.add(p.$1) : sel.remove(p.$1))),
              Padding(padding: const EdgeInsets.all(16), child: FilledButton(onPressed: () => Navigator.pop(x, sel), child: const Text('Guardar'))),
            ],
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Usuarios',
    load: (_) => Api.i.get('/servers/$id/subusers'),
    fab: (c, reload) => FloatingActionButton.extended(
      onPressed: () async {
        final v = await pedir(c, 'Compartir el servidor', [('email', 'Correo o nombre de usuario', 'leo@correo.com')], yes: 'Siguiente', info: 'La persona tiene que tener cuenta en Cinammon.');
        if (v == null || v['email']!.isEmpty || !c.mounted) return;
        final perms = await _elegir(c, 'Qué puede hacer', {'console.view', 'console.commands', 'power.start', 'power.stop', 'power.restart', 'files.read', 'files.write'});
        if (perms == null || !c.mounted) return;
        await act(c, () => Api.i.post('/servers/$id/subusers', {'email': v['email'], 'permissions': perms.toList()}));
        reload();
      },
      icon: const Icon(LucideIcons.userPlus),
      label: const Text('Compartir'),
    ),
    builder: (c, d, reload) {
      final p = props(d);
      final o = mm(p['owner']);
      final subs = ll(p['subusers']);
      return lista([
        const SectionTitle('Dueño'),
        Box(
          child: Row(
            children: [
              Avatar(url: o['avatar'] as String?, name: '${o['name']}', size: 40),
              const SizedBox(width: 12),
              Expanded(child: Text('${o['name']}', style: const TextStyle(fontWeight: FontWeight.w800))),
              pill('Dueño', C.amber),
            ],
          ),
        ),
        const SectionTitle('Con acceso'),
        if (subs.isEmpty) vacio(LucideIcons.users, 'No lo compartes con nadie.'),
        for (final s in subs)
          Box(
            child: Row(
              children: [
                Avatar(url: s['avatar'] as String?, name: '${s['name']}', size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${s['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('${(s['permissions'] as List? ?? const []).length} permisos', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (a) async {
                    if (a == 'perms') {
                      final perms = await _elegir(c, 'Qué puede hacer ${s['name']}', {for (final x in (s['permissions'] as List? ?? const [])) '$x'});
                      if (perms == null || !c.mounted) return;
                      await act(c, () => Api.i.put('/servers/$id/subusers/${s['id']}', {'permissions': perms.toList()}));
                    } else if (a == 'owner') {
                      if (!await confirmar(c, '¿Pasar el servidor a ${s['name']}?', 'Será el nuevo dueño y tú dejarás de serlo.', yes: 'Pasar', danger: true)) return;
                      if (!c.mounted) return;
                      await act(c, () => Api.i.post('/servers/$id/transfer-owner', {'user_id': s['user_id']}));
                    } else {
                      if (!await confirmar(c, '¿Quitar a ${s['name']}?', 'Dejará de ver este servidor.', yes: 'Quitar', danger: true)) return;
                      if (!c.mounted) return;
                      await act(c, () => Api.i.delete('/servers/$id/subusers/${s['id']}'));
                    }
                    reload();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'perms', child: Text('Cambiar permisos')),
                    PopupMenuItem(value: 'owner', child: Text('Hacerle dueño')),
                    PopupMenuItem(value: 'delete', child: Text('Quitar', style: TextStyle(color: _rojo))),
                  ],
                ),
              ],
            ),
          ),
      ]);
    },
  );
}

/* ------------------------------------------------------------------ Configuración (administración) */

/// Resumen de la configuración del servidor para Owner y Admin. Editarla cambia muchos campos a la vez
/// (nodo, egg, puertos, variables…), así que se edita en la web para no pisar nada.
class ConfigSeccion extends StatelessWidget {
  const ConfigSeccion({super.key, required this.server});
  final Map<String, dynamic> server;

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Configuración',
    actions: [IconButton(tooltip: tr('Editar en la web'), onPressed: () => openUrl(context, 'https://panel.cinammon.net/servers/${server['id']}/edit'), icon: const Icon(LucideIcons.pencil, size: 20))],
    load: (_) => Api.i.get('/servers/${server['id']}/edit'),
    builder: (c, d, r) {
      final p = props(d);
      final s = mm(p['server']);
      final owner = mm(s['owner']);
      final node = mm(s['node']);
      String mb(dynamic v) => (v as num? ?? 0) == 0 ? 'Sin límite' : tam((v as num) * 1024 * 1024);
      return lista([
        Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${s['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
              if (s['description'] != null) Text('${s['description']}', style: const TextStyle(color: C.muted)),
              const SizedBox(height: 10),
              Dato('Dueño', '${owner['name'] ?? s['owner_id']}', mono: false),
              Dato('Nodo', '${node['name'] ?? s['node_id']}', mono: false),
              Dato('UUID', '${s['uuid']}'),
              Dato('Imagen', '${s['image']}'),
            ],
          ),
        ),
        const SectionTitle('Recursos'),
        Box(
          child: Column(
            children: [
              Dato('Memoria', mb(s['memory']), mono: false),
              Dato('Swap', mb(s['swap']), mono: false),
              Dato('Disco', mb(s['disk']), mono: false),
              Dato('CPU', (s['cpu'] as num? ?? 0) == 0 ? 'Sin límite' : '${s['cpu']} %', mono: false),
              Dato('Copias', '${s['backup_limit'] ?? 0}', mono: false),
              Dato('Bases de datos', '${s['database_limit'] ?? 0}', mono: false),
            ],
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: () => openUrl(c, 'https://panel.cinammon.net/servers/${server['id']}/edit'),
          icon: const Icon(LucideIcons.pencil, size: 16),
          label: const Text('Editar la configuración'),
        ),
      ]);
    },
  );
}
