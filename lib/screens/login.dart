import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import 'alta.dart';
import '../i18n.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final pass = TextEditingController();
  final code = TextEditingController();
  String? challenge;
  String? error;
  bool busy = false;
  bool hide = true;

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (challenge == null) {
        final c = await Api.i.login(email.text.trim(), pass.text);
        if (c != null) {
          setState(() {
            challenge = c;
            busy = false;
          });
          return;
        }
      } else {
        await Api.i.twoFactor(challenge!, code.text.trim());
      }
      widget.onDone();
    } catch (e) {
      setState(() {
        error = e is ApiError ? e.message : 'Sin conexión. Revisa internet y prueba otra vez.';
        busy = false;
        if (e is ApiError && e.message.contains('caducado')) challenge = null;
      });
    }
  }

  String? userCode;
  Timer? poll;

  @override
  void dispose() {
    poll?.cancel();
    super.dispose();
  }

  /// Entrar con el navegador: sirve para cuentas de Discord sin contraseña.
  Future<void> browser() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final j = await Api.i.deviceStart();
      final device = j['device_code'] as String;
      setState(() {
        userCode = j['user_code'] as String;
        busy = false;
      });
      if (mounted) await openUrl(context, j['url'] as String, external: true);
      poll?.cancel();
      final until = DateTime.now().add(const Duration(minutes: 10));
      poll = Timer.periodic(const Duration(seconds: 3), (t) async {
        if (DateTime.now().isAfter(until)) {
          t.cancel();
          if (mounted)
            setState(() {
              userCode = null;
              error = 'El código ha caducado. Prueba otra vez.';
            });
          return;
        }
        try {
          if (await Api.i.devicePoll(device)) {
            t.cancel();
            widget.onDone();
          }
        } catch (e) {
          t.cancel();
          if (mounted)
            setState(() {
              userCode = null;
              error = '$e';
            });
        }
      });
    } catch (e) {
      setState(() {
        error = e is ApiError ? e.message : 'Sin conexión. Revisa internet y prueba otra vez.';
        busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (userCode != null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.externalLink, size: 52, color: C.pink),
                  const SizedBox(height: 16),
                  const Text('Confirma en el navegador', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  const Text(
                    'Inicia sesión como siempre (también con Discord) y comprueba que sale este código:',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: C.muted),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                    decoration: BoxDecoration(
                      color: C.pink.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: C.pink.withValues(alpha: .6)),
                    ),
                    child: Text(
                      userCode!,
                      style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 4, fontFamily: 'monospace'),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 10),
                      Text('Esperando a que confirmes…', style: TextStyle(color: C.muted)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  TextButton(onPressed: () => {poll?.cancel(), setState(() => userCode = null)}, child: const Text('Cancelar')),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(center: Alignment(0, -.6), radius: 1.1, colors: [Color.alphaBlend(C.pink.withValues(alpha: .25), C.bg), C.bg]),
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
                      const SeasonLogo(height: 84),
                      const SizedBox(height: 26),
                      Text(
                        challenge == null ? 'Entra en tu cuenta' : 'Verificación en dos pasos',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        challenge == null ? 'Usa el mismo correo y contraseña que en cinammon.net.' : 'Escribe el código de 6 cifras de tu app de autenticación o un código de recuperación.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: C.muted),
                      ),
                      const SizedBox(height: 22),
                      if (challenge == null) ...[
                        TextField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(labelText: tr('Correo'), prefixIcon: Icon(LucideIcons.mail)),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: pass,
                          obscureText: hide,
                          autofillHints: const [AutofillHints.password],
                          onSubmitted: (_) => busy ? null : submit(),
                          decoration: InputDecoration(
                            labelText: tr('Contraseña'),
                            prefixIcon: const Icon(LucideIcons.lock),
                            suffixIcon: IconButton(icon: Icon(hide ? LucideIcons.eye : LucideIcons.eyeOff), onPressed: () => setState(() => hide = !hide)),
                          ),
                        ),
                      ] else
                        TextField(
                          controller: code,
                          autofocus: true,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 22, letterSpacing: 6, fontWeight: FontWeight.w700),
                          onSubmitted: (_) => busy ? null : submit(),
                          decoration: InputDecoration(hintText: tr('000000')),
                        ),
                      if (error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: const Color(0x33EF4444), borderRadius: BorderRadius.circular(12)),
                          child: Text(error!, style: const TextStyle(color: Color(0xFFFCA5A5))),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: busy ? null : submit,
                        child: busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) : Text(challenge == null ? 'Entrar' : 'Comprobar'),
                      ),
                      const SizedBox(height: 10),
                      if (challenge != null)
                        TextButton(onPressed: () => setState(() => challenge = null), child: const Text('Volver'))
                      else ...[
                        OutlinedButton.icon(onPressed: busy ? null : browser, icon: const Icon(LucideIcons.externalLink), label: const Text('Entrar con el navegador (Discord)')),
                        const SizedBox(height: 4),
                        // Sin salir de la app (1.5.0): con un código al correo
                        TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecuperarScreen(onDone: widget.onDone, email: email.text.trim()))),
                          child: const Text('¿Has olvidado la contraseña?'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RegistroScreen(onDone: widget.onDone))),
                          child: const Text('Crear una cuenta gratis'),
                        ),
                      ],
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
}
