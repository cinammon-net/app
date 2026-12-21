import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:qr_flutter/qr_flutter.dart';

import '../api.dart';
import '../ui.dart';
import 'pagar.dart' show fechaCorta;
import '../i18n.dart';
import '../nieve.dart';

/// Ajustes de la cuenta con pantallas propias (1.1.3): perfil, seguridad, Discord y carnet.
/// Las mismas reglas que panel.cinammon.net/settings (nombre permitido, correo único, contraseña segura…).

Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : {};
List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : [];

Color _hex(String? h, [Color def = const Color(0xFFEC4899)]) {
  final v = int.tryParse((h ?? '').replaceAll('#', ''), radix: 16);
  return v == null ? def : Color(0xFF000000 | v);
}

Future<bool> _hacer(BuildContext context, Future<Map<String, dynamic>> Function() f) async {
  try {
    final r = await f();
    if (context.mounted) toast(context, '${r['message'] ?? 'Guardado.'}');
    return true;
  } on ApiError catch (e) {
    if (context.mounted) toast(context, e.message);
  } catch (_) {
    if (context.mounted) toast(context, 'Sin conexión. Prueba otra vez.');
  }
  return false;
}

/* ================================================================== perfil */

class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Perfil', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/cuenta'),
      builder: (context, d, reload) => _Perfil(d: d, reload: reload),
    ),
  );
}

class _Perfil extends StatefulWidget {
  const _Perfil({required this.d, required this.reload});
  final Map<String, dynamic> d;
  final Future<void> Function() reload;
  @override
  State<_Perfil> createState() => _PerfilState();
}

class _PerfilState extends State<_Perfil> {
  late final name = TextEditingController(text: '${widget.d['name']}');
  late final email = TextEditingController(text: '${widget.d['email']}');
  late int? day = (widget.d['birthday'] as Map?)?['day'] as int?;
  late int? month = (widget.d['birthday'] as Map?)?['month'] as int?;
  late bool public = (widget.d['birthday'] as Map?)?['public'] != false;
  bool busy = false;

  static const meses = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];

  Future<void> run(Future<Map<String, dynamic>> Function() f) async {
    setState(() => busy = true);
    if (await _hacer(context, f)) await widget.reload();
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final b = _m(d['birthday']);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Center(
          child: Column(
            children: [
              Avatar(url: d['avatar'] as String?, name: '${d['name']}', size: 96),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () async {
                            final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 800);
                            if (x != null) await run(() => Api.i.multipart('/cuenta/foto', {}, fileField: 'avatar', files: [File(x.path)]));
                          },
                    icon: const Icon(LucideIcons.camera, size: 18),
                    label: const Text('Cambiar foto'),
                  ),
                  if (d['own_avatar'] == true) TextButton(onPressed: busy ? null : () => run(() => Api.i.delete('/cuenta/foto')), child: const Text('Quitar')),
                ],
              ),
              const SizedBox(height: 4),
              Text('Cuenta nº ${d['id']} · desde el ${fechaCorta('${d['created_at']}')}', style: const TextStyle(color: C.muted, fontSize: 12)),
            ],
          ),
        ),
        const SectionTitle('Tus datos'),
        TextField(
          controller: name,
          maxLength: 255,
          decoration: InputDecoration(labelText: tr('Nombre')),
        ),
        TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(labelText: tr('Correo')),
        ),
        if (d['email_verified'] != true)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('Tu correo aún no está verificado.', style: TextStyle(color: C.amber, fontSize: 12)),
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy
              ? null
              : () async {
                  if (email.text.trim().toLowerCase() != '${d['email']}'.toLowerCase()) {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('¿Cambiar el correo?'),
                        content: Text('A partir de ahora entrarás con ${email.text.trim().toLowerCase()} y te llegarán ahí los avisos.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
                          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cambiar')),
                        ],
                      ),
                    );
                    if (ok != true) return;
                  }
                  await run(() => Api.i.post('/cuenta/perfil', {'name': name.text.trim(), 'email': email.text.trim().toLowerCase()}));
                },
          child: const Text('Guardar'),
        ),
        const SectionTitle('Cumpleaños'),
        Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ese día te llega un regalo de Cinammon.', style: TextStyle(color: C.muted)),
              if (b['days_until'] != null && day != null) Text('Faltan ${b['days_until']} días.', style: const TextStyle(color: C.muted, fontSize: 12)),
              const SizedBox(height: 10),
              Row(
                children: [
                  SizedBox(
                    width: 90,
                    child: DropdownButtonFormField<int>(
                      initialValue: day,
                      decoration: InputDecoration(labelText: tr('Día'), isDense: true),
                      items: [for (var i = 1; i <= 31; i++) DropdownMenuItem(value: i, child: Text('$i'))],
                      onChanged: (v) => setState(() => day = v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: month,
                      decoration: InputDecoration(labelText: tr('Mes'), isDense: true),
                      items: [for (var i = 1; i <= 12; i++) DropdownMenuItem(value: i, child: Text(meses[i - 1]))],
                      onChanged: (v) => setState(() => month = v),
                    ),
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: public,
                onChanged: (v) => setState(() => public = v),
                title: const Text('Que se vea en Discord y en tu perfil', style: TextStyle(fontSize: 14)),
              ),
              Row(
                children: [
                  FilledButton.tonal(
                    onPressed: busy || day == null || month == null ? null : () => run(() => Api.i.post('/cuenta/cumple', {'day': day, 'month': month, 'public': public})),
                    child: const Text('Guardar cumpleaños'),
                  ),
                  if (b['day'] != null) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () async {
                              setState(() => day = month = null);
                              await run(() => Api.i.post('/cuenta/cumple', {'day': null, 'month': null, 'public': public}));
                            },
                      child: const Text('Borrar'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/* ================================================================== seguridad */

class SeguridadScreen extends StatelessWidget {
  const SeguridadScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Contraseña y seguridad', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/cuenta'),
      builder: (context, d, reload) => _Seguridad(d: d, reload: reload),
    ),
  );
}

class _Seguridad extends StatefulWidget {
  const _Seguridad({required this.d, required this.reload});
  final Map<String, dynamic> d;
  final Future<void> Function() reload;
  @override
  State<_Seguridad> createState() => _SeguridadState();
}

class _SeguridadState extends State<_Seguridad> {
  final actual = TextEditingController(), nueva = TextEditingController(), repite = TextEditingController(), codigo = TextEditingController();
  Map<String, dynamic>? setup;
  List<String>? recovery;
  bool busy = false, ver = false;

  @override
  Widget build(BuildContext context) {
    final on = widget.d['two_factor'] == true;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        const SectionTitle('Cambiar la contraseña'),
        TextField(
          controller: actual,
          obscureText: !ver,
          decoration: InputDecoration(labelText: tr('Contraseña actual')),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: nueva,
          obscureText: !ver,
          decoration: InputDecoration(labelText: tr('Contraseña nueva'), helperText: tr('Al menos 8 letras.')),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: repite,
          obscureText: !ver,
          decoration: InputDecoration(labelText: tr('Repite la nueva')),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: ver,
          onChanged: (v) => setState(() => ver = v ?? false),
          title: const Text('Ver las contraseñas'),
        ),
        Row(
          children: [
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (nueva.text != repite.text) {
                        toast(context, 'Las dos contraseñas nuevas no coinciden.');
                        return;
                      }
                      setState(() => busy = true);
                      if (await _hacer(context, () => Api.i.post('/cuenta/contrasena', {'current_password': actual.text, 'password': nueva.text, 'password_confirmation': repite.text}))) {
                        actual.clear();
                        nueva.clear();
                        repite.clear();
                      }
                      if (mounted) setState(() => busy = false);
                    },
              child: const Text('Cambiar'),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: TextButton(onPressed: busy ? null : () => _hacer(context, () => Api.i.post('/cuenta/contrasena/enlace', {})), child: const Text('¿No la recuerdas? Te mando un enlace')),
            ),
          ],
        ),
        const SectionTitle('Verificación en dos pasos'),
        if (recovery != null)
          Box(
            color: C.tint,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Activada. Guarda estos códigos', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Cada uno sirve una vez para entrar si pierdes el móvil. No los volverás a ver.', style: TextStyle(color: C.muted, fontSize: 13)),
                const SizedBox(height: 10),
                SelectableText(
                  recovery!.join('\n'),
                  style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, height: 1.5),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: recovery!.join('\n')));
                    toast(context, 'Códigos copiados.');
                  },
                  icon: const Icon(LucideIcons.copy, size: 18),
                  label: const Text('Copiar'),
                ),
              ],
            ),
          )
        else if (on)
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(LucideIcons.shieldCheck, color: C.green),
                    SizedBox(width: 10),
                    Text('Activada', style: TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 6),
                const Text('Al entrar te pedimos el código de tu aplicación de códigos.', style: TextStyle(color: C.muted)),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final pass = TextEditingController();
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: const Text('Quitar la verificación en dos pasos'),
                              content: TextField(
                                controller: pass,
                                obscureText: true,
                                autofocus: true,
                                decoration: InputDecoration(labelText: tr('Tu contraseña')),
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
                                FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Quitar')),
                              ],
                            ),
                          );
                          if (ok != true || !context.mounted) return;
                          if (await _hacer(context, () => Api.i.post('/cuenta/dos-pasos/quitar', {'password': pass.text}))) await widget.reload();
                        },
                  child: const Text('Quitar'),
                ),
              ],
            ),
          )
        else if (setup == null)
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Protege tu cuenta: además de la contraseña, al entrar te pediremos un código de 6 números de una aplicación de códigos del móvil.', style: TextStyle(color: C.muted)),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () async {
                          setState(() => busy = true);
                          try {
                            final j = await Api.i.post('/cuenta/dos-pasos', {});
                            setState(() => setup = j);
                          } on ApiError catch (e) {
                            if (context.mounted) toast(context, e.message);
                          }
                          if (mounted) setState(() => busy = false);
                        },
                  icon: const Icon(LucideIcons.shield),
                  label: const Text('Activar'),
                ),
              ],
            ),
          )
        else
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('1. Escanea el código con tu aplicación de códigos', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(10),
                    child: QrImageView(data: '${setup!['otpauth_url']}', size: 190),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('O escribe esta clave a mano:', style: TextStyle(color: C.muted, fontSize: 13)),
                Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        '${setup!['secret']}',
                        style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800, letterSpacing: 1.5),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: '${setup!['secret']}'));
                        toast(context, 'Clave copiada.');
                      },
                      icon: const Icon(LucideIcons.copy, size: 18),
                    ),
                  ],
                ),
                if (Platform.isAndroid || Platform.isIOS)
                  TextButton.icon(
                    onPressed: () => openUrl(context, '${setup!['otpauth_url']}', external: true),
                    icon: const Icon(LucideIcons.externalLink, size: 16),
                    label: const Text('Abrir en la aplicación de códigos'),
                  ),
                const SizedBox(height: 12),
                const Text('2. Escribe el código de 6 números que te da', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                TextField(
                  controller: codigo,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: InputDecoration(labelText: tr('Código')),
                ),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () async {
                          setState(() => busy = true);
                          try {
                            final j = await Api.i.post('/cuenta/dos-pasos/confirmar', {'code': codigo.text.trim()});
                            setState(() => recovery = ((j['recovery_codes'] as List?) ?? []).map((e) => '$e').toList());
                            if (context.mounted) toast(context, '${j['message']}');
                          } on ApiError catch (e) {
                            if (context.mounted) toast(context, e.message);
                          }
                          if (mounted) setState(() => busy = false);
                        },
                  child: const Text('Confirmar'),
                ),
              ],
            ),
          ),
        const SectionTitle('Cuentas con las que entras'),
        Box(
          child: Column(
            children: [
              for (final c in _l(widget.d['connections']))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Icon(c['linked'] == true ? LucideIcons.link : LucideIcons.unlink, color: c['linked'] == true ? C.green : C.muted, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('${c['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      Text(c['linked'] == true ? 'Vinculada' : 'Sin vincular', style: const TextStyle(color: C.muted, fontSize: 12)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/* ================================================================== discord */

class DiscordScreen extends StatefulWidget {
  const DiscordScreen({super.key});
  @override
  State<DiscordScreen> createState() => _DiscordScreenState();
}

class _DiscordScreenState extends State<DiscordScreen> {
  String? code;
  bool busy = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Discord', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/cuenta'),
      builder: (context, d, reload) {
        final linked = _m(d['discord'])['linked'] == true;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Box(
              color: C.tint,
              child: Row(
                children: [
                  Icon(linked ? LucideIcons.circleCheck : LucideIcons.messageCircle, color: linked ? C.green : C.pink, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(linked ? 'Tu Discord está vinculado' : 'Vincula tu Discord', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                        Text(
                          linked ? 'Las cinetas, los rangos y los avisos van a tu cuenta.' : 'Así las cinetas, los rangos y los avisos de Discord van a esta cuenta.',
                          style: const TextStyle(color: C.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SectionTitle(linked ? 'Añadir otra cuenta de Discord' : 'Cómo vincularlo'),
            Box(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('1. Pide un código aquí (vale 15 minutos).', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Text('2. En el Discord de Cinammon escribe /vincular y pega el código.', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  if (code != null)
                    Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            code!,
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 4, fontFamily: 'monospace'),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: code!));
                            toast(context, 'Código copiado.');
                          },
                          icon: const Icon(LucideIcons.copy),
                        ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: busy
                            ? null
                            : () async {
                                setState(() => busy = true);
                                try {
                                  final j = await Api.i.post('/cuenta/discord-codigo', {});
                                  setState(() => code = '${j['code']}');
                                } on ApiError catch (e) {
                                  if (context.mounted) toast(context, e.message);
                                }
                                if (mounted) setState(() => busy = false);
                              },
                        icon: const Icon(LucideIcons.keyRound),
                        label: Text(code == null ? 'Pedir código' : 'Otro código'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => openUrl(context, 'https://discord.cinammon.net', external: true),
                        icon: const Icon(LucideIcons.externalLink),
                        label: const Text('Abrir Discord'),
                      ),
                      if (code != null) TextButton(onPressed: reload, child: const Text('Ya lo he hecho')),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

/* ================================================================== carnet */

class CarnetScreen extends StatelessWidget {
  const CarnetScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mi carnet', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/cuenta'),
      builder: (context, d, reload) {
        final c = _m(d['carnet']);
        final roles = (d['roles'] as List? ?? []).map((e) => '$e').toList();
        final booster = c['booster'] == null ? null : _m(c['booster']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: _Tarjeta(
                  banner: c['banner'] as String?,
                  color: C.pink,
                  child: Row(
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Avatar(url: c['avatar'] as String?, name: '${d['name']}', size: 76),
                          if (c['deco'] != null) Image.network('${c['deco']}', width: 92, height: 92, errorBuilder: (_, _, _) => const SizedBox()),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'CARNET CINAMMON',
                              style: TextStyle(fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w800, color: Colors.white70),
                            ),
                            Text(
                              '${d['name']}',
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
                            ),
                            Text('Nº ${'${c['number']}'.padLeft(4, '0')} · desde el ${fechaCorta('${d['created_at']}')}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (roles.isNotEmpty) ...[
              const SectionTitle('Rangos'),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final r in roles)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: C.pink.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: C.pink.withValues(alpha: .35)),
                      ),
                      child: Text(r, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
            ],
            if (booster != null) ...[
              const SectionTitle('Carnet de booster'),
              _Tarjeta(
                color: const Color(0xFFF47FFF),
                child: Row(
                  children: [
                    const Icon(LucideIcons.gem, color: Colors.white, size: 36),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Booster ${booster['number'] ?? ''}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                          ),
                          Text('${booster['status'] ?? ''} · ${booster['days'] ?? 0} días · ${booster['boosts'] ?? 0} mejoras', style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            for (final p in _l(c['partners'])) ...[
              const SectionTitle('Carnet de partner'),
              _Tarjeta(
                banner: p['banner'] as String?,
                color: _hex(p['color'] as String?),
                child: Row(
                  children: [
                    Avatar(url: p['avatar'] as String?, name: '${p['name']}', size: 60),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${p['name']}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                          ),
                          Text('${p['number'] ?? ''} · nivel ${p['level'] ?? ''}', style: const TextStyle(color: Colors.white70)),
                          if (p['since'] != null) Text('Partner desde el ${fechaCorta('${p['since']}')}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ],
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
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.child, required this.color, this.banner});
  final Widget child;
  final Color color;
  final String? banner;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [color, Color.alphaBlend(Colors.black.withValues(alpha: .55), color)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            ),
          ),
        ),
        if (banner != null)
          Positioned.fill(
            child: Opacity(
              opacity: .35,
              child: Image.network(banner!, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox()),
            ),
          ),
        if (banner != null) const Positioned.fill(child: NieveBanner()),
        Padding(padding: const EdgeInsets.all(18), child: child),
      ],
    ),
  );
}
