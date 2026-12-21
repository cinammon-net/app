import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../nombres.dart';
import '../ui.dart';
import 'ayuda.dart';
import '../update.dart';
import '../web.dart';
import 'ajustes.dart';
import 'herramientas.dart';
import 'pagar.dart';
import '../i18n.dart';
import '../nieve.dart';

/// Cuenta: perfil, insignias, carnet, ajustes y cerrar sesión.
class CuentaScreen extends StatelessWidget {
  const CuentaScreen({super.key, required this.onLogout});
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Cuenta', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    body: Loader<Map<String, dynamic>>(
      load: () => Api.i.get('/me'),
      builder: (context, d, reload) {
        final u = d['user'] as Map<String, dynamic>;
        final roles = (u['roles'] as List? ?? []).cast<String>();
        final store = d['store'] as Map<String, dynamic>?;
        final ref = store?['referral'] as Map<String, dynamic>?;
        Future<void> ir(Widget w) async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
          await reload();
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Box(
              child: Column(
                children: [
                  Avatar(url: u['avatar'] as String?, name: '${u['name']}', size: 84),
                  const SizedBox(height: 10),
                  Nombre('${u['name']}', foto: u['avatar'], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                  Text('${u['email']}', style: const TextStyle(color: C.muted)),
                  const SizedBox(height: 4),
                  Text('Cuenta nº ${u['id']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                  if (roles.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final r in roles.take(8))
                          Nevado(
                            radio: 99,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: C.pink.withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: C.pink.withValues(alpha: .35)),
                              ),
                              child: Text(r, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (ref != null) ...[
              const SectionTitle('Invita y gana cinetas'),
              Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Has invitado a ${ref['invited'] ?? 0} personas (${ref['active'] ?? 0} activas).', style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    SelectableText('${ref['url'] ?? ''}', style: const TextStyle(color: C.cyan)),
                  ],
                ),
              ),
            ],
            SectionTitle('Cinammon'),
            _Item(
              icon: LucideIcons.layoutGrid,
              label: 'Todas las webs de Cinammon',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WebsScreen())),
            ),
            const SectionTitle('Tu cuenta'),
            _Item(icon: LucideIcons.idCard, label: 'Mi carnet', onTap: () => ir(const CarnetScreen())),
            _Item(icon: LucideIcons.userPen, label: 'Perfil: nombre, correo, foto y cumpleaños', onTap: () => ir(const PerfilScreen())),
            _Item(icon: LucideIcons.receiptText, label: 'Mis compras: facturas y renovaciones', onTap: () => ir(const ComprasScreen())),
            _Item(
              icon: u['two_factor'] == true ? LucideIcons.shieldCheck : LucideIcons.shield,
              label: u['two_factor'] == true ? 'Contraseña y seguridad' : 'Contraseña y seguridad · activa la verificación en dos pasos',
              onTap: () => ir(const SeguridadScreen()),
            ),
            _Item(icon: LucideIcons.messageCircle, label: u['discord_linked'] == true ? 'Discord vinculado' : 'Vincular Discord', onTap: () => ir(const DiscordScreen())),
            // 1.5.0: sin abrir la web
            const SectionTitle('Herramientas'),
            _Item(icon: LucideIcons.mail, label: 'Mis correos', onTap: () => ir(const CorreosScreen())),
            _Item(icon: LucideIcons.lockKeyhole, label: 'Contraseñas guardadas', onTap: () => ir(const ClavesScreen())),
            _Item(icon: LucideIcons.sparkles, label: 'Crear web con IA', onTap: () => ir(const CrearWebScreen())),
            _Item(icon: LucideIcons.flaskConical, label: 'Laboratorio beta', onTap: () => ir(const BetaScreen())),
            const SectionTitle('Ayuda'),
            _Item(icon: LucideIcons.lifeBuoy, label: 'Centro de ayuda: guías, novedades y fallos', onTap: () => ir(const AyudaScreen())),
            _Item(icon: LucideIcons.bug, label: 'Reportar un fallo', onTap: () => ir(const FallosScreen())),
            _Item(icon: LucideIcons.fileText, label: 'Términos y privacidad', onTap: () => ir(const LegalScreen())),
            _Item(icon: LucideIcons.activity, label: 'Estado de los servicios', onTap: () => ir(const EstadoScreen())),
            _Item(
              icon: LucideIcons.download,
              label: 'Buscar actualizaciones',
              onTap: () async {
                final up = await checkUpdate();
                if (!context.mounted) return;
                if (up == null) {
                  toast(context, 'Ya tienes la última versión ($appVersion).');
                  return;
                }
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: Text('Versión ${up['version']} disponible'),
                    content: Text('Tienes la $appVersion. Se descarga y se instala sola.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Más tarde')),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Actualizar')),
                    ],
                  ),
                );
                if (ok == true && context.mounted) await installUpdate(context, up);
              },
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('¿Cerrar sesión?'),
                    content: const Text('Tendrás que volver a entrar para usar la app.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cerrar sesión')),
                    ],
                  ),
                );
                if (ok == true) await onLogout();
              },
              icon: const Icon(LucideIcons.logOut),
              label: const Text('Cerrar sesión'),
            ),
            const SizedBox(height: 10),
            const Text(
              'Cinammon · versión $appVersion',
              textAlign: TextAlign.center,
              style: TextStyle(color: C.muted, fontSize: 12),
            ),
          ],
        );
      },
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Box(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: C.pink),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          const Icon(LucideIcons.chevronRight, size: 18, color: C.muted),
        ],
      ),
    ),
  );
}
