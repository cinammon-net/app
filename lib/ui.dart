import 'dart:io';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'web.dart';
import 'web_windows.dart';

/// Colores de Cinammon (rosa, morado y cian sobre fondo oscuro).
class C {
  /// Fondo de tarjeta destacada y de opción elegida, con el color de la temporada.
  static Color get tint => Color.alphaBlend(pink.withValues(alpha: .14), card);
  static Color get tintStrong => Color.alphaBlend(pink.withValues(alpha: .22), card);

  static const bg = Color(0xFF0C0814);
  static const card = Color(0xFF171022);
  static const line = Color(0xFF2A1F3A);
  // Acento y secundario: cambian con la temporada (season.dart)
  static Color pink = const Color(0xFFEC4899);
  static Color purple = const Color(0xFFA855F7);
  static const cyan = Color(0xFF22D3EE);
  static const green = Color(0xFF22C55E);
  static const amber = Color(0xFFFBBF24);
  static const text = Color(0xFFF5F3FF);
  static const muted = Color(0xFFA1A1B5);
}

ThemeData cinTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: C.pink, brightness: Brightness.dark).copyWith(
    primary: C.pink,
    secondary: C.cyan,
    surface: C.bg,
    onSurface: C.text,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.bg,
    appBarTheme: const AppBarTheme(backgroundColor: C.bg, foregroundColor: C.text, elevation: 0, centerTitle: false),
    cardTheme: CardThemeData(color: C.card, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: C.line))),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF120B1D),
      indicatorColor: C.pink.withValues(alpha: .22),
      labelTextStyle: WidgetStatePropertyAll(const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, letterSpacing: -.2)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: C.pink, width: 1.6)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(backgroundColor: C.pink, foregroundColor: Colors.white, minimumSize: const Size(0, 50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(foregroundColor: C.text, minimumSize: const Size(0, 46), side: const BorderSide(color: C.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    ),
  );
}

/// Tarjeta con relleno.
class Box extends StatelessWidget {
  const Box({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) => Card(
        color: color,
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Carga datos con tirar-para-recargar, error con botón de reintentar.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder});
  final Future<T> Function() load;
  final Widget Function(BuildContext, T, Future<void> Function() reload) builder;
  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  T? data;
  String? error;
  bool busy = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    setState(() => busy = data == null);
    try {
      final d = await widget.load();
      if (mounted) setState(() {data = d; error = null; busy = false;});
    } catch (e) {
      if (mounted) setState(() {error = e is ApiError ? e.message : 'Sin conexión. Revisa internet y prueba otra vez.'; busy = false;});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (busy && data == null) return const Center(child: CircularProgressIndicator());
    if (data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(LucideIcons.cloudOff, size: 46, color: C.muted),
            const SizedBox(height: 12),
            Text(error ?? 'Algo ha fallado.', textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
            const SizedBox(height: 16),
            OutlinedButton.icon(onPressed: reload, icon: const Icon(LucideIcons.refreshCw), label: const Text('Reintentar')),
          ]),
        ),
      );
    }
    return RefreshIndicator(color: C.pink, onRefresh: reload, child: widget.builder(context, data as T, reload));
  }
}

/// Las webs de Cinammon se abren dentro de la app (móvil y Mac); lo demás, en el navegador.
/// Webs de Cinammon que ya tienen pantalla propia en la app (main.dart la rellena): si el enlace es de una
/// de ellas, se abre la pantalla en vez de la web.
Widget? Function(Uri u)? nativeFor;

Future<void> openUrl(BuildContext context, String url, {String? title, bool external = false}) async {
  final u = Uri.tryParse(url);
  final native = u == null || external ? null : nativeFor?.call(u);
  if (native != null) {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => native));
    return;
  }
  if (!external && u != null && webInside && isCinammon(u)) {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => Platform.isWindows ? WinWebPage(url: url, title: title) : WebPage(url: url, title: title)));
    return;
  }
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) toast(context, 'No se ha podido abrir el enlace.');
}

void toast(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

/// Abre la tienda con la sesión ya iniciada (pagar, cinetas, renovaciones).
/// Partes de la tienda que ya tienen pantalla propia (1.1.3): la pone main.dart.
Widget? Function(String to, int? id)? nativeStore;

Future<void> openStore(BuildContext context, String to, {int? id}) async {
  final w = nativeStore?.call(to, id);
  if (w != null) {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return;
  }
  try {
    final j = await Api.i.get('/store-url?to=$to${id != null ? '&id=$id' : ''}');
    if (context.mounted) await openUrl(context, j['url'] as String);
  } catch (e) {
    if (context.mounted) toast(context, '$e');
  }
}

String money(num v) => '${v.toStringAsFixed(2).replaceAll('.', ',')} €';

String ago(String? iso) {
  if (iso == null) return '';
  final t = DateTime.tryParse(iso)?.toLocal();
  if (t == null) return '';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'ahora';
  if (d.inMinutes < 60) return 'hace ${d.inMinutes} min';
  if (d.inHours < 24) return 'hace ${d.inHours} h';
  if (d.inDays < 30) return 'hace ${d.inDays} ${d.inDays == 1 ? 'día' : 'días'}';
  return '${t.day}/${t.month}/${t.year}';
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, this.url, required this.name, this.size = 44});
  final String? url;
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final letter = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [C.pink, C.purple])),
      child: Text(letter, style: TextStyle(fontWeight: FontWeight.w800, fontSize: size * .42, color: Colors.white)),
    );
    if (url == null || url!.isEmpty) return fallback;
    // Fotos subidas a la web: vienen como /storage/...
    final src = url!.startsWith('/') ? 'https://panel.cinammon.net$url' : url!;
    return ClipOval(child: Image.network(src, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback));
  }
}

/// La cineta de verdad (el mismo dibujo que la tienda).
class Cineta extends StatelessWidget {
  const Cineta({super.key, this.size = 24});
  final double size;
  @override
  Widget build(BuildContext context) => Image.asset('assets/cineta.png', width: size, height: size, filterQuality: FilterQuality.medium);
}

/// El cinabrio de la economía de Discord (el mismo dibujo que Babel).
class Cinabrio extends StatelessWidget {
  const Cinabrio({super.key, this.size = 24});
  final double size;
  @override
  Widget build(BuildContext context) => Image.asset('assets/cinabrio.png', width: size, height: size, filterQuality: FilterQuality.medium);
}

/// Logo «cinammon.app» pintado con los colores de la temporada: las letras con el color principal
/// y «.app» con el segundo, como hace season.js en las webs (2026-12-15).
class SeasonLogo extends StatelessWidget {
  const SeasonLogo({super.key, this.height = 84});
  final double height;

  @override
  Widget build(BuildContext context) {
    Widget capa(String asset, Color color) =>
        Image.asset(asset, height: height, color: color, colorBlendMode: BlendMode.modulate);
    return Stack(alignment: Alignment.center, children: [capa('assets/logo-a.png', C.pink), capa('assets/logo-b.png', C.purple)]);
  }
}

/// Portada de Inicio (1.0.8, «la app no tiene una portada?»): el banner del perfil de Discord o, si no tiene,
/// un degradado con los colores de la temporada. Encima, la foto, el nombre, el número de cuenta y los roles.
class Portada extends StatelessWidget {
  const Portada({super.key, required this.user, this.action});
  final Map<String, dynamic> user;
  final Widget? action;

  Color? _accent() {
    final a = user['accent'] as String?;
    if (a == null || a.length != 7) return null;
    final v = int.tryParse(a.substring(1), radix: 16);
    return v == null ? null : Color(0xFF000000 | v);
  }

  @override
  Widget build(BuildContext context) {
    final banner = user['banner'] as String?;
    final accent = _accent() ?? C.purple;
    final roles = (user['roles'] as List? ?? []).map((e) => '$e').where((r) => r.isNotEmpty).take(3).toList();
    final fondo = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.pink, accent, C.bg]),
      ),
    );
    return LayoutBuilder(builder: (context, box) {
      final alto = (box.maxWidth * .28).clamp(130.0, 210.0);
      const foto = 84.0;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(clipBehavior: Clip.none, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: alto,
              width: double.infinity,
              child: Stack(fit: StackFit.expand, children: [
                fondo,
                if (banner != null) Image.network(banner, fit: BoxFit.cover, errorBuilder: (_, _, _) => fondo),
                // Oscurece abajo para que se lea bien encima
                const DecoratedBox(
                  decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0x990C0814)])),
                ),
              ]),
            ),
          ),
          if (action != null) Positioned(top: 10, right: 10, child: action!),
          Positioned(
            left: 18,
            bottom: -foto / 2,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(shape: BoxShape.circle, color: C.bg),
              child: Avatar(url: user['avatar'] as String?, name: '${user['name']}', size: foto),
            ),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.only(left: 18 + foto + 8 + 12, top: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('¡Hola, ${user['name']}!', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            Text('Cuenta nº ${user['id']}', style: const TextStyle(color: C.muted)),
          ]),
        ),
        if (roles.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 18, top: 14),
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              for (final r in roles)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: C.tint, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.pink.withValues(alpha: .35))),
                  child: Text(r, style: TextStyle(color: C.pink, fontWeight: FontWeight.w700, fontSize: 12)),
                ),
            ]),
          )
        else
          const SizedBox(height: 10),
      ]);
    });
  }
}
