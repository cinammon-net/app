import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';

/// Colores de Cinammon (rosa, morado y cian sobre fondo oscuro).
class C {
  static const bg = Color(0xFF0C0814);
  static const card = Color(0xFF171022);
  static const line = Color(0xFF2A1F3A);
  static const pink = Color(0xFFEC4899);
  static const purple = Color(0xFFA855F7);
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
      labelTextStyle: WidgetStatePropertyAll(const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.pink, width: 1.6)),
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
            const Icon(Icons.cloud_off_rounded, size: 46, color: C.muted),
            const SizedBox(height: 12),
            Text(error ?? 'Algo ha fallado.', textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
            const SizedBox(height: 16),
            OutlinedButton.icon(onPressed: reload, icon: const Icon(Icons.refresh_rounded), label: const Text('Reintentar')),
          ]),
        ),
      );
    }
    return RefreshIndicator(color: C.pink, onRefresh: reload, child: widget.builder(context, data as T, reload));
  }
}

Future<void> openUrl(BuildContext context, String url) async {
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) toast(context, 'No se ha podido abrir el enlace.');
}

void toast(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

/// Abre la tienda con la sesión ya iniciada (pagar, cinetas, renovaciones).
Future<void> openStore(BuildContext context, String to, {int? id}) async {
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
      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [C.pink, C.purple])),
      child: Text(letter, style: TextStyle(fontWeight: FontWeight.w800, fontSize: size * .42, color: Colors.white)),
    );
    if (url == null || url!.isEmpty) return fallback;
    return ClipOval(child: Image.network(url!, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback));
  }
}
