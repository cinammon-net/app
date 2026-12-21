import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import 'ayuda.dart';
import 'tickets.dart';
import '../i18n.dart';
import '../nieve.dart';

/// Herramientas de la cuenta (1.5.0, 2026-12-17): Mis correos, Contraseñas guardadas, Crear web con IA y el
/// Laboratorio beta con pantallas propias en vez de la web. Datos: /api/app/v1/{correos,claves,crear-web,beta}
/// (AppHerramientasController en el panel, que usa la misma lógica que las webs).

List<Map<String, dynamic>> _l(dynamic v) => (v as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
String _err(Object e) => e is ApiError ? e.message : 'Sin conexión. Prueba otra vez.';

const _meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
String _fecha(String? iso, {bool hora = false}) {
  final t = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  if (t == null) return '';
  final f = '${t.day} ${_meses[t.month - 1]} ${t.year}';
  return hora ? '$f, ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}' : f;
}

Color _hex(String? h, Color fb) {
  if (h == null || h.length != 7 || !h.startsWith('#')) return fb;
  final v = int.tryParse(h.substring(1), radix: 16);
  return v == null ? fb : Color(0xFF000000 | v);
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.color, {this.icon});
  final String text;
  final Color color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(99), border: Border.all(color: color.withValues(alpha: .4))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) ...[Icon(icon, size: 12, color: color), const SizedBox(width: 4)],
      Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11.5)),
    ]),
  );
}

Future<void> _copiar(BuildContext context, String text, String que) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) toast(context, '$que copiado.');
}

/* ================================================================== Mis correos */

class CorreosScreen extends StatefulWidget {
  const CorreosScreen({super.key});
  @override
  State<CorreosScreen> createState() => _CorreosScreenState();
}

class _CorreosScreenState extends State<CorreosScreen> {
  String q = '';

  IconData _icon(String label) => switch (label) {
    'Bienvenida' => LucideIcons.partyPopper,
    'Soporte' => LucideIcons.lifeBuoy,
    'Cumpleaños' => LucideIcons.cake,
    'Mantenimiento' => LucideIcons.wrench,
    'Servidor nuevo' => LucideIcons.server,
    'Pedido' => LucideIcons.shoppingBag,
    'Pago confirmado' || 'Pago' || 'Pagos' => LucideIcons.creditCard,
    'Servidor gratis' => LucideIcons.gift,
    _ => LucideIcons.mail,
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mis correos')),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/correos'),
      builder: (context, d, reload) {
        final all = _l(d['mails']);
        final boxes = all.map((m) => '${m['to']}').toSet();
        final s = q.trim().toLowerCase();
        final list = s.isEmpty ? all : all.where((m) => '${m['subject']} ${m['label']}'.toLowerCase().contains(s)).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Tu buzón',
              icon: LucideIcons.mail,
              title: 'Mis correos',
              sub: 'Los correos que te ha mandado Cinammon (panel y tienda), siempre con el diseño de ahora.',
            ),
            if (d['tienda'] == false) ...[
              const SizedBox(height: 10),
              const Box(child: Text('La tienda no ha respondido: ahora mismo faltan sus correos (pedidos y pagos).', style: TextStyle(color: C.amber))),
            ],
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(hintText: tr('Buscar por asunto'), prefixIcon: Icon(LucideIcons.search, size: 18), isDense: true),
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              Box(child: Text(all.isEmpty ? 'Aún no te hemos mandado ningún correo.' : 'Ningún correo con eso.', style: const TextStyle(color: C.muted)))
            else
              Card(
                child: Column(children: [
                  for (final (i, m) in list.indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    InkWell(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CorreoScreen(source: '${m['source']}', uuid: '${m['uuid']}', subject: '${m['subject']}'))),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                        child: Row(children: [
                          IconTile(_icon('${m['label']}'), size: 38),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${m['subject']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                              const SizedBox(height: 5),
                              Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                                _Pill('${m['label']}', m['source'] == 'billing' ? C.amber : C.cyan),
                                Text(_fecha(m['sent_at'] as String?, hora: true), style: const TextStyle(color: C.muted, fontSize: 12)),
                                if (boxes.length > 1) Text('· ${m['to']}', style: const TextStyle(color: C.muted, fontSize: 12)),
                              ]),
                            ]),
                          ),
                          const Icon(LucideIcons.chevronRight, size: 18, color: C.muted),
                        ]),
                      ),
                    ),
                  ],
                ]),
              ),
          ],
        );
      },
    ),
  );
}

class CorreoScreen extends StatelessWidget {
  const CorreoScreen({super.key, required this.source, required this.uuid, this.subject});
  final String source, uuid;
  final String? subject;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(subject ?? 'Correo', maxLines: 1, overflow: TextOverflow.ellipsis)),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/correos/$source/$uuid'),
      builder: (context, d, reload) {
        final color = _hex(d['color'] as String?, C.pink);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            // Cabecera con el color del correo, como en la bandeja
            Container(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withValues(alpha: .45)),
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color.withValues(alpha: .28), color.withValues(alpha: .06), C.card]),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if ('${d['kicker'] ?? ''}'.isNotEmpty) Kicker('${d['kicker']}', icon: LucideIcons.mail, color: color),
                const SizedBox(height: 12),
                Text('${(d['title'] ?? '').toString().isEmpty ? subject ?? '' : d['title']}', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, height: 1.25)),
              ]),
            ),
            const SizedBox(height: 14),
            Box(padding: const EdgeInsets.fromLTRB(16, 6, 16, 10), child: Bloques(_l(d['blocks']))),
            for (final f in (d['foot'] as List? ?? []))
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
                child: Text('$f', textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 12, height: 1.45)),
              ),
          ],
        );
      },
    ),
  );
}

/* ================================================================== Contraseñas guardadas */

class ClavesScreen extends StatefulWidget {
  const ClavesScreen({super.key});
  @override
  State<ClavesScreen> createState() => _ClavesScreenState();
}

class _ClavesScreenState extends State<ClavesScreen> {
  Map<String, dynamic>? d;
  String? error;
  bool busy = true;
  String q = '';
  final code = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final j = await Api.i.get('/claves');
      if (mounted) {
        setState(() {
          d = j;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = _err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Pasado el rato sin código (423), vuelve a pedirlo.
  void _caducado(Object e) {
    if (e is ApiError && e.status == 423) {
      setState(() => d = {...?d, 'codigo': true, 'lista': []});
    }
    toast(context, _err(e));
  }

  Future<void> _confirmar() async {
    setState(() => busy = true);
    try {
      final j = await Api.i.post('/claves/codigo', {'codigo': code.text.trim()});
      code.clear();
      if (mounted) {
        setState(() {
          d = j;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) toast(context, _err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _editar([Map<String, dynamic>? actual]) async {
    final lista = await showModalBottomSheet<List>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ClaveForm(actual: actual),
    );
    if (lista != null && mounted) {
      setState(() => d = {...?d, 'lista': lista});
      toast(context, actual == null ? 'Contraseña guardada.' : 'Cambios guardados.');
    }
  }

  Future<void> _abrir(Map<String, dynamic> c) async {
    Map<String, dynamic> full;
    try {
      full = await Api.i.post('/claves/${c['id']}/ver', {});
    } catch (e) {
      if (mounted) _caducado(e);
      return;
    }
    if (!mounted) return;
    final r = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ClaveVer(id: c['id'] as int, d: full),
    );
    if (!mounted || r == null) return;
    if (r == 'editar') return _editar({...full, 'id': c['id']});
    if (r == 'borrar') {
      try {
        final j = await Api.i.post('/claves/${c['id']}/borrar', {});
        if (mounted) setState(() => d = {...?d, 'lista': j['lista']});
        if (mounted) toast(context, 'Contraseña borrada.');
      } catch (e) {
        if (mounted) _caducado(e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pedir = d?['codigo'] == true;
    final lista = _l(d?['lista']);
    final s = q.trim().toLowerCase();
    final vis = s.isEmpty ? lista : lista.where((c) => '${c['nombre']} ${c['usuario']} ${c['web']}'.toLowerCase().contains(s)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Contraseñas guardadas')),
      floatingActionButton: d == null || pedir ? null : FloatingActionButton.extended(onPressed: () => _editar(), icon: const Icon(LucideIcons.plus), label: const Text('Guardar una')),
      body: d == null
          ? Center(
              child: busy
                  ? const CircularProgressIndicator()
                  : Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(error ?? '', style: const TextStyle(color: C.muted)),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(onPressed: () {
                        setState(() => busy = true);
                        _load();
                      }, icon: const Icon(LucideIcons.refreshCw), label: const Text('Reintentar')),
                    ]),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
                children: [
                  const PageHead(
                    kicker: 'Solo tú',
                    icon: LucideIcons.lockKeyhole,
                    title: 'Tus contraseñas',
                    sub: 'Guárdalas cifradas en tu cuenta y ábrelas desde la app o la web. Nadie del equipo puede verlas.',
                  ),
                  const SizedBox(height: 12),
                  if (pedir) ...[
                    Box(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const Row(children: [
                          Icon(LucideIcons.shieldCheck, color: C.green),
                          SizedBox(width: 10),
                          Expanded(child: Text('Confirma que eres tú', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5))),
                        ]),
                        const SizedBox(height: 8),
                        Text(
                          'Escribe el código de 6 cifras de tu app de autenticación. Valdrá ${d?['minutos'] ?? 15} minutos en este dispositivo.',
                          style: const TextStyle(color: C.muted, height: 1.4),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: code,
                          autofocus: true,
                          keyboardType: TextInputType.number,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          textAlign: TextAlign.center,
                          maxLength: 6,
                          style: const TextStyle(fontSize: 24, letterSpacing: 8, fontWeight: FontWeight.w800),
                          onSubmitted: (_) => busy ? null : _confirmar(),
                          decoration: InputDecoration(hintText: tr('000000'), counterText: ''),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(onPressed: busy ? null : _confirmar, child: const Text('Abrir mis contraseñas')),
                      ]),
                    ),
                  ] else ...[
                    TextField(
                      onChanged: (v) => setState(() => q = v),
                      decoration: InputDecoration(hintText: 'Buscar entre ${lista.length} de ${d?['max'] ?? 300}', prefixIcon: const Icon(LucideIcons.search, size: 18), isDense: true),
                    ),
                    const SizedBox(height: 12),
                    if (vis.isEmpty)
                      Box(child: Text(lista.isEmpty ? 'Aún no has guardado ninguna. Pulsa «Guardar una».' : 'Ninguna con eso.', style: const TextStyle(color: C.muted)))
                    else
                      Card(
                        child: Column(children: [
                          for (final (i, c) in vis.indexed) ...[
                            if (i > 0) const Divider(height: 1),
                            ListTile(
                              onTap: c['rota'] == true ? null : () => _abrir(c),
                              leading: IconTile(c['rota'] == true ? LucideIcons.triangleAlert : LucideIcons.keyRound, size: 38, color: c['rota'] == true ? C.amber : null),
                              title: Text('${c['nombre']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text(
                                c['rota'] == true ? 'No se puede leer' : [c['usuario'], c['web']].where((x) => '${x ?? ''}'.isNotEmpty).join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: C.muted, fontSize: 12.5),
                              ),
                              trailing: const Icon(LucideIcons.chevronRight, size: 18, color: C.muted),
                            ),
                          ],
                        ]),
                      ),
                    const SizedBox(height: 14),
                    const Text(
                      'Por las normas de Discord, el bot nunca te pedirá ni te enseñará una contraseña: solo te da el enlace.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: C.muted, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _ClaveVer extends StatefulWidget {
  const _ClaveVer({required this.id, required this.d});
  final int id;
  final Map<String, dynamic> d;
  @override
  State<_ClaveVer> createState() => _ClaveVerState();
}

class _ClaveVerState extends State<_ClaveVer> {
  bool ver = false;

  Widget _campo(String label, String value, {bool secreto = false, bool enlace = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: C.muted, fontSize: 12)),
            const SizedBox(height: 3),
            SelectableText(
              secreto && !ver ? '•' * min(value.length, 14) : value,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, fontFamily: secreto ? 'monospace' : null, color: enlace ? C.cyan : null),
            ),
          ]),
        ),
        if (secreto) IconButton(tooltip: ver ? 'Ocultar' : 'Ver', onPressed: () => setState(() => ver = !ver), icon: Icon(ver ? LucideIcons.eyeOff : LucideIcons.eye, size: 18)),
        if (enlace) IconButton(tooltip: tr('Abrir'), onPressed: () => openUrl(context, value, external: true), icon: const Icon(LucideIcons.externalLink, size: 18)),
        IconButton(tooltip: tr('Copiar'), onPressed: () => _copiar(context, value, label), icon: const Icon(LucideIcons.copy, size: 18)),
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const IconTile(LucideIcons.keyRound, size: 40),
            const SizedBox(width: 12),
            Expanded(child: Text('${d['nombre']}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 16),
          if ('${d['usuario'] ?? ''}'.isNotEmpty) _campo('Usuario o correo', '${d['usuario']}'),
          _campo('Contraseña', '${d['password']}', secreto: true),
          if ('${d['web'] ?? ''}'.isNotEmpty) _campo('Web', '${d['web']}', enlace: true),
          if ('${d['notas'] ?? ''}'.isNotEmpty) _campo('Notas', '${d['notas']}'),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: () => Navigator.pop(context, 'editar'), icon: const Icon(LucideIcons.pencil, size: 17), label: const Text('Cambiar'))),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('¿Borrar esta contraseña?'),
                      content: Text('«${d['nombre']}» se borra para siempre.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
                        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Borrar')),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) Navigator.pop(context, 'borrar');
                },
                icon: const Icon(LucideIcons.trash2, size: 17, color: Color(0xFFF87171)),
                label: const Text('Borrar'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _ClaveForm extends StatefulWidget {
  const _ClaveForm({this.actual});
  final Map<String, dynamic>? actual;
  @override
  State<_ClaveForm> createState() => _ClaveFormState();
}

class _ClaveFormState extends State<_ClaveForm> {
  late final nombre = TextEditingController(text: '${widget.actual?['nombre'] ?? ''}');
  late final usuario = TextEditingController(text: '${widget.actual?['usuario'] ?? ''}');
  late final pass = TextEditingController(text: '${widget.actual?['password'] ?? ''}');
  late final web = TextEditingController(text: '${widget.actual?['web'] ?? ''}');
  late final notas = TextEditingController(text: '${widget.actual?['notas'] ?? ''}');
  bool hide = true, busy = false;
  String? error;

  @override
  void dispose() {
    for (final c in [nombre, usuario, pass, web, notas]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Contraseña fuerte al azar (letras, números y símbolos, sin las que se confunden).
  void _generar() {
    const chars = 'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789!@#%&*-_+=?';
    final r = Random.secure();
    setState(() {
      pass.text = List.generate(20, (_) => chars[r.nextInt(chars.length)]).join();
      hide = false;
    });
  }

  Future<void> _guardar() async {
    setState(() {
      busy = true;
      error = null;
    });
    var w = web.text.trim();
    if (w.isNotEmpty && !w.startsWith('http')) w = 'https://$w';
    try {
      final id = widget.actual?['id'];
      final j = await Api.i.post(id == null ? '/claves' : '/claves/$id', {
        'nombre': nombre.text.trim(),
        'usuario': usuario.text.trim(),
        'password': pass.text,
        'web': w,
        'notas': notas.text.trim(),
      });
      if (mounted) Navigator.pop(context, j['lista'] as List);
    } catch (e) {
      if (mounted) setState(() => error = _err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.actual == null ? 'Guardar una contraseña' : 'Cambiar «${widget.actual!['nombre']}»', style: orbitron(size: 16, weight: 800)),
        const SizedBox(height: 14),
        TextField(controller: nombre, maxLength: 80, decoration: InputDecoration(labelText: tr('Nombre'), hintText: tr('Ej. Gmail, Netflix, mi servidor'), counterText: '')),
        const SizedBox(height: 10),
        TextField(controller: usuario, decoration: InputDecoration(labelText: tr('Usuario o correo (si tiene)'))),
        const SizedBox(height: 10),
        TextField(
          controller: pass,
          obscureText: hide,
          style: const TextStyle(fontFamily: 'monospace'),
          decoration: InputDecoration(
            labelText: tr('Contraseña'),
            suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(tooltip: tr('Inventar una segura'), onPressed: _generar, icon: const Icon(LucideIcons.wandSparkles, size: 18)),
              IconButton(onPressed: () => setState(() => hide = !hide), icon: Icon(hide ? LucideIcons.eye : LucideIcons.eyeOff, size: 18)),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        TextField(controller: web, keyboardType: TextInputType.url, decoration: InputDecoration(labelText: tr('Web (si tiene)'), hintText: tr('https://…'))),
        const SizedBox(height: 10),
        TextField(controller: notas, minLines: 2, maxLines: 4, decoration: InputDecoration(labelText: tr('Notas (si quieres)'))),
        if (error != null) ...[const SizedBox(height: 10), Text(error!, style: const TextStyle(color: Color(0xFFF87171)))],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: busy ? null : _guardar,
          icon: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(LucideIcons.save, size: 18),
          label: const Text('Guardar'),
        ),
      ]),
    ),
  );
}

/* ================================================================== Crear web con IA */

class CrearWebScreen extends StatefulWidget {
  const CrearWebScreen({super.key});
  @override
  State<CrearWebScreen> createState() => _CrearWebScreenState();
}

class _CrearWebScreenState extends State<CrearWebScreen> {
  final prompt = TextEditingController();
  bool busy = false;
  int _v = 0;

  static const ideas = [
    'Una web para mi servidor de Minecraft con la IP, las normas y un botón a Discord',
    'Una página de presentación para mi clan de juegos con fondo oscuro y neones',
    'Un portfolio sencillo para enseñar mis dibujos',
    'Una landing para mi bot de Discord con sus comandos',
  ];

  @override
  void dispose() {
    prompt.dispose();
    super.dispose();
  }

  Future<void> _crear() async {
    setState(() => busy = true);
    try {
      final j = await Api.i.post('/crear-web', {'prompt': prompt.text.trim()});
      prompt.clear();
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => CrearWebSitioScreen(id: j['id'] as int)));
      if (mounted) setState(() => _v++);
    } catch (e) {
      if (mounted) toast(context, _err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Color _color(String s) => switch (s) { 'working' => C.amber, 'error' => const Color(0xFFF87171), 'draft' => C.cyan, _ => C.green };
  String _estado(String s) => switch (s) { 'working' => 'Creándose', 'error' => 'Falló', 'draft' => 'Por empezar', _ => 'Lista' };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Crear web con IA')),
    body: Loader<Map<String, dynamic>>(
      key: ValueKey(_v),
      load: () => Api.i.get('/crear-web'),
      builder: (context, d, reload) {
        final sites = _l(d['sites']);
        final left = (d['left'] as Map?) ?? {};
        final allowed = d['allowed'] == true;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Con IA',
              icon: LucideIcons.sparkles,
              title: 'Crea tu web',
              sub: 'Cuéntale a la IA qué web quieres y la hace en un minuto. Luego la vas cambiando hablando con ella.',
            ),
            const SizedBox(height: 12),
            if (!allowed)
              Box(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('Es para clientes con un servidor en Cinammon', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 6),
                  const Text('Consigue uno (también hay gratis con cinetas) y podrás crear webs con la IA.', style: TextStyle(color: C.muted, height: 1.4)),
                  const SizedBox(height: 12),
                  FilledButton.icon(onPressed: () => openStore(context, 'store'), icon: const Icon(LucideIcons.shoppingBag, size: 18), label: const Text('Ver los planes')),
                ]),
              )
            else ...[
              Box(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  TextField(
                    controller: prompt,
                    minLines: 3,
                    maxLines: 6,
                    maxLength: 2000,
                    decoration: InputDecoration(hintText: tr('Ej. Una web para mi servidor de Minecraft con la IP, las normas y un botón a Discord')),
                  ),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final i in ideas)
                      ActionChip(label: Text(i, maxLines: 1, overflow: TextOverflow.ellipsis), onPressed: () => setState(() => prompt.text = i)),
                  ]),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: busy || (left['new'] ?? 0) == 0 ? null : _crear,
                    icon: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(LucideIcons.wandSparkles, size: 18),
                    label: const Text('Crear mi web'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    left['month'] == true
                        ? 'La IA ha llegado a su límite de este mes. Vuelve el día 1.'
                        : 'Hoy te quedan ${left['new']} webs nuevas y ${left['changes']} cambios.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: C.muted, fontSize: 12.5),
                  ),
                ]),
              ),
            ],
            if (sites.isNotEmpty) ...[
              const SectionTitle('Tus webs'),
              Card(
                child: Column(children: [
                  for (final (i, s) in sites.indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      onTap: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => CrearWebSitioScreen(id: s['id'] as int)));
                        await reload();
                      },
                      leading: const IconTile(LucideIcons.globe, size: 38),
                      title: Text('${s['title']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('Cambiada ${ago(s['updated'] as String?)}', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                      trailing: _Pill(_estado('${s['status']}'), _color('${s['status']}')),
                    ),
                  ],
                ]),
              ),
            ],
            if (d['from'] != null) ...[
              const SizedBox(height: 14),
              Text('Para tenerla en internet con tu dominio hace falta un plan de Hosting Web, desde ${money(d['from'] as num)} al mes.', textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 12.5)),
            ],
          ],
        );
      },
    ),
  );
}

class CrearWebSitioScreen extends StatefulWidget {
  const CrearWebSitioScreen({super.key, required this.id});
  final int id;
  @override
  State<CrearWebSitioScreen> createState() => _CrearWebSitioScreenState();
}

class _CrearWebSitioScreenState extends State<CrearWebSitioScreen> {
  Map<String, dynamic>? d;
  String? error;
  Timer? timer;
  bool sending = false, started = false;
  final msg = TextEditingController();
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    timer?.cancel();
    msg.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final j = await Api.i.get('/crear-web/${widget.id}');
      if (!mounted) return;
      final antes = _l(d?['history']).length;
      setState(() {
        d = j;
        error = null;
      });
      // Pedida desde Discord: se empieza al abrirla, como en la web
      if (j['status'] == 'draft' && !started) {
        started = true;
        try {
          await Api.i.post('/crear-web/${widget.id}/empezar', {});
        } catch (e) {
          if (mounted) toast(context, _err(e));
        }
      }
      timer?.cancel();
      if (j['status'] == 'working' || j['status'] == 'draft') timer = Timer(const Duration(milliseconds: 2500), _load);
      if (_l(j['history']).length != antes) _bajar();
    } catch (e) {
      if (mounted) setState(() => error = _err(e));
    }
  }

  void _bajar() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  });

  Future<void> _cambio() async {
    final t = msg.text.trim();
    if (t.length < 2) return;
    setState(() => sending = true);
    try {
      await Api.i.post('/crear-web/${widget.id}/cambios', {'prompt': t});
      msg.clear();
      await _load();
    } catch (e) {
      if (mounted) toast(context, _err(e));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _renombrar() async {
    final c = TextEditingController(text: '${d?['title'] ?? ''}');
    final t = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nombre de la web'),
        content: TextField(controller: c, autofocus: true, maxLength: 40),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Guardar')),
        ],
      ),
    );
    if (t == null || t.isEmpty) return;
    try {
      await Api.i.post('/crear-web/${widget.id}/nombre', {'title': t});
      await _load();
    } catch (e) {
      if (mounted) toast(context, _err(e));
    }
  }

  Future<void> _borrar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Borrar esta web?'),
        content: const Text('Se borra para siempre, también el enlace para compartirla.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Borrar')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.i.post('/crear-web/${widget.id}/borrar', {});
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) toast(context, _err(e));
    }
  }

  void _publicar() {
    final plans = _l(d?['plans']);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Publicar tu web', style: orbitron(size: 16, weight: 800)),
            const SizedBox(height: 8),
            const Text('Para tenerla en internet con tu propio dominio necesitas un plan de Hosting Web. Después subes el archivo de tu web desde el panel.', style: TextStyle(color: C.muted, height: 1.4)),
            const SizedBox(height: 14),
            for (final p in plans)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Box(
                  color: p['popular'] == true ? C.tint : null,
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Text('${p['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          if (p['popular'] == true) ...[const SizedBox(width: 6), _Pill('Popular', C.pink)],
                        ]),
                        const SizedBox(height: 4),
                        Text(_l(p['features']).isEmpty ? '${p['storage'] ?? ''} GB' : (p['features'] as List).join(' · '), style: const TextStyle(color: C.muted, fontSize: 12.5)),
                      ]),
                    ),
                    Text('${money(p['price'] as num)}/mes', style: const TextStyle(fontWeight: FontWeight.w800)),
                  ]),
                ),
              ),
            const SizedBox(height: 6),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                openStore(context, 'store');
              },
              icon: const Icon(LucideIcons.shoppingBag, size: 18),
              label: const Text('Ver los planes en la tienda'),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = d;
    final status = '${s?['status'] ?? ''}';
    final working = status == 'working' || status == 'draft';
    final share = s?['share'] as String?;
    final left = (s?['left'] as Map?) ?? {};
    final hist = _l(s?['history']);
    return Scaffold(
      appBar: AppBar(
        title: Text('${s?['title'] ?? 'Mi web'}', maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (s != null)
            PopupMenuButton<String>(
              onSelected: (v) => v == 'nombre' ? _renombrar() : (v == 'borrar' ? _borrar() : _publicar()),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'nombre', child: Text('Cambiar el nombre')),
                PopupMenuItem(value: 'publicar', child: Text('Publicar en internet')),
                PopupMenuItem(value: 'borrar', child: Text('Borrar la web')),
              ],
            ),
        ],
      ),
      body: s == null
          ? Center(child: error == null ? const Cargando() : Text(error!, style: const TextStyle(color: C.muted)))
          : Column(children: [
              Expanded(
                child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  children: [
                    Box(
                      color: C.tint,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        if (working) ...[
                          Row(children: [
                            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                (s['chars'] ?? 0) > 0 ? 'La IA está escribiendo tu web… (${s['chars']} letras)' : 'La IA está pensando tu web…',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 10),
                          const LinearProgressIndicator(),
                          const SizedBox(height: 8),
                          const Text('Tarda alrededor de un minuto. Puedes salir: seguirá creándose.', style: TextStyle(color: C.muted, fontSize: 12.5)),
                        ] else if (share != null) ...[
                          Row(children: [
                            const IconTile(LucideIcons.globe, size: 40, color: C.green),
                            const SizedBox(width: 12),
                            const Expanded(child: Text('Tu web está lista', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5))),
                          ]),
                          const SizedBox(height: 12),
                          FilledButton.icon(onPressed: () => openUrl(context, share, title: '${s['title']}'), icon: const Icon(LucideIcons.eye, size: 18), label: const Text('Ver mi web')),
                          const SizedBox(height: 8),
                          Row(children: [
                            Expanded(child: OutlinedButton.icon(onPressed: () => _copiar(context, share, 'Enlace'), icon: const Icon(LucideIcons.link, size: 17), label: const Text('Compartir'))),
                            const SizedBox(width: 8),
                            Expanded(child: OutlinedButton.icon(onPressed: _publicar, icon: const Icon(LucideIcons.rocket, size: 17), label: const Text('Publicar'))),
                          ]),
                        ] else
                          Text('${s['error'] ?? 'Esta web no se llegó a crear. Empieza una nueva.'}', style: const TextStyle(color: Color(0xFFFCA5A5))),
                      ]),
                    ),
                    const SectionTitle('Conversación'),
                    for (final h in hist)
                      ChatBubble(
                        mine: h['role'] == 'user',
                        author: h['role'] == 'user' ? 'Tú' : 'IA de Cinammon',
                        text: '${h['text']}',
                        images: const [],
                        at: h['at'] as String?,
                      ),
                    if (hist.isEmpty) const Text('Aquí saldrá lo que le pidas a la IA y lo que te conteste.', style: TextStyle(color: C.muted)),
                  ],
                ),
              ),
              if (share != null || working)
                Container(
                  decoration: const BoxDecoration(color: C.bar, border: Border(top: BorderSide(color: C.line))),
                  padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                  child: SafeArea(
                    top: false,
                    child: Row(children: [
                      Expanded(
                        child: TextField(
                          controller: msg,
                          enabled: !working,
                          minLines: 1,
                          maxLines: 4,
                          maxLength: 1500,
                          decoration: InputDecoration(
                            hintText: working ? 'Espera a que termine…' : 'Pide un cambio (quedan ${left['changes'] ?? 0} hoy)',
                            counterText: '',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filled(
                        onPressed: working || sending ? null : _cambio,
                        icon: sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(LucideIcons.send, size: 18),
                      ),
                    ]),
                  ),
                ),
            ]),
    );
  }
}

/* ================================================================== Laboratorio beta */

class BetaScreen extends StatefulWidget {
  const BetaScreen({super.key});
  @override
  State<BetaScreen> createState() => _BetaScreenState();
}

class _BetaScreenState extends State<BetaScreen> {
  int _v = 0;
  final picks = <String>{};
  bool busy = false;

  void _reload() => setState(() {
    _v++;
    picks.clear();
  });

  Future<void> _post(String path, [Map<String, dynamic> body = const {}]) async {
    setState(() => busy = true);
    try {
      final j = await Api.i.post(path, body);
      if (mounted) toast(context, '${j['message'] ?? 'Hecho.'}');
      _reload();
    } catch (e) {
      if (mounted) toast(context, _err(e));
      if (path == '/beta/prueba') _reload(); // la prueba se gasta: sale otra
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _opinar(Map<String, dynamic> e, String verdict) async {
    final mine = e['mine'] as Map?;
    final note = TextEditingController(text: mine?['verdict'] == verdict ? '${mine?['note'] ?? ''}' : '');
    final txt = switch (verdict) { 'ok' => 'Funciona', 'bug' => 'Falla', _ => 'Idea' };
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(ctx).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('$txt · ${e['title']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 10),
          TextField(
            controller: note,
            autofocus: verdict != 'ok',
            minLines: 3,
            maxLines: 6,
            maxLength: 1500,
            decoration: InputDecoration(
              hintText: switch (verdict) {
                'ok' => 'Si quieres, cuéntalo (con 20 letras o más ganas otra probeta)',
                'bug' => 'Qué hiciste y qué falló (10 letras o más)',
                _ => 'Tu idea en una frase (10 letras o más)',
              },
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Enviar')),
        ]),
      ),
    );
    if (ok == true) await _post('/beta/experimentos/${e['id']}', {'verdict': verdict, 'note': note.text.trim()});
  }

  Widget _carnet(Map<String, dynamic> t, Map<String, dynamic> d) {
    final rank = (t['rank'] as Map?) ?? {};
    final color = _hex(rank['color'] as String?, C.green);
    final next = rank['next'] as Map?;
    final pts = (t['points'] as num?)?.toInt() ?? 0;
    final pro = t['pro'] == true;
    final from = (rank['min'] as num?)?.toInt() ?? 0;
    final to = (next?['min'] as num?)?.toInt();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: (pro ? const Color(0xFFF0ABFC) : color).withValues(alpha: .55), width: 1.4),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color.withValues(alpha: .22), C.card, if (pro) const Color(0xFFF0ABFC).withValues(alpha: .14) else C.card]),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(LucideIcons.flaskConical, color: color, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('CARNET DEL LABORATORIO', style: orbitron(size: 10.5, weight: 700, spacing: 1.4, color: C.muted)),
              const SizedBox(height: 4),
              Text('${t['number']}', style: orbitron(size: 26, weight: 900, color: pro ? const Color(0xFFF0ABFC) : C.text)),
            ]),
          ),
          if (pro) const _Pill('Beta Pro', Color(0xFFF0ABFC), icon: LucideIcons.gem),
        ]),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 6, children: [
          _Pill('${rank['label']}', color, icon: LucideIcons.award),
          _Pill('$pts probetas', C.cyan, icon: LucideIcons.testTube),
          _Pill('${t['opinions'] ?? 0} opiniones', C.amber, icon: LucideIcons.messageSquare),
        ]),
        if (to != null) ...[
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(value: ((pts - from) / max(1, to - from)).clamp(0, 1).toDouble(), minHeight: 7, color: color, backgroundColor: C.line),
          ),
          const SizedBox(height: 6),
          Text('Te faltan ${to - pts} probetas para ${next?['label']}.', style: const TextStyle(color: C.muted, fontSize: 12.5)),
        ],
        if (t['pro_trial_until'] != null) ...[
          const SizedBox(height: 8),
          Text('Beta Pro en prueba hasta el ${_fecha(t['pro_trial_until'] as String?)}.', style: const TextStyle(color: Color(0xFFF0ABFC), fontSize: 12.5)),
        ],
        const SizedBox(height: 8),
        Text('En el laboratorio desde el ${_fecha(t['joined_at'] as String?)} · ${d['testers']} testers activos', style: const TextStyle(color: C.muted, fontSize: 12)),
      ]),
    );
  }

  Widget _exp(Map<String, dynamic> e, bool active) {
    final c = (e['counts'] as Map?) ?? {};
    final mine = e['mine'] as Map?;
    final live = e['live'] == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 6, runSpacing: 6, children: [
            _Pill('${e['area']}', C.cyan),
            if (e['starter'] == true) _Pill('Misión de bienvenida', C.green),
            if (!live) const _Pill('Cerrado', C.muted),
            if (live && e['ends_at'] != null) _Pill('Hasta el ${_fecha(e['ends_at'] as String?)}', C.amber),
          ]),
          const SizedBox(height: 10),
          Text('${e['title']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          if ('${e['summary'] ?? ''}'.isNotEmpty) ...[const SizedBox(height: 6), Text('${e['summary']}', style: const TextStyle(color: Color(0xFFD6D3D1), height: 1.45))],
          if (live && '${e['how'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Cómo probarlo', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                const SizedBox(height: 4),
                Text('${e['how']}', style: const TextStyle(color: C.muted, height: 1.45)),
              ]),
            ),
          ],
          if (live && '${e['url'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 8),
            TextButton.icon(onPressed: () => openUrl(context, '${e['url']}'), icon: const Icon(LucideIcons.externalLink, size: 16), label: const Text('Abrir lo que se prueba')),
          ],
          const SizedBox(height: 10),
          Text('${c['ok'] ?? 0} funciona · ${c['bug'] ?? 0} falla · ${c['idea'] ?? 0} ideas', style: const TextStyle(color: C.muted, fontSize: 12.5)),
          if (mine != null) ...[
            const SizedBox(height: 6),
            Text(
              'Tu opinión: ${switch (mine['verdict']) { 'ok' => 'Funciona', 'bug' => 'Falla', _ => 'Idea' }}${mine['useful'] == true ? ' · el equipo la marcó como útil (+3)' : ''}',
              style: TextStyle(color: C.pink, fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ],
          if (live && active) ...[
            const SizedBox(height: 12),
            Row(children: [
              for (final (v, l, i, col) in [('ok', 'Funciona', LucideIcons.circleCheck, C.green), ('bug', 'Falla', LucideIcons.bug, const Color(0xFFF87171)), ('idea', 'Idea', LucideIcons.lightbulb, C.amber)])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: OutlinedButton.icon(
                      onPressed: busy ? null : () => _opinar(e, v),
                      style: mine?['verdict'] == v ? OutlinedButton.styleFrom(backgroundColor: col.withValues(alpha: .16), side: BorderSide(color: col)) : null,
                      icon: Icon(i, size: 16, color: col),
                      label: Text(l, style: const TextStyle(fontSize: 13)),
                    ),
                  ),
                ),
            ]),
          ],
        ]),
      ),
    );
  }

  Widget _prueba(Map<String, dynamic> p) {
    final lines = _l(p['lines']);
    final need = (p['bugs'] as num?)?.toInt() ?? 3;
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const IconTile(LucideIcons.microscope, size: 40),
          const SizedBox(width: 12),
          Expanded(child: Text('Prueba de acceso', style: orbitron(size: 15, weight: 800))),
        ]),
        const SizedBox(height: 10),
        Text(
          'Este panel de mentira tiene $need datos imposibles. Encuéntralos y tócalos para entrar al laboratorio. Tienes 3 intentos cada hora.',
          style: const TextStyle(color: C.muted, height: 1.45),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)),
          child: Column(children: [
            for (final (i, l) in lines.indexed) ...[
              if (i > 0) const Divider(height: 1),
              InkWell(
                onTap: () => setState(() {
                  final id = '${l['id']}';
                  if (!picks.remove(id) && picks.length < need) picks.add(id);
                }),
                child: Container(
                  color: picks.contains('${l['id']}') ? const Color(0x33EF4444) : null,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  child: Row(children: [
                    Icon(picks.contains('${l['id']}') ? LucideIcons.bug : LucideIcons.circle, size: 16, color: picks.contains('${l['id']}') ? const Color(0xFFF87171) : C.muted),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${l['text']}', style: const TextStyle(fontFamily: 'monospace', fontSize: 13.5))),
                  ]),
                ),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy || picks.length != need ? null : () => _post('/beta/prueba', {'token': p['token'], 'picks': picks.toList()}),
          child: Text(picks.length == need ? 'Comprobar' : 'Marca ${need - picks.length} más'),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Laboratorio beta')),
    body: Loader<Map<String, dynamic>>(
      key: ValueKey(_v),
      load: () => Api.i.get('/beta'),
      builder: (context, d, reload) {
        final t = d['tester'] as Map<String, dynamic>?;
        final active = d['active'] == true;
        final live = _l(d['live']);
        final past = _l(d['past']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Beta testers',
              icon: LucideIcons.flaskConical,
              title: 'Laboratorio Cinammon',
              sub: 'Prueba lo nuevo antes que nadie, di si funciona y gana probetas para subir de rango.',
            ),
            const SizedBox(height: 12),
            if (active && t != null) ...[
              _carnet(t, d),
              const SizedBox(height: 10),
              Box(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BetaProScreen())).then((_) => _reload()),
                child: Row(children: [
                  const IconTile(LucideIcons.gem, color: Color(0xFFF0ABFC), size: 38),
                  const SizedBox(width: 12),
                  Expanded(child: Text(t['pro'] == true ? 'Beta Pro: tu estado' : 'Beta Pro: requisitos y cómo pedirlo', style: const TextStyle(fontWeight: FontWeight.w700))),
                  const Icon(LucideIcons.chevronRight, size: 18, color: C.muted),
                ]),
              ),
              if (d['linked'] != true) ...[
                const SizedBox(height: 10),
                const Box(child: Text('Vincula tu Discord en Cuenta para entrar también a la zona beta de Discord.', style: TextStyle(color: C.amber))),
              ],
            ] else if (t != null && t['status'] == 'left') ...[
              Box(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('Tienes el carnet ${t['number']} con ${t['points']} probetas guardadas.', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  FilledButton(onPressed: busy ? null : () => _post('/beta/carnet/volver'), child: const Text('Volver al laboratorio')),
                ]),
              ),
            ] else if (t != null && t['status'] == 'removed') ...[
              const Box(child: Text('El equipo te sacó del laboratorio. Si crees que es un error, abre un ticket.', style: TextStyle(color: C.muted))),
            ] else if (d['staff'] == true || d['owner'] == true) ...[
              Box(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('Eres del equipo: entras sin prueba.', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  FilledButton(onPressed: busy ? null : () => _post('/beta/carnet/entrar'), child: const Text('Entrar al laboratorio')),
                ]),
              ),
            ] else if (d['blocked'] != null)
              Box(child: Text('${d['blocked']}', style: const TextStyle(color: C.amber)))
            else if (d['puzzle'] != null)
              _prueba(Map<String, dynamic>.from(d['puzzle'] as Map)),
            if (!active) ...[
              const SectionTitle('Rangos'),
              Card(
                child: Column(children: [
                  for (final (i, r) in _l(d['ranks']).indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      dense: true,
                      leading: Icon(LucideIcons.award, color: _hex(r['color'] as String?, C.pink)),
                      title: Text('${r['label']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      trailing: Text('${r['min']} probetas', style: const TextStyle(color: C.muted)),
                    ),
                  ],
                ]),
              ),
            ],
            if (live.isNotEmpty) ...[
              SectionTitle(active ? 'Experimentos abiertos' : 'Se está probando'),
              for (final e in live) _exp(e, active),
            ],
            if (past.isNotEmpty) ...[
              const SectionTitle('Cerrados hace poco'),
              for (final e in past) _exp(e, active),
            ],
            if (active) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (c) => AlertDialog(
                            title: const Text('¿Salir del laboratorio?'),
                            content: const Text('Tu carnet y tus probetas se guardan por si vuelves.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
                              FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Salir')),
                            ],
                          ),
                        );
                        if (ok == true) await _post('/beta/carnet/salir');
                      },
                icon: const Icon(LucideIcons.logOut, size: 16),
                label: const Text('Salir del laboratorio'),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class BetaProScreen extends StatefulWidget {
  const BetaProScreen({super.key});
  @override
  State<BetaProScreen> createState() => _BetaProScreenState();
}

class _BetaProScreenState extends State<BetaProScreen> {
  int _v = 0;
  final answers = <int, int>{};
  bool read = false, busy = false;
  final name = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> _post(String path, Map<String, dynamic> body) async {
    setState(() => busy = true);
    try {
      final j = await Api.i.post(path, body);
      if (mounted) toast(context, '${j['message'] ?? 'Hecho.'}');
    } catch (e) {
      if (mounted) toast(context, _err(e));
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          answers.clear();
          _v++;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Beta Pro')),
    body: Loader<Map<String, dynamic>>(
      key: ValueKey(_v),
      load: () => Api.i.get('/beta/pro'),
      builder: (context, d, reload) {
        final exam = d['exam'] as Map?;
        final qs = _l(exam?['questions']);
        const pro = Color(0xFFF0ABFC);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const PageHead(
              kicker: 'Lo más delicado',
              icon: LucideIcons.gem,
              title: 'Beta Pro',
              sub: 'Para testers de confianza: abre lo más delicado, como los VPS por encargo. Se consigue solo, con requisitos, un examen de casos y un acuerdo de confidencialidad.',
            ),
            const SizedBox(height: 12),
            if (d['pro'] == true)
              Box(
                color: C.tint,
                child: Row(children: [
                  const IconTile(LucideIcons.gem, color: pro, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      d['trial_until'] != null ? 'Eres Beta Pro (en prueba hasta el ${_fecha(d['trial_until'] as String?)}).' : 'Eres Beta Pro.',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                ]),
              ),
            const SectionTitle('Requisitos'),
            Card(
              child: Column(children: [
                for (final (i, r) in _l(d['reqs']).indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    dense: true,
                    leading: Icon(r['ok'] == true ? LucideIcons.circleCheck : LucideIcons.circle, color: r['ok'] == true ? C.green : C.muted),
                    title: Text('${r['label']}', style: const TextStyle(fontSize: 14)),
                  ),
                ],
              ]),
            ),
            const SizedBox(height: 12),
            if (d['status'] == 'exam' && d['wait'] != null)
              Box(child: Text('${d['wait']}', style: const TextStyle(color: C.amber)))
            else if (d['status'] == 'exam' && exam != null) ...[
              const SectionTitle('Examen de casos'),
              Text('Elige qué harías en cada caso. Aprobado con ${exam['pass']} de ${qs.length}.', style: const TextStyle(color: C.muted)),
              const SizedBox(height: 10),
              for (final q in qs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Box(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${(q['n'] as num).toInt() + 1}. ${q['q']}', style: const TextStyle(fontWeight: FontWeight.w700, height: 1.4)),
                      const SizedBox(height: 6),
                      RadioGroup<int>(
                        groupValue: answers[(q['n'] as num).toInt()],
                        onChanged: (v) => setState(() => answers[(q['n'] as num).toInt()] = v!),
                        child: Column(children: [
                          for (final (j, o) in (q['opts'] as List).indexed)
                            RadioListTile<int>(dense: true, contentPadding: EdgeInsets.zero, value: j, title: Text('$o', style: const TextStyle(fontSize: 13.5))),
                        ]),
                      ),
                    ]),
                  ),
                ),
              FilledButton(
                onPressed: busy || answers.length < qs.length
                    ? null
                    : () => _post('/beta/pro/examen', {'token': exam['token'], 'a': [for (var i = 0; i < qs.length; i++) answers[i] ?? 0]}),
                child: Text(answers.length < qs.length ? 'Contesta todos (${answers.length}/${qs.length})' : 'Entregar el examen'),
              ),
            ] else if (d['status'] == 'agreement') ...[
              const SectionTitle('Acuerdo de confidencialidad'),
              Box(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final (i, a) in (d['agreement'] as List? ?? []).indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('${i + 1}. $a', style: const TextStyle(height: 1.45)),
                    ),
                  CheckboxListTile(
                    value: read,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (v) => setState(() => read = v ?? false),
                    title: const Text('Lo he leído y lo acepto'),
                  ),
                  TextField(controller: name, decoration: InputDecoration(labelText: tr('Escribe tu nombre de cuenta para firmar'), hintText: '${d['name']}')),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: busy || !read ? null : () => _post('/beta/pro/acuerdo', {'name': name.text.trim(), 'read': read}), child: const Text('Firmar')),
                ]),
              ),
            ] else if (d['pro'] != true) ...[
              if (d['blocked'] != null)
                Box(child: Text('${d['blocked']}', style: const TextStyle(color: C.amber)))
              else
                FilledButton.icon(
                  onPressed: busy || d['meets'] != true ? null : () => _post('/beta/pro/solicitar', {}),
                  icon: const Icon(LucideIcons.gem, size: 18),
                  label: Text(d['meets'] == true ? 'Pedir Beta Pro' : 'Aún no cumples los requisitos'),
                ),
            ],
          ],
        );
      },
    ),
  );
}
