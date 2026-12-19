import 'dart:convert';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import 'bots.dart';
import 'discord_ui.dart';
import '../i18n.dart';

/// Comandos propios sin programar (comandos.cinammon.net) en la app (1.3.0, 2026-12-17). La web tiene un lienzo;
/// aquí es una lista de bloques, más cómoda en el móvil, con el mismo formato que guarda el bot (flows-engine.js):
/// { id, on: slash|mensaje|entrada, enabled, name, description, options, match, cond, actions }.

Map<String, dynamic> _copia(Map<String, dynamic> m) => (jsonDecode(jsonEncode(m)) as Map).cast<String, dynamic>();
List<Map<String, dynamic>> _acts(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];

String cmdLabel(Map<String, dynamic> c) => switch (c['on']) {
  'mensaje' => '«${dm(c['match'])['text'] ?? '?'}»',
  'entrada' => 'Al entrar alguien',
  _ => '/${c['name'] ?? ''}',
};

const _tipos = <String, (IconData, String, String)>{
  'responder': (LucideIcons.messageSquareReply, 'Responder', 'Contesta con texto, tarjeta y botones.'),
  'canal': (LucideIcons.hash, 'Enviar en un canal', 'Manda un mensaje en el canal que elijas.'),
  'md': (LucideIcons.mail, 'Mensaje privado', 'Manda un privado a quien lo usa.'),
  'dar-rol': (LucideIcons.userPlus, 'Dar rol', 'Le pone un rol a alguien.'),
  'quitar-rol': (LucideIcons.userMinus, 'Quitar rol', 'Le quita un rol a alguien.'),
  'reaccionar': (LucideIcons.smilePlus, 'Reaccionar', 'Pone un emoji en el mensaje.'),
  'esperar': (LucideIcons.timer, 'Esperar', 'Espera unos segundos antes de seguir.'),
  'azar': (LucideIcons.dices, 'Respuesta al azar', 'Elige una de varias respuestas.'),
  'borrar': (LucideIcons.trash2, 'Borrar el mensaje', 'Borra el mensaje que lo activó.'),
  'si': (LucideIcons.split, 'Condición Sí / No', 'Hace una cosa u otra según algo.'),
};

/* ================================================================ servidores */

class ComandosPropiosScreen extends StatelessWidget {
  const ComandosPropiosScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Comandos propios')),
    body: Loader<Map<String, dynamic>>(
      load: () async {
        final d = await Api.i.get('/bot/cmd/servidores');
        return botOk(d);
      },
      builder: (context, d, reload) {
        final plan = dm(d['plan']);
        final servers = dl(d['servers']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Sin programar',
              icon: LucideIcons.blocks,
              title: 'Tus comandos',
              sub: 'Crea comandos para tu servidor juntando bloques: respuestas, tarjetas, botones, roles, mensajes privados y condiciones.',
            ),
            const SizedBox(height: 10),
            Box(
              color: C.tint,
              child: Row(
                children: [
                  const IconTile(LucideIcons.gem),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Plan ${plan['name'] ?? 'Gratis'}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        Text(
                          '${plan['commands']} comandos por servidor · ${plan['actions']} bloques · ${plan['guilds']} ${plan['guilds'] == 1 ? 'servidor' : 'servidores'}${plan['cond'] == true ? ' · condiciones' : ''}${plan['cards'] == true ? ' · tarjetas' : ''}',
                          style: const TextStyle(color: C.muted, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  if (plan['tier'] != 'ultra' && plan['store'] != null) TextButton(onPressed: () => openUrl(context, '${plan['store']}'), child: const Text('Mejorar')),
                ],
              ),
            ),
            const SectionTitle('Elige un servidor'),
            if (servers.isEmpty)
              Box(
                child: Column(
                  children: [
                    const Text(
                      'El bot de Cinammon no está en ningún servidor que gestiones (en el de Cinammon no se crean comandos propios).',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: C.muted),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: () => openUrl(context, '${d['invite']}', external: true),
                      icon: const Icon(LucideIcons.plus, size: 18),
                      label: const Text('Añadir el bot a un servidor'),
                    ),
                  ],
                ),
              ),
            for (final s in servers)
              Box(
                padding: const EdgeInsets.all(12),
                onTap: () => irA(context, ComandosServidorScreen(g: '${s['id']}', name: '${s['name']}')),
                child: Row(
                  children: [
                    Avatar(url: s['icon'] as String?, name: '${s['name']}', size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${s['name']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text('${fmt(s['commands'] as num?)} comandos · ${fmt(s['members'] as num?)} miembros', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    const Icon(LucideIcons.chevronRight, color: C.muted),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}

/* ================================================================ comandos de un servidor */

class ComandosServidorScreen extends StatefulWidget {
  const ComandosServidorScreen({super.key, required this.g, required this.name});
  final String g, name;
  @override
  State<ComandosServidorScreen> createState() => _ComandosServidorScreenState();
}

class _ComandosServidorScreenState extends State<ComandosServidorScreen> {
  Map<String, dynamic>? d;
  List<Map<String, dynamic>> cmds = [];
  String? error;
  bool dirty = false, saving = false;
  List<String> errors = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = botOk(await Api.i.get('/bot/cmd/servidor?g=${widget.g}'));
      if (mounted) {
        setState(() {
          d = r;
          cmds = _acts(r['commands']).map(_copia).toList();
          dirty = false;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> save() async {
    setState(() {
      saving = true;
      errors = [];
    });
    try {
      final r = await Api.i.post('/bot/cmd/guardar', {'g': widget.g, 'commands': cmds});
      if (!mounted) return;
      if (r['ok'] == true) {
        setState(() {
          cmds = _acts(r['commands']).map(_copia).toList();
          dirty = false;
        });
        final w = (r['warnings'] as List?)?.map((e) => '$e').toList() ?? [];
        toast(context, w.isEmpty ? 'Guardado. Los comandos de barra salen en Discord en unos segundos.' : w.join(' · '));
      } else {
        setState(() => errors = (r['errors'] as List?)?.map((e) => '$e').toList() ?? ['${r['error'] ?? 'No se pudo guardar.'}']);
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> edit(int? i) async {
    final data = d!;
    final base = i == null
        ? <String, dynamic>{
            'on': 'slash',
            'enabled': true,
            'name': '',
            'description': '',
            'options': [],
            'match': {'mode': 'exacto', 'text': ''},
            'cond': {'roles': [], 'channels': [], 'cooldown': 0, 'staff': false},
            'actions': [
              {'type': 'responder', 'text': '', 'private': false, 'buttons': []},
            ],
          }
        : _copia(cmds[i]);
    final r = await Navigator.push<Object>(
      context,
      MaterialPageRoute(
        builder: (_) => ComandoEditorScreen(cmd: base, ctx: data),
      ),
    );
    if (!mounted || r == null) return;
    setState(() {
      if (r == 'borrar') {
        if (i != null) cmds.removeAt(i);
      } else if (r is Map<String, dynamic>) {
        i == null ? cmds.add(r) : cmds[i] = r;
      }
      dirty = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = d;
    final plan = dm(data?['plan']);
    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (did, _) async {
        if (did) return;
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: C.card,
            title: const Text('Hay cambios sin guardar'),
            content: const Text('Si sales ahora se pierden.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salir sin guardar')),
              FilledButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Seguir aquí')),
            ],
          ),
        );
        if (ok == true && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(widget.name)),
        floatingActionButton: data == null
            ? null
            : FloatingActionButton.extended(
                backgroundColor: C.pink,
                foregroundColor: Colors.white,
                onPressed: cmds.length >= ((plan['commands'] as num?) ?? 5) ? () => toast(context, 'Tu plan ${plan['name']} permite ${plan['commands']} comandos por servidor.') : () => edit(null),
                icon: const Icon(LucideIcons.plus),
                label: const Text('Nuevo comando'),
              ),
        body: data == null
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
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                children: [
                  if (dm(data['bot'])['manageRoles'] == false)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text('El bot no tiene permiso para gestionar roles: los bloques de dar y quitar rol no funcionarán.', style: TextStyle(color: C.amber, fontSize: 12.5)),
                    ),
                  Text('${cmds.length} de ${plan['commands'] ?? '?'} comandos', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                  const SizedBox(height: 8),
                  if (cmds.isEmpty)
                    const Box(
                      child: Text('Aún no hay comandos. Crea el primero con «Nuevo comando».', style: TextStyle(color: C.muted)),
                    ),
                  for (final (i, c) in cmds.indexed)
                    Box(
                      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                      onTap: () => edit(i),
                      child: Row(
                        children: [
                          IconTile(c['on'] == 'mensaje' ? LucideIcons.messageSquareText : (c['on'] == 'entrada' ? LucideIcons.logIn : LucideIcons.slash), size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cmdLabel(c),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  '${_acts(c['actions']).length} ${_acts(c['actions']).length == 1 ? 'bloque' : 'bloques'}${c['on'] == 'slash' && '${c['description'] ?? ''}'.isNotEmpty ? ' · ${c['description']}' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: C.muted, fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: c['enabled'] != false,
                            activeThumbColor: C.pink,
                            onChanged: (v) => setState(() {
                              c['enabled'] = v;
                              dirty = true;
                            }),
                          ),
                        ],
                      ),
                    ),
                  if (errors.isNotEmpty)
                    Box(
                      color: const Color(0xFF2A1414),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'No se ha guardado',
                            style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFF87171)),
                          ),
                          for (final e in errors)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text('• $e', style: const TextStyle(fontSize: 13)),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: dirty && !saving ? save : null,
                    icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(LucideIcons.save, size: 18),
                    label: Text(dirty ? 'Guardar los cambios' : 'Todo guardado'),
                  ),
                ],
              ),
      ),
    );
  }
}

/* ================================================================ editor de un comando */

class ComandoEditorScreen extends StatefulWidget {
  const ComandoEditorScreen({super.key, required this.cmd, required this.ctx});
  final Map<String, dynamic> cmd;

  /// Lo del servidor: channels, roles, limits, plan.
  final Map<String, dynamic> ctx;
  @override
  State<ComandoEditorScreen> createState() => _ComandoEditorScreenState();
}

class _ComandoEditorScreenState extends State<ComandoEditorScreen> {
  late final Map<String, dynamic> c = widget.cmd;

  Map<String, dynamic> get cond => (c['cond'] ??= <String, dynamic>{'roles': [], 'channels': [], 'cooldown': 0, 'staff': false}) as Map<String, dynamic>;
  Map<String, dynamic> get match => (c['match'] ??= <String, dynamic>{'mode': 'exacto', 'text': ''}) as Map<String, dynamic>;

  @override
  Widget build(BuildContext context) {
    final on = '${c['on'] ?? 'slash'}';
    final roles = dl(widget.ctx['roles']);
    final channels = dl(widget.ctx['channels']);
    final plan = dm(widget.ctx['plan']);
    return Scaffold(
      appBar: AppBar(
        title: Text(c['id'] == null ? 'Nuevo comando' : cmdLabel(c)),
        actions: [
          if (c['id'] != null)
            IconButton(
              tooltip: tr('Borrar'),
              icon: const Icon(LucideIcons.trash2),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: C.card,
                    content: Text('¿Borrar ${cmdLabel(c)}? Se quita de Discord al guardar.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Borrar')),
                    ],
                  ),
                );
                if (ok == true && context.mounted) Navigator.pop(context, 'borrar');
              },
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: FilledButton.icon(onPressed: () => Navigator.pop(context, c), icon: const Icon(LucideIcons.check, size: 18), label: const Text('Listo')),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          const SectionTitle('Cuándo se activa'),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'slash', label: Text('/comando'), icon: Icon(LucideIcons.slash, size: 15)),
              ButtonSegment(value: 'mensaje', label: Text('Un mensaje'), icon: Icon(LucideIcons.messageSquareText, size: 15)),
              ButtonSegment(value: 'entrada', label: Text('Al entrar'), icon: Icon(LucideIcons.logIn, size: 15)),
            ],
            selected: {on},
            onSelectionChanged: (v) => setState(() => c['on'] = v.first),
          ),
          const SizedBox(height: 12),
          if (on == 'slash') ...[
            _Texto(label: 'Nombre del comando', value: '${c['name'] ?? ''}', hint: 'hola, normas, reglas…', prefix: '/', max: 32, onChanged: (v) => c['name'] = v.toLowerCase().replaceAll(' ', '-')),
            _Texto(label: 'Descripción', value: '${c['description'] ?? ''}', hint: 'Lo que sale debajo del nombre en Discord', max: 100, onChanged: (v) => c['description'] = v),
            _Opciones(c: c, onChanged: () => setState(() {})),
          ],
          if (on == 'mensaje') ...[
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'exacto', label: Text('Es exacto')),
                ButtonSegment(value: 'contiene', label: Text('Contiene')),
                ButtonSegment(value: 'empieza', label: Text('Empieza por')),
              ],
              selected: {'${match['mode'] ?? 'exacto'}'},
              onSelectionChanged: (v) => setState(() => match['mode'] = v.first),
            ),
            const SizedBox(height: 10),
            _Texto(label: 'Palabra o frase', value: '${match['text'] ?? ''}', hint: 'hola, buenos días…', max: 200, onChanged: (v) => match['text'] = v),
          ],
          if (on == 'entrada') const Text('Se ejecuta cada vez que entra alguien al servidor. {usuario} es quien entra.', style: TextStyle(color: C.muted, fontSize: 13)),
          const SectionTitle('Qué hace'),
          Text(
            'Variables: {usuario}, {usuario.nombre}, {servidor}, {servidor.miembros}, {canal}, {fecha}, {hora}, {azar:1-100}${on == 'slash' ? ', {opcion.nombre}' : ''}.',
            style: const TextStyle(color: C.muted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Bloques(
            list: _acts(c['actions']),
            onChanged: (l) => setState(() => c['actions'] = l),
            roles: roles,
            channels: channels,
            plan: plan,
            depth: 0,
            options: [for (final o in _acts(c['options'])) '${o['name']}'],
          ),
          const SectionTitle('Quién puede y dónde'),
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (plan['cond'] != true)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 6),
                    child: Text('Las condiciones de roles y canales son del plan Pro.', style: TextStyle(color: C.amber, fontSize: 12)),
                  ),
                _Elegir(
                  label: 'Solo con estos roles',
                  empty: 'Todo el mundo',
                  values: (cond['roles'] as List? ?? []).map((e) => '$e').toList(),
                  options: [for (final r in roles) DOpt('${r['id']}', '@${r['name']}', color: discordColor(r['color']))],
                  onChanged: (v) => setState(() => cond['roles'] = v),
                ),
                _Elegir(
                  label: 'Solo en estos canales',
                  empty: 'En todos',
                  values: (cond['channels'] as List? ?? []).map((e) => '$e').toList(),
                  options: [for (final ch in channels) DOpt('${ch['id']}', '#${ch['name']}', desc: (ch['category'] ?? '') == '' ? null : '${ch['category']}', icon: LucideIcons.hash)],
                  onChanged: (v) => setState(() => cond['channels'] = v),
                ),
                _Texto(label: 'Espera entre usos (segundos)', value: '${cond['cooldown'] ?? 0}', number: true, onChanged: (v) => cond['cooldown'] = int.tryParse(v) ?? 0),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Solo el staff', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Quien puede gestionar el servidor.', style: TextStyle(color: C.muted, fontSize: 12.5)),
                  value: cond['staff'] == true,
                  activeThumbColor: C.pink,
                  onChanged: (v) => setState(() => cond['staff'] = v),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Texto extends StatefulWidget {
  const _Texto({super.key, required this.label, required this.value, required this.onChanged, this.hint, this.max, this.prefix, this.lines = 1, this.number = false});
  final String label, value;
  final String? hint, prefix;
  final int? max;
  final int lines;
  final bool number;
  final ValueChanged<String> onChanged;
  @override
  State<_Texto> createState() => _TextoState();
}

class _TextoState extends State<_Texto> {
  late final ctl = TextEditingController(text: widget.value);
  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: ctl,
      maxLength: widget.max,
      minLines: widget.lines,
      maxLines: widget.lines == 1 ? 1 : 10,
      keyboardType: widget.number ? TextInputType.number : null,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        prefixText: widget.prefix,
        alignLabelWithHint: true,
        counterText: widget.max != null && widget.max! <= 100 ? '' : null,
      ),
      onChanged: widget.onChanged,
    ),
  );
}

class _Elegir extends StatelessWidget {
  const _Elegir({required this.label, required this.empty, required this.values, required this.options, required this.onChanged, this.multi = true});
  final String label, empty;
  final List<String> values;
  final List<DOpt> options;
  final ValueChanged<List<String>> onChanged;
  final bool multi;
  @override
  Widget build(BuildContext context) {
    final names = [
      for (final o in options)
        if (values.contains(o.value)) o.label,
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final r = await pickOptions(
            context,
            title: label,
            multi: multi,
            max: 25,
            options: [for (final o in options) DOpt(o.value, o.label, desc: o.desc, color: o.color, icon: o.icon, on: values.contains(o.value))],
          );
          if (r != null) onChanged(r);
        },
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
                      names.isEmpty ? empty : names.join(', '),
                      maxLines: 2,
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
}

/* ---------------------------------------------------------------- opciones del comando de barra */

class _Opciones extends StatelessWidget {
  const _Opciones({required this.c, required this.onChanged});
  final Map<String, dynamic> c;
  final VoidCallback onChanged;

  static const tipos = {'texto': 'Texto', 'numero': 'Número', 'usuario': 'Persona', 'rol': 'Rol', 'canal': 'Canal', 'si-no': 'Sí o no'};

  @override
  Widget build(BuildContext context) {
    final opts = _acts(c['options']);
    return Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Opciones', style: TextStyle(fontWeight: FontWeight.w800)),
          const Text('Lo que se rellena al usar el comando, como /dar-rol persona:@x. Se usan con {opcion.nombre}.', style: TextStyle(color: C.muted, fontSize: 12)),
          for (final (i, o) in opts.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _Texto(key: ValueKey('on$i${o.hashCode}'), label: 'Nombre', value: '${o['name'] ?? ''}', max: 32, onChanged: (v) => o['name'] = v.toLowerCase().replaceAll(' ', '-')),
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<String>(
                        value: tipos.containsKey(o['type']) ? '${o['type']}' : 'texto',
                        items: [for (final e in tipos.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                        onChanged: (v) {
                          o['type'] = v;
                          onChanged();
                        },
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.x, size: 18),
                        onPressed: () {
                          opts.removeAt(i);
                          c['options'] = opts;
                          onChanged();
                        },
                      ),
                    ],
                  ),
                  _Texto(key: ValueKey('od$i${o.hashCode}'), label: 'Descripción', value: '${o['description'] ?? ''}', max: 100, onChanged: (v) => o['description'] = v),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('Obligatoria'),
                    value: o['required'] == true,
                    onChanged: (v) {
                      o['required'] = v == true;
                      onChanged();
                    },
                  ),
                ],
              ),
            ),
          if (opts.length < 10)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  c['options'] = [
                    ...opts,
                    {'name': '', 'description': '', 'type': 'texto', 'required': false},
                  ];
                  onChanged();
                },
                icon: const Icon(LucideIcons.plus, size: 16),
                label: const Text('Añadir una opción'),
              ),
            ),
        ],
      ),
    );
  }
}

/* ---------------------------------------------------------------- lista de bloques (también dentro de botones y condiciones) */

class Bloques extends StatelessWidget {
  const Bloques({super.key, required this.list, required this.onChanged, required this.roles, required this.channels, required this.plan, required this.depth, this.options = const []});
  final List<Map<String, dynamic>> list;
  final ValueChanged<List<Map<String, dynamic>>> onChanged;
  final List<Map<String, dynamic>> roles, channels;
  final Map<String, dynamic> plan;
  final int depth;
  final List<String> options;

  Future<void> _add(BuildContext context) async {
    final max = (plan['actions'] as num?)?.toInt() ?? 5;
    if (list.length >= max) {
      toast(context, 'Tu plan ${plan['name']} permite $max bloques seguidos.');
      return;
    }
    final t = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: C.card,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final e in _tipos.entries)
              if (e.key != 'si' || depth < 3)
                ListTile(
                  leading: Icon(e.value.$1, color: C.pink),
                  title: Text(e.value.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(e.key == 'si' && plan['cond'] != true ? '${e.value.$3} (plan Pro)' : e.value.$3, style: const TextStyle(color: C.muted, fontSize: 12.5)),
                  onTap: () => Navigator.pop(ctx, e.key),
                ),
          ],
        ),
      ),
    );
    if (t == null) return;
    final a = <String, dynamic>{'type': t};
    if (['responder', 'canal', 'md'].contains(t)) a.addAll({'text': '', 'buttons': [], if (t == 'responder') 'private': false, if (t == 'canal') 'channel': ''});
    if (t == 'dar-rol' || t == 'quitar-rol') a.addAll({'role': '', 'who': 'usuario'});
    if (t == 'reaccionar') a['emoji'] = '👍';
    if (t == 'esperar') a['seconds'] = 3;
    if (t == 'azar') {
      a.addAll({
        'texts': ['', ''],
        'private': false,
      });
    }
    if (t == 'si') {
      a.addAll({
        'check': {'kind': 'rol', 'role': ''},
        'yes': [],
        'no': [],
      });
    }
    onChanged([...list, a]);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, a) in list.indexed)
        _Bloque(
          key: ObjectKey(a),
          a: a,
          n: i + 1,
          roles: roles,
          channels: channels,
          plan: plan,
          depth: depth,
          options: options,
          onChanged: () => onChanged(list),
          onRemove: () => onChanged([...list]..removeAt(i)),
          onUp: i == 0
              ? null
              : () => onChanged(
                  [...list]
                    ..removeAt(i)
                    ..insert(i - 1, a),
                ),
        ),
      OutlinedButton.icon(onPressed: () => _add(context), icon: const Icon(LucideIcons.plus, size: 17), label: Text(depth == 0 ? 'Añadir un bloque' : 'Añadir aquí')),
    ],
  );
}

class _Bloque extends StatelessWidget {
  const _Bloque({
    super.key,
    required this.a,
    required this.n,
    required this.roles,
    required this.channels,
    required this.plan,
    required this.depth,
    required this.options,
    required this.onChanged,
    required this.onRemove,
    this.onUp,
  });
  final Map<String, dynamic> a;
  final int n, depth;
  final List<Map<String, dynamic>> roles, channels;
  final Map<String, dynamic> plan;
  final List<String> options;
  final VoidCallback onChanged, onRemove;
  final VoidCallback? onUp;

  @override
  Widget build(BuildContext context) {
    final t = '${a['type']}';
    final info = _tipos[t] ?? (LucideIcons.box, t, '');
    final roleOpts = [for (final r in roles) DOpt('${r['id']}', '@${r['name']}', color: discordColor(r['color']), desc: r['ok'] == false ? '${r['why'] ?? 'el bot no puede darlo'}' : null)];
    final chanOpts = [for (final ch in channels) DOpt('${ch['id']}', '#${ch['name']}', desc: (ch['category'] ?? '') == '' ? null : '${ch['category']}', icon: LucideIcons.hash)];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: depth.isEven ? C.card : const Color(0xFF1A1613),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: C.line),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 6, 4, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(info.$1, size: 17, color: C.pink),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('$n. ${info.$2}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  if (onUp != null) IconButton(tooltip: tr('Subir'), visualDensity: VisualDensity.compact, icon: const Icon(LucideIcons.arrowUp, size: 17), onPressed: onUp),
                  IconButton(tooltip: tr('Quitar'), visualDensity: VisualDensity.compact, icon: const Icon(LucideIcons.x, size: 17), onPressed: onRemove),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: switch (t) {
                    'responder' || 'canal' || 'md' => [
                      if (t == 'canal')
                        _Elegir(
                          label: 'Canal',
                          empty: 'Elige un canal…',
                          multi: false,
                          values: ['${a['channel'] ?? ''}'],
                          options: chanOpts,
                          onChanged: (v) {
                            a['channel'] = v.isEmpty ? '' : v.first;
                            onChanged();
                          },
                        ),
                      _Texto(
                        label: 'Texto',
                        value: '${a['text'] ?? ''}',
                        lines: 3,
                        max: 2000,
                        onChanged: (v) {
                          a['text'] = v;
                        },
                      ),
                      if (t == 'responder')
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: const Text('Solo lo ve quien lo usa'),
                          value: a['private'] == true,
                          activeThumbColor: C.pink,
                          onChanged: (v) {
                            a['private'] = v;
                            onChanged();
                          },
                        ),
                      _Tarjeta(a: a, plan: plan, onChanged: onChanged),
                      _Botones(a: a, roles: roles, channels: channels, plan: plan, depth: depth, options: options, onChanged: onChanged),
                    ],
                    'dar-rol' || 'quitar-rol' => [
                      _Elegir(
                        label: 'Rol',
                        empty: 'Elige un rol…',
                        multi: false,
                        values: ['${a['role'] ?? ''}'],
                        options: roleOpts,
                        onChanged: (v) {
                          a['role'] = v.isEmpty ? '' : v.first;
                          onChanged();
                        },
                      ),
                      _Elegir(
                        label: 'A quién',
                        empty: 'Quien usa el comando',
                        multi: false,
                        values: ['${a['who'] ?? 'usuario'}'],
                        options: [
                          DOpt('usuario', 'Quien usa el comando'),
                          for (final o in options)
                            if (o.isNotEmpty) DOpt('opcion:$o', 'La persona de la opción «$o»'),
                        ],
                        onChanged: (v) {
                          a['who'] = v.isEmpty ? 'usuario' : v.first;
                          onChanged();
                        },
                      ),
                    ],
                    'reaccionar' => [_Texto(label: 'Emoji', value: '${a['emoji'] ?? ''}', max: 80, hint: '👍 o <:nombre:id>', onChanged: (v) => a['emoji'] = v)],
                    'esperar' => [
                      Text('${a['seconds'] ?? 3} segundos', style: const TextStyle(fontWeight: FontWeight.w700)),
                      Slider(
                        value: (((a['seconds'] as num?) ?? 3).toDouble()).clamp(1, 60),
                        min: 1,
                        max: 60,
                        divisions: 59,
                        activeColor: C.pink,
                        onChanged: (v) {
                          a['seconds'] = v.round();
                          onChanged();
                        },
                      ),
                    ],
                    'azar' => [
                      for (final (k, x) in (a['texts'] as List? ?? []).indexed)
                        Row(
                          children: [
                            Expanded(
                              child: _Texto(key: ValueKey('az$k${a.hashCode}'), label: 'Respuesta ${k + 1}', value: '$x', max: 2000, onChanged: (v) => (a['texts'] as List)[k] = v),
                            ),
                            if ((a['texts'] as List).length > 2)
                              IconButton(
                                icon: const Icon(LucideIcons.x, size: 16),
                                onPressed: () {
                                  (a['texts'] as List).removeAt(k);
                                  onChanged();
                                },
                              ),
                          ],
                        ),
                      if ((a['texts'] as List? ?? []).length < 20)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () {
                              a['texts'] = [...(a['texts'] as List? ?? []), ''];
                              onChanged();
                            },
                            icon: const Icon(LucideIcons.plus, size: 16),
                            label: const Text('Otra respuesta'),
                          ),
                        ),
                    ],
                    'borrar' => [const Text('Borra el mensaje que activó el comando (solo con «Un mensaje»).', style: TextStyle(color: C.muted, fontSize: 12.5))],
                    'si' => [_Condicion(a: a, roles: roles, channels: channels, plan: plan, depth: depth, options: options, onChanged: onChanged)],
                    _ => [Text('Bloque «$t»: se edita en la web.', style: const TextStyle(color: C.muted))],
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.a, required this.plan, required this.onChanged});
  final Map<String, dynamic> a;
  final Map<String, dynamic> plan;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) {
    final card = a['card'] is Map ? (a['card'] as Map).cast<String, dynamic>() : null;
    final on = card?['on'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: const Text('Con tarjeta (embed)'),
          subtitle: plan['cards'] == true ? null : const Text('Del plan Pro', style: TextStyle(color: C.amber, fontSize: 12)),
          value: on,
          activeThumbColor: C.pink,
          onChanged: (v) {
            a['card'] = v ? {'color': '#f5b301', 'title': '', 'text': '', 'footer': '', 'image': '', 'thumb': '', ...?card, 'on': true} : null;
            onChanged();
          },
        ),
        if (on && card != null) ...[
          _Texto(label: 'Título', value: '${card['title'] ?? ''}', max: 256, onChanged: (v) => card['title'] = v),
          _Texto(label: 'Texto de la tarjeta', value: '${card['text'] ?? ''}', lines: 3, max: 4000, onChanged: (v) => card['text'] = v),
          _Texto(label: 'Pie', value: '${card['footer'] ?? ''}', max: 200, onChanged: (v) => card['footer'] = v),
          _Texto(label: 'Imagen grande (https://…)', value: '${card['image'] ?? ''}', onChanged: (v) => card['image'] = v),
          _Texto(label: 'Imagen pequeña (https://…)', value: '${card['thumb'] ?? ''}', onChanged: (v) => card['thumb'] = v),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final h in const ['f5b301', 'ec4899', 'a855f7', '3b82f6', '22c55e', 'ef4444', 'f97316', 'ffffff'])
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    card['color'] = '#$h';
                    onChanged();
                  },
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: discordColor(h),
                      shape: BoxShape.circle,
                      border: Border.all(color: '${card['color']}'.replaceAll('#', '').toLowerCase() == h ? Colors.white : Colors.transparent, width: 2.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _Botones extends StatelessWidget {
  const _Botones({required this.a, required this.roles, required this.channels, required this.plan, required this.depth, required this.options, required this.onChanged});
  final Map<String, dynamic> a;
  final List<Map<String, dynamic>> roles, channels;
  final Map<String, dynamic> plan;
  final int depth;
  final List<String> options;
  final VoidCallback onChanged;

  static const estilos = {
    'azul': ('Azul', Color(0xFF5865F2)),
    'gris': ('Gris', Color(0xFF4E5058)),
    'verde': ('Verde', Color(0xFF16A34A)),
    'rojo': ('Rojo', Color(0xFFDC2626)),
    'enlace': ('Enlace', Color(0xFF26211E)),
  };

  @override
  Widget build(BuildContext context) {
    final btns = _acts(a['buttons']);
    final max = (plan['buttons'] as num?)?.toInt() ?? 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, b) in btns.indexed)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
            decoration: BoxDecoration(
              border: Border.all(color: C.line),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Texto(key: ValueKey('bl$i${b.hashCode}'), label: 'Botón ${i + 1}', value: '${b['label'] ?? ''}', max: 80, onChanged: (v) => b['label'] = v),
                    ),
                    const SizedBox(width: 6),
                    DropdownButton<String>(
                      value: estilos.containsKey(b['style']) ? '${b['style']}' : 'azul',
                      items: [
                        for (final e in estilos.entries)
                          DropdownMenuItem(
                            value: e.key,
                            child: Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(color: e.value.$2, borderRadius: BorderRadius.circular(3)),
                                ),
                                const SizedBox(width: 6),
                                Text(e.value.$1),
                              ],
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        b['style'] = v;
                        onChanged();
                      },
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.x, size: 16),
                      onPressed: () {
                        btns.removeAt(i);
                        a['buttons'] = btns;
                        onChanged();
                      },
                    ),
                  ],
                ),
                if (b['style'] == 'enlace')
                  _Texto(key: ValueKey('bu$i${b.hashCode}'), label: 'Enlace (https://…)', value: '${b['url'] ?? ''}', onChanged: (v) => b['url'] = v)
                else if (depth < 3) ...[
                  const Text('Al pulsarlo:', style: TextStyle(color: C.muted, fontSize: 12.5)),
                  const SizedBox(height: 6),
                  Bloques(
                    list: _acts(b['actions']),
                    onChanged: (l) {
                      b['actions'] = l;
                      onChanged();
                    },
                    roles: roles,
                    channels: channels,
                    plan: plan,
                    depth: depth + 1,
                    options: options,
                  ),
                ],
              ],
            ),
          ),
        if (btns.length < max && btns.length < 5)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                a['buttons'] = [
                  ...btns,
                  {'label': 'Botón', 'style': 'azul', 'actions': []},
                ];
                onChanged();
              },
              icon: const Icon(LucideIcons.plus, size: 16),
              label: const Text('Añadir un botón'),
            ),
          ),
      ],
    );
  }
}

class _Condicion extends StatelessWidget {
  const _Condicion({required this.a, required this.roles, required this.channels, required this.plan, required this.depth, required this.options, required this.onChanged});
  final Map<String, dynamic> a;
  final List<Map<String, dynamic>> roles, channels;
  final Map<String, dynamic> plan;
  final int depth;
  final List<String> options;
  final VoidCallback onChanged;

  static const kinds = {
    'rol': 'Tiene un rol',
    'canal': 'Está en un canal',
    'staff': 'Es del staff',
    'opcion': 'Una opción del comando',
    'texto': 'El texto del mensaje',
    'azar': 'Al azar (probabilidad)',
  };

  @override
  Widget build(BuildContext context) {
    final c = (a['check'] ??= <String, dynamic>{'kind': 'rol'}) as Map<String, dynamic>;
    final k = '${c['kind'] ?? 'rol'}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (plan['cond'] != true) const Text('Las condiciones son del plan Pro.', style: TextStyle(color: C.amber, fontSize: 12)),
        DropdownButtonFormField<String>(
          initialValue: kinds.containsKey(k) ? k : 'rol',
          decoration: InputDecoration(labelText: tr('Si…')),
          items: [for (final e in kinds.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) {
            a['check'] = {'kind': v};
            onChanged();
          },
        ),
        const SizedBox(height: 10),
        if (k == 'rol')
          _Elegir(
            label: 'Rol',
            empty: 'Elige un rol…',
            multi: false,
            values: ['${c['role'] ?? ''}'],
            options: [for (final r in roles) DOpt('${r['id']}', '@${r['name']}', color: discordColor(r['color']))],
            onChanged: (v) {
              c['role'] = v.isEmpty ? '' : v.first;
              onChanged();
            },
          ),
        if (k == 'canal')
          _Elegir(
            label: 'Canal',
            empty: 'Elige un canal…',
            multi: false,
            values: ['${c['channel'] ?? ''}'],
            options: [for (final ch in channels) DOpt('${ch['id']}', '#${ch['name']}', icon: LucideIcons.hash)],
            onChanged: (v) {
              c['channel'] = v.isEmpty ? '' : v.first;
              onChanged();
            },
          ),
        if (k == 'opcion') ...[
          _Elegir(
            label: 'Opción',
            empty: 'Elige una opción…',
            multi: false,
            values: ['${c['option'] ?? ''}'],
            options: [
              for (final o in options)
                if (o.isNotEmpty) DOpt(o, o),
            ],
            onChanged: (v) {
              c['option'] = v.isEmpty ? '' : v.first;
              onChanged();
            },
          ),
          DropdownButtonFormField<String>(
            initialValue: ['igual', 'contiene', 'existe'].contains(c['op']) ? '${c['op']}' : 'igual',
            decoration: InputDecoration(labelText: tr('Cómo')),
            items: const [
              DropdownMenuItem(value: 'igual', child: Text('Es igual a')),
              DropdownMenuItem(value: 'contiene', child: Text('Contiene')),
              DropdownMenuItem(value: 'existe', child: Text('Está rellena')),
            ],
            onChanged: (v) {
              c['op'] = v;
              onChanged();
            },
          ),
          const SizedBox(height: 10),
          if (c['op'] != 'existe') _Texto(label: 'Valor', value: '${c['value'] ?? ''}', max: 200, onChanged: (v) => c['value'] = v),
        ],
        if (k == 'texto') ...[
          DropdownButtonFormField<String>(
            initialValue: ['igual', 'contiene', 'empieza'].contains(c['op']) ? '${c['op']}' : 'contiene',
            decoration: InputDecoration(labelText: tr('Cómo')),
            items: const [
              DropdownMenuItem(value: 'igual', child: Text('Es igual a')),
              DropdownMenuItem(value: 'contiene', child: Text('Contiene')),
              DropdownMenuItem(value: 'empieza', child: Text('Empieza por')),
            ],
            onChanged: (v) {
              c['op'] = v;
              onChanged();
            },
          ),
          const SizedBox(height: 10),
          _Texto(label: 'Texto', value: '${c['value'] ?? ''}', max: 200, onChanged: (v) => c['value'] = v),
        ],
        if (k == 'azar') ...[
          Text('${c['percent'] ?? 50} % de las veces', style: const TextStyle(fontWeight: FontWeight.w700)),
          Slider(
            value: (((c['percent'] as num?) ?? 50).toDouble()).clamp(1, 99),
            min: 1,
            max: 99,
            activeColor: C.pink,
            onChanged: (v) {
              c['percent'] = v.round();
              onChanged();
            },
          ),
        ],
        const SizedBox(height: 6),
        Text(
          'Si se cumple',
          style: TextStyle(color: C.green, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Bloques(
          list: _acts(a['yes']),
          onChanged: (l) {
            a['yes'] = l;
            onChanged();
          },
          roles: roles,
          channels: channels,
          plan: plan,
          depth: depth + 1,
          options: options,
        ),
        const SizedBox(height: 8),
        const Text(
          'Si no',
          style: TextStyle(color: Color(0xFFF87171), fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Bloques(
          list: _acts(a['no']),
          onChanged: (l) {
            a['no'] = l;
            onChanged();
          },
          roles: roles,
          channels: channels,
          plan: plan,
          depth: depth + 1,
          options: options,
        ),
      ],
    );
  }
}
