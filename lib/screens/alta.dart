import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import '../i18n.dart';

/// Crear una cuenta y recuperar la contraseña sin salir de la app (1.5.0, 2026-12-17).
/// En vez de la comprobación anti-robots de la web, llega un código de 6 cifras al correo
/// (API /api/app/v1/registro y /recuperar, AppRegistroController en el panel).

String _err(Object e) => e is ApiError ? e.message : 'Sin conexión. Revisa internet y prueba otra vez.';

/// Fondo y caja centrada como la pantalla de entrar.
class _Marco extends StatelessWidget {
  const _Marco({required this.title, required this.sub, required this.children, this.icon});
  final String title, sub;
  final IconData? icon;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(backgroundColor: Colors.transparent, shape: const Border()),
    extendBodyBehindAppBar: true,
    body: Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(center: const Alignment(0, -.6), radius: 1.1, colors: [Color.alphaBlend(C.pink.withValues(alpha: .25), C.bg), C.bg]),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (icon != null) Center(child: IconTile(icon!, size: 64)) else const SeasonLogo(height: 70),
                    const SizedBox(height: 22),
                    Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: C.muted, height: 1.4)),
                    const SizedBox(height: 22),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Error extends StatelessWidget {
  const _Error(this.text);
  final String? text;
  @override
  Widget build(BuildContext context) => text == null
      ? const SizedBox.shrink()
      : Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0x33EF4444), borderRadius: BorderRadius.circular(12)),
          child: Text(text!, style: const TextStyle(color: Color(0xFFFCA5A5))),
        );
}

Widget _boton(String label, bool busy, VoidCallback? onTap) => FilledButton(
  onPressed: busy ? null : onTap,
  child: busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) : Text(label),
);

/// Casilla del código de 6 cifras.
class _CodigoField extends StatelessWidget {
  const _CodigoField({required this.controller, required this.onSubmit, this.digits = true});
  final TextEditingController controller;
  final VoidCallback onSubmit;
  final bool digits; // los códigos de recuperación de la 2FA llevan letras
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: true,
    keyboardType: digits ? TextInputType.number : TextInputType.text,
    autofillHints: const [AutofillHints.oneTimeCode],
    textAlign: TextAlign.center,
    maxLength: digits ? 7 : 32,
    style: const TextStyle(fontSize: 26, letterSpacing: 8, fontWeight: FontWeight.w800),
    onSubmitted: (_) => onSubmit(),
    decoration: InputDecoration(hintText: tr('000000'), counterText: ''),
  );
}

/// Contraseña con el ojo para verla.
class _Clave extends StatefulWidget {
  const _Clave({required this.controller, required this.label, this.onSubmit});
  final TextEditingController controller;
  final String label;
  final VoidCallback? onSubmit;
  @override
  State<_Clave> createState() => _ClaveState();
}

class _ClaveState extends State<_Clave> {
  bool hide = true;
  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.controller,
    obscureText: hide,
    autofillHints: const [AutofillHints.newPassword],
    onSubmitted: widget.onSubmit == null ? null : (_) => widget.onSubmit!(),
    decoration: InputDecoration(
      labelText: widget.label,
      prefixIcon: const Icon(LucideIcons.lock),
      suffixIcon: IconButton(icon: Icon(hide ? LucideIcons.eye : LucideIcons.eyeOff), onPressed: () => setState(() => hide = !hide)),
    ),
  );
}

/* ------------------------------------------------------------------ crear cuenta */

class RegistroScreen extends StatefulWidget {
  const RegistroScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final pass = TextEditingController();
  final pass2 = TextEditingController();
  final code = TextEditingController();
  bool privado = false, terms = false, busy = false;
  String? error, sentTo;

  @override
  void dispose() {
    for (final c in [name, email, pass, pass2, code]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> pedirCodigo() async {
    if (!terms) {
      setState(() => error = 'Tienes que aceptar los términos y la privacidad.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final j = await Api.i.post('/registro/codigo', {
        'name': name.text.trim(),
        'email': email.text.trim(),
        'password': pass.text,
        'password_confirmation': pass2.text,
        'private_profile': privado,
        'terms': terms,
      });
      setState(() {
        sentTo = '${j['email']}';
        code.clear();
      });
    } catch (e) {
      setState(() => error = _err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> crear() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final j = await Api.i.post('/registro', {'email': sentTo, 'code': code.text.trim(), 'device': Api.i.device});
      await Api.i.session(j);
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
      widget.onDone();
    } catch (e) {
      setState(() {
        error = _err(e);
        busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (sentTo != null) {
      return _Marco(
        icon: LucideIcons.mailCheck,
        title: 'Mira tu correo',
        sub: 'Te hemos mandado un código de 6 cifras a $sentTo. Escríbelo aquí para crear la cuenta. Si no llega en un minuto, mira en spam.',
        children: [
          _CodigoField(controller: code, onSubmit: () => busy ? null : crear()),
          _Error(error),
          const SizedBox(height: 18),
          _boton('Crear mi cuenta', busy, crear),
          const SizedBox(height: 10),
          TextButton(onPressed: busy ? null : pedirCodigo, child: const Text('Mandar otro código')),
          TextButton(onPressed: busy ? null : () => setState(() {
            sentTo = null;
            error = null;
          }), child: const Text('Cambiar el correo')),
        ],
      );
    }
    return _Marco(
      title: 'Crea tu cuenta gratis',
      sub: 'La misma cuenta sirve para la app, el panel, la tienda y Discord.',
      children: [
        TextField(
          controller: name,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.username],
          decoration: InputDecoration(labelText: tr('Nombre de usuario'), prefixIcon: Icon(LucideIcons.user)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          decoration: InputDecoration(labelText: tr('Correo'), prefixIcon: Icon(LucideIcons.mail)),
        ),
        const SizedBox(height: 12),
        _Clave(controller: pass, label: 'Contraseña'),
        const SizedBox(height: 12),
        _Clave(controller: pass2, label: 'Repite la contraseña', onSubmit: () => busy ? null : pedirCodigo()),
        const SizedBox(height: 6),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text('Mínimo 4 letras, aunque mejor si es larga y mezcla letras y números.', style: TextStyle(color: C.muted, fontSize: 12.5)),
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          value: privado,
          onChanged: (v) => setState(() => privado = v),
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: const Text('Ocultar mi información', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
          subtitle: const Text('Tu nombre y tu Discord no salen en los avisos públicos.', style: TextStyle(color: C.muted, fontSize: 12.5)),
        ),
        CheckboxListTile(
          value: terms,
          onChanged: (v) => setState(() => terms = v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          title: Wrap(children: [
            const Text('Acepto los ', style: TextStyle(fontSize: 14)),
            InkWell(
              onTap: () => openUrl(context, 'https://legal.cinammon.net/terminos', external: true),
              child: Text('términos', style: TextStyle(fontSize: 14, color: C.pink, decoration: TextDecoration.underline, decorationColor: C.pink)),
            ),
            const Text(' y la ', style: TextStyle(fontSize: 14)),
            InkWell(
              onTap: () => openUrl(context, 'https://legal.cinammon.net/privacidad', external: true),
              child: Text('privacidad', style: TextStyle(fontSize: 14, color: C.pink, decoration: TextDecoration.underline, decorationColor: C.pink)),
            ),
          ]),
        ),
        _Error(error),
        const SizedBox(height: 16),
        _boton('Seguir', busy, pedirCodigo),
        const SizedBox(height: 8),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Ya tengo cuenta: entrar')),
      ],
    );
  }
}

/* ------------------------------------------------------------------ recuperar la contraseña */

class RecuperarScreen extends StatefulWidget {
  const RecuperarScreen({super.key, required this.onDone, this.email = ''});
  final VoidCallback onDone;
  final String email;
  @override
  State<RecuperarScreen> createState() => _RecuperarScreenState();
}

class _RecuperarScreenState extends State<RecuperarScreen> {
  late final email = TextEditingController(text: widget.email);
  final code = TextEditingController();
  final pass = TextEditingController();
  final pass2 = TextEditingController();
  final twofa = TextEditingController();
  int paso = 0; // 0 correo · 1 código · 2 contraseña nueva · 3 verificación en dos pasos
  bool busy = false;
  String? error, aviso, challenge;

  @override
  void dispose() {
    for (final c in [email, code, pass, pass2, twofa]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await f();
    } catch (e) {
      if (mounted) setState(() => error = _err(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pedir() => _run(() async {
    final j = await Api.i.post('/recuperar/codigo', {'email': email.text.trim()});
    setState(() {
      aviso = '${j['message'] ?? ''}';
      code.clear();
      paso = 1;
    });
  });

  Future<void> comprobar() => _run(() async {
    await Api.i.post('/recuperar/comprobar', {'email': email.text.trim(), 'code': code.text.trim()});
    setState(() => paso = 2);
  });

  Future<void> cambiar() => _run(() async {
    final j = await Api.i.post('/recuperar', {
      'email': email.text.trim(),
      'code': code.text.trim(),
      'password': pass.text,
      'password_confirmation': pass2.text,
      'device': Api.i.device,
    });
    final c = await Api.i.session(j);
    if (c != null) {
      setState(() {
        challenge = c;
        paso = 3;
      });
      return;
    }
    _listo();
  });

  Future<void> dosPasos() => _run(() async {
    await Api.i.twoFactor(challenge!, twofa.text.trim());
    _listo();
  });

  void _listo() {
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    toast(context, 'Contraseña cambiada. Ya has entrado.');
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) => switch (paso) {
    0 => _Marco(
      icon: LucideIcons.keyRound,
      title: 'Recupera tu contraseña',
      sub: 'Escribe el correo de tu cuenta y te mandamos un código para elegir una contraseña nueva.',
      children: [
        TextField(
          controller: email,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          onSubmitted: (_) => busy ? null : pedir(),
          decoration: InputDecoration(labelText: tr('Correo'), prefixIcon: Icon(LucideIcons.mail)),
        ),
        _Error(error),
        const SizedBox(height: 18),
        _boton('Mandar el código', busy, pedir),
        const SizedBox(height: 8),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Volver a entrar')),
      ],
    ),
    1 => _Marco(
      icon: LucideIcons.mailCheck,
      title: 'Escribe el código',
      sub: aviso ?? 'Si hay una cuenta con ese correo, te llegará un código.',
      children: [
        _CodigoField(controller: code, onSubmit: () => busy ? null : comprobar()),
        _Error(error),
        const SizedBox(height: 18),
        _boton('Seguir', busy, comprobar),
        const SizedBox(height: 8),
        TextButton(onPressed: busy ? null : pedir, child: const Text('Mandar otro código')),
        TextButton(onPressed: busy ? null : () => setState(() {
          paso = 0;
          error = null;
        }), child: const Text('Cambiar el correo')),
      ],
    ),
    2 => _Marco(
      icon: LucideIcons.lockKeyhole,
      title: 'Contraseña nueva',
      sub: 'Elige la contraseña con la que entrarás a partir de ahora en la app y en las webs.',
      children: [
        _Clave(controller: pass, label: 'Contraseña nueva'),
        const SizedBox(height: 12),
        _Clave(controller: pass2, label: 'Repítela', onSubmit: () => busy ? null : cambiar()),
        const SizedBox(height: 6),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text('Mínimo 4 letras, aunque mejor si es larga.', style: TextStyle(color: C.muted, fontSize: 12.5)),
        ),
        _Error(error),
        const SizedBox(height: 18),
        _boton('Cambiar y entrar', busy, cambiar),
      ],
    ),
    _ => _Marco(
      icon: LucideIcons.shieldCheck,
      title: 'Verificación en dos pasos',
      sub: 'Tu contraseña ya está cambiada. Para entrar, escribe el código de tu app de autenticación o un código de recuperación.',
      children: [
        _CodigoField(controller: twofa, digits: false, onSubmit: () => busy ? null : dosPasos()),
        _Error(error),
        const SizedBox(height: 18),
        _boton('Entrar', busy, dosPasos),
      ],
    ),
  };
}
