import 'dart:io';

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:open_filex/open_filex.dart';

import '../api.dart';
import '../ui.dart';
import 'ajustes.dart';
import 'secciones2.dart';
import 'secciones3.dart';
import 'servidores.dart';
import '../i18n.dart';

/// Todas las secciones del servidor de la web, en la app y con su diseño (2026-12-17, «debe verse todo lo que se ve
/// en la web, pero con el diseño de la app»). Menú con los mismos grupos que la web. Cada pantalla usa
/// /api/app/v1/servers/{id}/… del panel, que llama a los mismos métodos de la web (AppWebBridge): mismos permisos,
/// mismas comprobaciones y mismos mensajes.

/* ------------------------------------------------------------------ piezas comunes */

Map<String, dynamic> mm(dynamic v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
List<Map<String, dynamic>> ll(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];

/// Props de una página de la web ({page, props}) o el JSON tal cual.
Map<String, dynamic> props(Map<String, dynamic> j) => j['props'] is Map ? mm(j['props']) : j;

/// Ejecuta una acción, enseña su mensaje (el mismo de la web) y devuelve la respuesta (null si falla).
Future<Map<String, dynamic>?> act(BuildContext context, Future<Map<String, dynamic>> Function() fn, {String? ok}) async {
  try {
    final r = await serverCall(context, fn);
    if (context.mounted) {
      final msg = (r['message'] as String?) ?? ok;
      if (msg != null && msg.isNotEmpty) toast(context, msg);
    }
    return r;
  } on ApiError catch (e) {
    if (context.mounted) toast(context, e.message);
  } catch (_) {
    if (context.mounted) toast(context, 'Sin conexión. Prueba otra vez.');
  }
  return null;
}

Future<bool> confirmar(BuildContext context, String title, String text, {String yes = 'Aceptar', bool danger = false}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: C.card,
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(
            style: danger ? FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444)) : null,
            onPressed: () => Navigator.pop(c, true),
            child: Text(yes),
          ),
        ],
      ),
    ) ==
    true;

/// Formulario sencillo en una hoja: campos de texto → valores (null si se cancela).
Future<Map<String, String>?> pedir(BuildContext context, String title, List<(String key, String label, String hint)> fields, {String yes = 'Guardar', String? info}) {
  final ctrls = {for (final f in fields) f.$1: TextEditingController()};
  return showModalBottomSheet<Map<String, String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + MediaQuery.of(ctx).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          if (info != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(info, style: const TextStyle(color: C.muted, fontSize: 13))),
          for (final f in fields)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: TextField(controller: ctrls[f.$1], decoration: InputDecoration(labelText: f.$2, hintText: f.$3)),
            ),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.pop(ctx, {for (final e in ctrls.entries) e.key: e.value.text.trim()}), child: Text(yes)),
        ],
      ),
    ),
  );
}

/// Pantalla de una sección: barra con título y el contenido cargado (tirar para recargar).
class Seccion extends StatelessWidget {
  const Seccion({super.key, required this.title, required this.load, required this.builder, this.actions, this.fab});
  final String title;
  final Future<Map<String, dynamic>> Function(BuildContext) load;
  final Widget Function(BuildContext, Map<String, dynamic>, Future<void> Function()) builder;
  final List<Widget>? actions;
  final Widget Function(BuildContext, Future<void> Function())? fab;

  @override
  Widget build(BuildContext context) {
    Future<void> Function()? reload;
    return Scaffold(
      appBar: AppBar(title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)), actions: actions),
      floatingActionButton: fab == null ? null : Builder(builder: (c) => fab!(c, () async => reload?.call())),
      body: Loader<Map<String, dynamic>>(
        load: () => serverCall(context, () => load(context)),
        builder: (c, d, r) {
          reload = r;
          return builder(c, d, r);
        },
      ),
    );
  }
}

/// Lista con margen y el «tirar para recargar» siempre activo.
Widget lista(List<Widget> children) => ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(14, 8, 14, 90), children: children);

Widget vacio(IconData icon, String text) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 40),
  child: Column(
    children: [
      Icon(icon, size: 42, color: C.muted),
      const SizedBox(height: 10),
      Text(text, textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
    ],
  ),
);

/// Fila «etiqueta: valor» con botón de copiar.
class Dato extends StatelessWidget {
  const Dato(this.label, this.value, {super.key, this.secret = false, this.mono = true});
  final String label, value;
  final bool secret, mono;
  @override
  Widget build(BuildContext context) => _Dato(label: label, value: value, secret: secret, mono: mono);
}

class _Dato extends StatefulWidget {
  const _Dato({required this.label, required this.value, required this.secret, required this.mono});
  final String label, value;
  final bool secret, mono;
  @override
  State<_Dato> createState() => _DatoState();
}

class _DatoState extends State<_Dato> {
  bool show = false;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .25), borderRadius: BorderRadius.circular(10), border: Border.all(color: C.line)),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.label, style: const TextStyle(color: C.muted, fontSize: 11.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                widget.secret && !show ? '•' * widget.value.length.clamp(6, 16) : (widget.value.isEmpty ? '—' : widget.value),
                style: TextStyle(fontFamily: widget.mono ? 'monospace' : null, fontSize: 14),
              ),
            ],
          ),
        ),
        if (widget.secret)
          IconButton(onPressed: () => setState(() => show = !show), icon: Icon(show ? LucideIcons.eyeOff : LucideIcons.eye, size: 18)),
        if (widget.value.isNotEmpty)
          IconButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: widget.value));
              toast(context, '${widget.label} copiado');
            },
            icon: const Icon(LucideIcons.copy, size: 18),
          ),
      ],
    ),
  );
}

/// Etiqueta de color pequeña.
Widget pill(String t, Color c) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
  decoration: BoxDecoration(color: c.withValues(alpha: .14), borderRadius: BorderRadius.circular(999), border: Border.all(color: c.withValues(alpha: .45))),
  child: Text(t, style: TextStyle(color: c, fontSize: 11.5, fontWeight: FontWeight.w800)),
);

String fecha(dynamic iso) {
  final t = DateTime.tryParse('${iso ?? ''}')?.toLocal();
  if (t == null) return '—';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.day}/${t.month}/${t.year} ${two(t.hour)}:${two(t.minute)}';
}

String tam(num? b) {
  if (b == null) return '—';
  const u = ['B', 'KB', 'MB', 'GB', 'TB'];
  var v = b.toDouble();
  var i = 0;
  while (v >= 1024 && i < u.length - 1) {
    v /= 1024;
    i++;
  }
  return '${v.toStringAsFixed(i == 0 ? 0 : 1)} ${u[i]}';
}

/* ------------------------------------------------------------------ menú (como la web) */

class _Item {
  const _Item(this.icon, this.title, this.sub, this.open, {this.badge});
  final IconData icon;
  final String title, sub;
  final Widget Function(Map<String, dynamic> s) open;
  final int? badge;
}

/// Pestaña «Secciones» del servidor: los mismos grupos y secciones que el menú de la web.
class SeccionesServidor extends StatefulWidget {
  const SeccionesServidor({super.key, required this.server});
  final Map<String, dynamic> server;
  @override
  State<SeccionesServidor> createState() => _SeccionesServidorState();
}

class _SeccionesServidorState extends State<SeccionesServidor> with AutomaticKeepAliveClientMixin {
  Map<String, dynamic> m = {};
  bool get bot => m['bot'] == true;
  bool get lavalink => m['lavalink'] == true;
  bool get admin => m['admin'] == true;
  int get errores => (m['errores'] as num? ?? 0).toInt();
  String? get addons => m['addons'] as String?;
  String? get gta => m['gta'] as String?;

  int get id => widget.server['id'] as int;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _extras();
  }

  /// Qué secciones tiene este servidor (/servers/{id}/menu: las mismas reglas que el menú de la web).
  Future<void> _extras() async {
    try {
      final r = await Api.i.get('/servers/$id/menu');
      if (mounted) setState(() => m = r);
      final ads = await Api.i.get('/servers/$id/publicidad');
      if (mounted && (ads['ads'] != null || ads['partner'] != null)) setState(() => m = {...m, 'publicidad': true});
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = widget.server;
    final grupos = <(String, List<_Item>)>[
      (
        'Gestión principal',
        [
          if (bot) _Item(LucideIcons.bot, 'Bot', 'Comandos, uso y registros de tu bot', (s) => BotSeccion(server: s)),
          if (m['players'] == true) _Item(LucideIcons.users, 'Jugadores', 'Conectados, OP, lista blanca y baneos', (s) => JugadoresSeccion(server: s)),
          if (gta != null) _Item(LucideIcons.users, 'Jugadores', 'Quién está jugando, echar y banear', (s) => GtaJugadoresSeccion(server: s)),
          if (gta != null) _Item(LucideIcons.package, gta == 'samp' ? 'Scripts y plugins' : (gta == 'ragemp' ? 'Packages' : 'Resources'), 'Activar, desactivar y borrar', (s) => GtaModsSeccion(server: s, title: gta == 'samp' ? 'Scripts y plugins' : (gta == 'ragemp' ? 'Packages' : 'Resources'))),
          if (gta != null) _Item(LucideIcons.gamepad2, 'Modalidades y ajustes', 'Modo de juego, nombre, jugadores y voz', (s) => GtaModosSeccion(server: s)),
          if (m['players'] == true) _Item(LucideIcons.slidersHorizontal, 'Ajustes del juego', 'Nombre, modo, dificultad y más', (s) => JuegoSeccion(server: s)),
          if (addons != null) _Item(LucideIcons.puzzle, addons == 'plugins' ? 'Plugins' : (addons == 'mods' ? 'Mods' : 'Plugins y mods'), 'Instala, activa y actualiza', (s) => AddonsSeccion(server: s, kind: addons!)),
          if (m['apps'] == true) _Item(LucideIcons.appWindow, 'Aplicaciones', 'WordPress y otras webs listas', (s) => AppsSeccion(server: s)),
          if (m['whatsapp'] == true) _Item(LucideIcons.messageCircle, 'WhatsApp', 'Vincular el número y estado del bot', (s) => WhatsappSeccion(server: s)),
          _Item(LucideIcons.scrollText, 'Registro de Wings', 'Lo que ha hecho el nodo con tu servidor', (s) => WingsSeccion(server: s)),
          _Item(LucideIcons.keyRound, 'Acceso SFTP', 'Datos para subir archivos con un programa', (s) => SftpSeccion(server: s)),
          _Item(LucideIcons.database, 'Bases de datos', 'Crea y gestiona tus bases de datos', (s) => BasesSeccion(server: s)),
          _Item(LucideIcons.archive, 'Copias de seguridad', 'Copias, restaurar y copias automáticas', (s) => CopiasSeccion(server: s)),
          _Item(LucideIcons.clock, 'Tareas', 'Reinicios, comandos y copias programadas', (s) => TareasSeccion(server: s)),
          _Item(LucideIcons.triangleAlert, 'Errores', 'Errores de la consola y cómo arreglarlos', (s) => ErroresSeccion(server: s), badge: errores),
          _Item(LucideIcons.network, 'Red y puertos', 'Puertos y quién puede conectarse', (s) => RedSeccion(server: s)),
          if (lavalink) _Item(LucideIcons.plug, 'Datos de conexión', 'Para conectar tu bot de música a este Lavalink', (s) => LavalinkSeccion(server: s)),
        ],
      ),
      (
        'Integraciones',
        [
          _Item(LucideIcons.globe, 'Dominios', 'Tu propio dominio para este servidor', (s) => DominiosSeccion(server: s)),
          _Item(LucideIcons.folderTree, 'Puntos de montaje', 'Carpetas compartidas del nodo', (s) => MontajesSeccion(server: s)),
          _Item(LucideIcons.webhook, 'Webhooks', 'Avisos a Discord u otras webs', (s) => WebhooksSeccion(server: s)),
          if (m['publicidad'] == true) _Item(LucideIcons.megaphone, 'Publicidad', 'Anuncios y enlace de partner', (s) => PublicidadSeccion(server: s)),
          _Item(LucideIcons.activity, 'Actividad', 'Quién ha hecho qué y cuándo', (s) => ActividadSeccion(server: s)),
        ],
      ),
      (
        'Ajustes del servidor',
        [
          _Item(LucideIcons.play, 'Inicio', 'Variables de arranque y versión', (s) => InicioSeccion(server: s)),
          _Item(LucideIcons.users, 'Usuarios', 'Comparte el servidor con otras personas', (s) => UsuariosSeccion(server: s)),
          _Item(LucideIcons.shieldCheck, 'Seguridad', 'Código de seguridad y bloqueo de tu cuenta', (s) => const SeguridadScreen()),
          if (admin) _Item(LucideIcons.settings, 'Configuración', 'Ajustes del servidor (administración)', (s) => ConfigSeccion(server: s)),
        ],
      ),
    ];
    return RefreshIndicator(
      color: C.pink,
      onRefresh: _extras,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 30),
        children: [
          for (final g in grupos) ...[
            SectionTitle(g.$1),
            for (final it in g.$2)
              Box(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => it.open(s))),
                child: Row(
                  children: [
                    IconTile(it.icon, size: 38, color: it.badge != null && it.badge! > 0 ? const Color(0xFFEF4444) : null),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(it.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          Text(it.sub, style: const TextStyle(color: C.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    if (it.badge != null && it.badge! > 0) pill('${it.badge}', const Color(0xFFEF4444)),
                    const SizedBox(width: 4),
                    const Icon(LucideIcons.chevronRight, size: 18, color: C.muted),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/* ------------------------------------------------------------------ Registro de Wings */

class WingsSeccion extends StatelessWidget {
  const WingsSeccion({super.key, required this.server});
  final Map<String, dynamic> server;

  static const _kinds = {
    'power': ('Encendido', LucideIcons.power),
    'boot': ('Arranque', LucideIcons.rocket),
    'crash': ('Caída', LucideIcons.triangleAlert),
    'install': ('Instalación', LucideIcons.download),
    'backup': ('Copia', LucideIcons.archive),
    'sftp': ('SFTP', LucideIcons.keyRound),
    'files': ('Archivos', LucideIcons.folder),
  };

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Registro de Wings',
    load: (_) => Api.i.get('/servers/${server['id']}/wings-log/events'),
    builder: (c, d, r) {
      final ev = ll(d['events']).reversed.toList();
      return lista([
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
          child: Text('Lo que el nodo (Wings) ha hecho con tu servidor: encendidos, arranques, caídas, copias…', style: TextStyle(color: C.muted)),
        ),
        if (ev.isEmpty) vacio(LucideIcons.scrollText, 'Todavía no hay nada registrado.'),
        for (final e in ev)
          Box(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_kinds[e['kind']]?.$2 ?? LucideIcons.info, size: 18, color: e['level'] == 'ERROR' ? const Color(0xFFEF4444) : (e['level'] == 'WARN' ? C.amber : C.pink)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(_kinds[e['kind']]?.$1 ?? '${e['kind'] ?? 'Evento'}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                          const Spacer(),
                          Text(fecha(e['ts']), style: const TextStyle(color: C.muted, fontSize: 11.5)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text('${e['message']}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: C.text)),
                      if ((e['count'] ?? 1) is num && (e['count'] as num) > 1) Text('×${e['count']}', style: const TextStyle(color: C.muted, fontSize: 11.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ]);
    },
  );
}

/* ------------------------------------------------------------------ SFTP */

class SftpSeccion extends StatelessWidget {
  const SftpSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Acceso SFTP',
    load: (_) => Api.i.get('/servers/$id/sftp'),
    builder: (c, d, reload) {
      final s = mm(props(d)['sftp']);
      return lista([
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 4, 4, 10),
          child: Text('Con estos datos subes y editas archivos desde un programa de SFTP (FileZilla, VS Code…).', style: TextStyle(color: C.muted)),
        ),
        Dato('Servidor', '${s['host'] ?? ''}'),
        Dato('Puerto', '${s['port'] ?? ''}'),
        Dato('Usuario', '${s['username'] ?? ''}'),
        const SizedBox(height: 6),
        Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Contraseña', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                s['has_credentials'] == true
                    ? 'Ya tienes una contraseña${s['rotated_at'] != null ? ' (creada el ${fecha(s['rotated_at'])})' : ''}. Por seguridad no se vuelve a enseñar: si la has perdido, crea otra.'
                    : 'Todavía no tienes contraseña de SFTP. Créala y guárdala: solo se enseña una vez.',
                style: const TextStyle(color: C.muted, fontSize: 13),
              ),
              if (s['last_used_at'] != null) Text('Último uso: ${fecha(s['last_used_at'])}${s['last_used_ip'] != null ? ' desde ${s['last_used_ip']}' : ''}', style: const TextStyle(color: C.muted, fontSize: 12)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () async {
                      if (s['has_credentials'] == true && !await confirmar(c, '¿Crear otra contraseña?', 'La de ahora dejará de funcionar.', yes: 'Crear')) return;
                      if (!c.mounted) return;
                      final r = await act(c, () => Api.i.post('/servers/$id/sftp/rotate', {}));
                      final pw = mm(r?['flash'])['sftp_password'];
                      if (pw != null && c.mounted) {
                        await showDialog<void>(
                          context: c,
                          builder: (x) => AlertDialog(
                            backgroundColor: C.card,
                            title: const Text('Tu contraseña de SFTP'),
                            content: Column(mainAxisSize: MainAxisSize.min, children: [const Text('Guárdala ahora: no se vuelve a enseñar.', style: TextStyle(color: C.muted)), const SizedBox(height: 10), Dato('Contraseña', '$pw')]),
                            actions: [FilledButton(onPressed: () => Navigator.pop(x), child: const Text('Ya la tengo'))],
                          ),
                        );
                      }
                      reload();
                    },
                    icon: const Icon(LucideIcons.keyRound, size: 16),
                    label: Text(s['has_credentials'] == true ? 'Crear otra contraseña' : 'Crear contraseña'),
                  ),
                  if (s['has_credentials'] == true)
                    OutlinedButton.icon(
                      onPressed: () async {
                        if (!await confirmar(c, '¿Quitar el acceso SFTP?', 'La contraseña dejará de funcionar hasta que crees otra.', yes: 'Quitar', danger: true)) return;
                        if (!c.mounted) return;
                        await act(c, () => Api.i.delete('/servers/$id/sftp'));
                        reload();
                      },
                      icon: const Icon(LucideIcons.ban, size: 16),
                      label: const Text('Quitar acceso'),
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

/* ------------------------------------------------------------------ Bases de datos */

class BasesSeccion extends StatelessWidget {
  const BasesSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Bases de datos',
    load: (_) => Api.i.get('/servers/$id/databases'),
    fab: (c, reload) => FloatingActionButton.extended(
      onPressed: () async {
        final v = await pedir(c, 'Nueva base de datos', [('name', 'Nombre', 'por ejemplo: tienda')], yes: 'Crear', info: 'Letras, números, espacios, guiones y _.');
        if (v == null || !c.mounted) return;
        await act(c, () => Api.i.post('/servers/$id/databases', {'name': v['name']}));
        reload();
      },
      icon: const Icon(LucideIcons.plus),
      label: const Text('Nueva'),
    ),
    builder: (c, d, reload) {
      final p = props(d);
      final dbs = ll(p['databases']);
      return lista([
        if (p['phpMyAdminUrl'] != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(onPressed: () => openUrl(c, '${p['phpMyAdminUrl']}', external: true), icon: const Icon(LucideIcons.externalLink, size: 16), label: const Text('Abrir phpMyAdmin')),
          ),
        if (dbs.isEmpty) vacio(LucideIcons.database, 'No tienes bases de datos. Crea una con el botón «Nueva».'),
        for (final db in dbs)
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.database, size: 18, color: C.pink),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${db['name']}', style: const TextStyle(fontWeight: FontWeight.w800))),
                    PopupMenuButton<String>(
                      onSelected: (a) async {
                        if (a == 'rotate') {
                          if (!await confirmar(c, '¿Cambiar la contraseña?', 'Tendrás que ponerla nueva donde la uses.', yes: 'Cambiar')) return;
                          if (!c.mounted) return;
                          await act(c, () => Api.i.post('/servers/$id/databases/${db['id']}/rotate', {}));
                        } else {
                          if (!await confirmar(c, '¿Borrar la base de datos?', 'Se borra todo lo que tiene. No se puede deshacer.', yes: 'Borrar', danger: true)) return;
                          if (!c.mounted) return;
                          await act(c, () => Api.i.delete('/servers/$id/databases/${db['id']}'));
                        }
                        reload();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'rotate', child: Text('Cambiar la contraseña')),
                        PopupMenuItem(value: 'delete', child: Text('Borrar', style: TextStyle(color: Color(0xFFEF4444)))),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Dato('Servidor', '${db['host'] ?? ''}${db['port'] != null ? ':${db['port']}' : ''}'),
                Dato('Base de datos', '${db['name'] ?? ''}'),
                Dato('Usuario', '${db['user'] ?? ''}'),
                if (db['password'] != null) Dato('Contraseña', '${db['password']}', secret: true),
              ],
            ),
          ),
      ]);
    },
  );
}

/* ------------------------------------------------------------------ Copias de seguridad */

class CopiasSeccion extends StatelessWidget {
  const CopiasSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  Future<void> _descargar(BuildContext c, Map<String, dynamic> b) async {
    toast(c, 'Descargando la copia…');
    try {
      final r = await serverCall(c, () => Api.i.raw('/servers/$id/backups/${b['id']}/download'));
      if (r.statusCode >= 400) throw ApiError('No se pudo descargar la copia (${r.statusCode}).');
      final home = Platform.environment[Platform.isWindows ? 'USERPROFILE' : 'HOME'] ?? '';
      var dir = Directory('$home${Platform.pathSeparator}Downloads');
      if (Platform.isAndroid || Platform.isIOS || !await dir.exists()) dir = await Directory.systemTemp.createTemp('cinammon-copias');
      final name = '${'${b['name'] ?? 'copia'}'.replaceAll(RegExp(r'[^A-Za-z0-9_. -]'), '_')}.tar.gz';
      final f = File('${dir.path}${Platform.pathSeparator}$name');
      await f.writeAsBytes(r.bodyBytes);
      await OpenFilex.open(f.path);
    } on ApiError catch (e) {
      if (c.mounted) toast(c, e.message);
    } catch (_) {
      if (c.mounted) toast(c, 'No se pudo descargar la copia.');
    }
  }

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Copias de seguridad',
    load: (_) => Api.i.get('/servers/$id/backups'),
    fab: (c, reload) => FloatingActionButton.extended(
      onPressed: () async {
        final v = await pedir(c, 'Nueva copia', [('name', 'Nombre', 'por ejemplo: antes de actualizar'), ('ignored', 'Archivos que no copiar (opcional)', 'logs/*  cache/')], yes: 'Crear copia');
        if (v == null || !c.mounted) return;
        await act(c, () => Api.i.post('/servers/$id/backups', {'name': v['name']!.isEmpty ? 'Copia ${fecha(DateTime.now().toIso8601String())}' : v['name'], if (v['ignored']!.isNotEmpty) 'ignored_files': v['ignored']}));
        reload();
      },
      icon: const Icon(LucideIcons.plus),
      label: const Text('Nueva copia'),
    ),
    builder: (c, d, reload) {
      final p = props(d);
      final list = ll(p['backups']);
      final sch = mm(p['schedule']);
      return lista([
        if (list.isEmpty) vacio(LucideIcons.archive, 'Todavía no tienes copias. Crea una con «Nueva copia».'),
        for (final b in list)
          Box(
            child: Row(
              children: [
                Icon(b['is_locked'] == true ? LucideIcons.lock : LucideIcons.archive, size: 20, color: b['state'] == 'failed' ? const Color(0xFFEF4444) : C.pink),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${b['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(
                        b['state'] == 'failed'
                            ? 'Falló · ${fecha(b['created_at'])}'
                            : b['completed_at'] == null
                            ? 'En curso…'
                            : '${tam(b['size'] as num?)} · ${fecha(b['completed_at'])}${b['is_automatic'] == true ? ' · automática' : ''}',
                        style: const TextStyle(color: C.muted, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (a) async {
                    final bid = b['id'];
                    if (a == 'download') return _descargar(c, b);
                    if (a == 'lock') {
                      await act(c, () => Api.i.post('/servers/$id/backups/$bid/lock', {}));
                    } else if (a == 'restore') {
                      final borrar = await showDialog<bool>(
                        context: c,
                        builder: (x) => AlertDialog(
                          backgroundColor: C.card,
                          title: const Text('¿Restaurar esta copia?'),
                          content: const Text('El servidor se apagará mientras se restaura.\n\n¿Quieres borrar antes los archivos de ahora? Si no, los de la copia se ponen encima.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(x), child: const Text('Cancelar')),
                            OutlinedButton(onPressed: () => Navigator.pop(x, false), child: const Text('Poner encima')),
                            FilledButton(onPressed: () => Navigator.pop(x, true), child: const Text('Borrar y restaurar')),
                          ],
                        ),
                      );
                      if (borrar == null || !c.mounted) return;
                      await act(c, () => Api.i.post('/servers/$id/backups/$bid/restore', {'truncate': borrar}));
                    } else {
                      if (!await confirmar(c, '¿Borrar la copia?', 'No se puede deshacer.', yes: 'Borrar', danger: true)) return;
                      if (!c.mounted) return;
                      await act(c, () => Api.i.delete('/servers/$id/backups/$bid'));
                    }
                    reload();
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'download', child: Text('Descargar')),
                    const PopupMenuItem(value: 'restore', child: Text('Restaurar')),
                    PopupMenuItem(value: 'lock', child: Text(b['is_locked'] == true ? 'Desbloquear' : 'Bloquear (que no se borre)')),
                    if (b['is_locked'] != true) const PopupMenuItem(value: 'delete', child: Text('Borrar', style: TextStyle(color: Color(0xFFEF4444)))),
                  ],
                ),
              ],
            ),
          ),
        const SectionTitle('Copias automáticas'),
        _Programa(id: id, sch: sch, reload: reload),
      ]);
    },
  );
}

class _Programa extends StatefulWidget {
  const _Programa({required this.id, required this.sch, required this.reload});
  final int id;
  final Map<String, dynamic> sch;
  final Future<void> Function() reload;
  @override
  State<_Programa> createState() => _ProgramaState();
}

class _ProgramaState extends State<_Programa> {
  late bool on = widget.sch['enabled'] == true;
  late String time = '${widget.sch['time'] ?? '04:00'}';
  late Set<int> days = {for (final d in (widget.sch['days'] as List? ?? const [])) (d as num).toInt()};
  late int keep = (widget.sch['keep'] as num? ?? 3).toInt();
  static const _d = ['D', 'L', 'M', 'X', 'J', 'V', 'S'];

  @override
  Widget build(BuildContext context) => Box(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: on,
          onChanged: (v) => setState(() => on = v),
          title: const Text('Hacer copias solas', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(widget.sch['last_run_at'] != null ? 'Última: ${fecha(widget.sch['last_run_at'])}' : 'Los días y la hora que elijas.'),
        ),
        if (on) ...[
          const Text('Días (ninguno = todos los días)', style: TextStyle(color: C.muted, fontSize: 12.5)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              for (var i = 0; i < 7; i++)
                FilterChip(label: Text(_d[i]), selected: days.contains(i), onSelected: (v) => setState(() => v ? days.add(i) : days.remove(i))),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final p = time.split(':');
                  final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.tryParse(p[0]) ?? 4, minute: int.tryParse(p.last) ?? 0));
                  if (t != null) setState(() => time = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
                },
                icon: const Icon(LucideIcons.clock, size: 16),
                label: Text(time),
              ),
              const SizedBox(width: 12),
              const Text('Guardar'),
              const SizedBox(width: 6),
              DropdownButton<int>(value: keep, items: [for (var i = 1; i <= 10; i++) DropdownMenuItem(value: i, child: Text('$i'))], onChanged: (v) => setState(() => keep = v ?? keep)),
              const SizedBox(width: 6),
              const Text('copias'),
            ],
          ),
        ],
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () async {
            await act(context, () => Api.i.put('/servers/${widget.id}/backups-schedule', {'enabled': on, 'time': time, 'days': days.toList()..sort(), 'keep': keep}));
            widget.reload();
          },
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
}

/* ------------------------------------------------------------------ Red y puertos + quién puede conectarse */

class RedSeccion extends StatelessWidget {
  const RedSeccion({super.key, required this.server});
  final Map<String, dynamic> server;
  int get id => server['id'] as int;

  @override
  Widget build(BuildContext context) => Seccion(
    title: 'Red y puertos',
    load: (_) async {
      final r = await Future.wait([Api.i.get('/servers/$id/network'), Api.i.get('/servers/$id/acceso')]);
      return {'net': props(r[0]), 'acc': r[1]};
    },
    builder: (c, d, reload) {
      final net = mm(d['net']);
      final allocs = ll(net['allocations']);
      return lista([
        SectionTitle(
          'Puertos',
          trailing: TextButton.icon(
            onPressed: () async {
              await act(c, () => Api.i.post('/servers/$id/network', {}));
              reload();
            },
            icon: const Icon(LucideIcons.plus, size: 16),
            label: const Text('Añadir'),
          ),
        ),
        for (final a in allocs)
          Box(
            child: Row(
              children: [
                Icon(a['is_primary'] == true ? LucideIcons.star : LucideIcons.plug, size: 18, color: a['is_primary'] == true ? C.amber : C.pink),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${a['ip']}:${a['port']}', style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700)),
                      Text(a['is_primary'] == true ? 'Principal' : 'Adicional', style: const TextStyle(color: C.muted, fontSize: 12)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: '${a['ip']}:${a['port']}'));
                    toast(c, 'Dirección copiada');
                  },
                  icon: const Icon(LucideIcons.copy, size: 18),
                ),
                if (a['is_primary'] != true)
                  PopupMenuButton<String>(
                    onSelected: (x) async {
                      if (x == 'primary') {
                        await act(c, () => Api.i.post('/servers/$id/network/primary', {'allocation_id': a['id']}));
                      } else {
                        if (!await confirmar(c, '¿Quitar este puerto?', '${a['port']} dejará de llevar a tu servidor.', yes: 'Quitar', danger: true)) return;
                        if (!c.mounted) return;
                        await act(c, () => Api.i.delete('/servers/$id/network/${a['id']}'));
                      }
                      reload();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'primary', child: Text('Hacer principal')),
                      PopupMenuItem(value: 'delete', child: Text('Quitar', style: TextStyle(color: Color(0xFFEF4444)))),
                    ],
                  ),
              ],
            ),
          ),
        const SectionTitle('Quién puede conectarse'),
        _Acceso(id: id, d: mm(d['acc']), reload: reload),
      ]);
    },
  );
}

class _Acceso extends StatefulWidget {
  const _Acceso({required this.id, required this.d, required this.reload});
  final int id;
  final Map<String, dynamic> d;
  final Future<void> Function() reload;
  @override
  State<_Acceso> createState() => _AccesoState();
}

class _AccesoState extends State<_Acceso> {
  late bool on = widget.d['enabled'] == true;
  late List<Map<String, dynamic>> ips = ll(widget.d['ips']);

  Future<void> _save() async {
    final r = await act(context, () => Api.i.put('/servers/${widget.id}/acceso', {'enabled': on, 'ips': ips}), ok: on ? 'Guardado: solo entran esas IP.' : 'Guardado: puede entrar cualquiera.');
    if (r != null) widget.reload();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    if (d['supported'] == false) return Box(child: Text('${d['message'] ?? 'Este servidor no admite límite por IP.'}', style: const TextStyle(color: C.muted)));
    final canEdit = d['can_edit'] != false;
    return Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: on,
            onChanged: canEdit ? (v) => setState(() => on = v) : null,
            title: const Text('Solo dejar entrar a unas IP', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(on ? 'Solo las IP de la lista pueden conectarse.' : 'Ahora puede conectarse cualquiera.'),
          ),
          if (on) ...[
            for (var i = 0; i < ips.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(LucideIcons.monitor, size: 18),
                title: Text('${ips[i]['ip']}', style: const TextStyle(fontFamily: 'monospace')),
                subtitle: ips[i]['name'] != null && '${ips[i]['name']}'.isNotEmpty ? Text('${ips[i]['name']}') : null,
                trailing: canEdit ? IconButton(onPressed: () => setState(() => ips.removeAt(i)), icon: const Icon(LucideIcons.x, size: 18)) : null,
              ),
            if (canEdit)
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final v = await pedir(context, 'Añadir una IP', [('ip', 'IP', '83.45.120.7'), ('name', 'Nombre (opcional)', 'Casa de Leo')], yes: 'Añadir');
                      if (v != null && v['ip']!.isNotEmpty) setState(() => ips.add({'ip': v['ip'], 'name': v['name']}));
                    },
                    icon: const Icon(LucideIcons.plus, size: 16),
                    label: const Text('Añadir IP'),
                  ),
                  if (d['my_ip'] != null && !ips.any((x) => x['ip'] == d['my_ip']))
                    OutlinedButton(onPressed: () => setState(() => ips.add({'ip': d['my_ip'], 'name': 'Mi IP'})), child: Text('Añadir mi IP (${d['my_ip']})')),
                ],
              ),
            Text('Hasta ${d['max'] ?? 10} IP.', style: const TextStyle(color: C.muted, fontSize: 12)),
          ],
          if (canEdit) ...[const SizedBox(height: 8), FilledButton(onPressed: _save, child: const Text('Guardar'))],
        ],
      ),
    );
  }
}
