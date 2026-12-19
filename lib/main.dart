import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:shared_preferences/shared_preferences.dart';

import 'adornos.dart';
import 'api.dart';
import 'avisos.dart';
import 'season.dart';
import 'screens/bots.dart';
import 'screens/bots_otros.dart';
import 'screens/comandos_propios.dart';
import 'screens/plantillas.dart';
import 'screens/ayuda.dart';
import 'screens/calculadora.dart';
import 'screens/radio.dart';
import 'screens/estadisticas.dart' show FranjaVerComo;
import 'screens/juegos.dart';
import 'screens/herramientas.dart';
import 'screens/apidocs.dart';
import 'screens/recursos.dart';
import 'screens/minecraft.dart';
import 'screens/soy.dart';
import 'screens/comunidad.dart';
import 'screens/cuenta.dart';
import 'screens/dudas.dart';
import 'screens/economia.dart';
import 'screens/partners.dart';
import 'screens/participa.dart';
import 'screens/social.dart';
import 'screens/promo.dart';
import 'screens/ajustes.dart';
import 'screens/pagar.dart';
import 'screens/gestion.dart';
import 'screens/inicio.dart';
import 'screens/servidores.dart';
import 'screens/login.dart';
import 'screens/tickets.dart';
import 'screens/tienda.dart';
import 'screens/tiendas_extra.dart';
import 'screens/bots_extra.dart';
import 'ui.dart';
import 'web.dart';
import 'update.dart';
import 'i18n.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Nada de esto puede dejar la ventana sin dibujar: como mucho unos segundos cada cosa
  Future<void> step(String name, Future<void> Function() f) async {
    try {
      await f().timeout(const Duration(seconds: 4));
    } catch (e) {
      debugPrint('Arranque: $name no respondió ($e)');
    }
  }

  nativeFor = _native;
  tabFor = _tab;
  nativeStore = (to, id) => switch (to) {
        'renewals' => const ComprasScreen(),
        'coins' => const TiendaScreen(tab: 1),
        'store' => const TiendaScreen(),
        'invoice' when id != null => FacturaScreen(id: id),
        'soy' => const SoyPremiumScreen(),
        'minecraft' => const MinecraftTiendaScreen(),
        _ => null,
      };
  await step('sesión', Api.i.load);
  await step('avisos', Avisos.i.init);
  await step('temporada', Season.i.loadCached);
  await step('adornos', Adornos.carga);
  await step('idioma', I18n.i.loadCached);
  debugPrint('Arranque: dibujando la app');
  runApp(const CinammonApp());
}

/// Enlaces que son una pestaña de la barra de abajo: la portada de la web es Inicio y el panel, Servidores.
String? _tab(Uri u) {
  final h = u.host.toLowerCase();
  final seg = u.pathSegments.where((x) => x.isNotEmpty).toList();
  if ((h == 'cinammon.net' || h == 'www.cinammon.net') && ((seg.isEmpty && u.fragment != 'calculadora') || (seg.length == 1 && seg.first == 'dashboard'))) return 'inicio';
  if (h == 'panel.cinammon.net' && (seg.isEmpty || seg.first == 'servers' || (seg.length == 1 && seg.first == 'dashboard'))) return 'servidores';
  if ((h == 'cinammon.net' || h == 'www.cinammon.net') && seg.isNotEmpty && seg.first == 'servers') return 'servidores';
  if ((h == 'panel.cinammon.net' || h == 'cinammon.net') && seg.length == 1 && seg.first == 'tickets') return 'tickets';
  return null;
}


@visibleForTesting
Widget? pantallaDe(Uri u) => _native(u);

/// Enlaces de Cinammon que ya tienen pantalla propia: se abren en la app en vez de la web.
Widget? _native(Uri u) {
  final h = u.host.toLowerCase(), p = u.path.toLowerCase();
  final web = h == 'cinammon.net' || h == 'www.cinammon.net' || h == 'panel.cinammon.net';
  if (h == 'babel.cinammon.net' || h == 'economia.cinammon.net' || (web && (p.startsWith('/babel') || p == '/yo' || p.startsWith('/economia')))) {
    if (p.startsWith('/yo/')) { // cartera de otra persona (1.6.0)
      final n = Uri.decodeComponent(u.path.substring(4)).replaceAll('/', '').trim();
      return n.isEmpty ? const EconomiaScreen() : PersonaEcoScreen(nombre: n);
    }
    // economia.cinammon.net y cada apartado suyo (1.8.0): /mercado, /mascotas…
    if (h == 'economia.cinammon.net' || p.startsWith('/economia-web')) {
      final sec = p.replaceFirst('/economia-web', '').replaceAll('/', '');
      return RegExp(r'^[a-z]{3,20}$').hasMatch(sec) && sec != 'inicio' ? EcoSeccionScreen(k: sec) : const EconomiaScreen(tab: 1);
    }
    // babel.cinammon.net/#plantas y los demás apartados de la torre
    final mas = h == 'babel.cinammon.net' ? const {'zonas': 0, 'plantas': 1, 'ascenso': 2, 'economia': 3, 'reglas': 4}[u.fragment] : null;
    if (mas != null) return BabelMasScreen(tab: mas);
    final tab = p.contains('ranking') || p.contains('rangos') ? 5 : (p.contains('tienda') ? 4 : (p.contains('recolect') ? 3 : ((h == 'babel.cinammon.net' && (p == '' || p == '/')) || p == '/babel' ? 2 : 0)));
    return EconomiaScreen(tab: tab);
  }
  // Partners y pasaporte (1.1.1)
  final seg = u.pathSegments.where((x) => x.isNotEmpty).toList();
  if (web && seg.length == 2 && seg.first == 'tradeo') return TradeoScreen(code: seg[1]); // recibo de un tradeo (1.8.0)
  // Ayuda (1.2.0): estado, legal, novedades, guías y reportar un fallo
  if (h == 'calculadora.cinammon.net' || ((h == 'cinammon.net' || h == 'www.cinammon.net') && ((seg.length == 1 && seg.first == 'calculadora') || (seg.isEmpty && u.fragment == 'calculadora')))) return const CalculadoraScreen();
  if (h == 'status.cinammon.net') return const EstadoScreen();
  if (h == 'changelog.cinammon.net') return const NovedadesScreen();
  if (h == 'legal.cinammon.net') return seg.length == 1 && RegExp(r'^[a-z-]+$').hasMatch(seg.first) && seg.first != 'legal' ? LegalDocScreen(slug: seg.first) : const LegalScreen();
  if (h == 'docs.cinammon.net') {
    final path = seg.join('/').replaceAll(RegExp(r'\.html$'), '');
    return path.isEmpty ? const GuiasScreen() : GuiaScreen(slug: 'docs:$path');
  }
  // Minijuegos y guía de la API (1.4.0)
  if (h == 'juegos.cinammon.net') {
    final sala = u.queryParameters['sala'] ?? '';
    return RegExp(r'^[a-z0-9]{4,12}$').hasMatch(sala) ? JuegoSalaScreen(sala: sala) : const JuegosScreen();
  }
  if (h == 'api.cinammon.net' || (web && seg.length == 1 && seg.first == 'api-docs')) {
    return ApiDocsScreen(section: u.fragment.isEmpty ? null : u.fragment);
  }
  if (web && seg.join('/') == 'settings/keys') return const ApiClavesScreen();
  // Soy Cinammon: soy.cinammon.net (mi página) y soy.cinammon.net/<nombre> (la de otra persona)
  const soyTaken = {'soy', 'api', 'storage', 'build', 'logos', 'login', 'register', 'editar', 'entrar', 'www', 'index', 'public', 'fonts', 'motion', 'pwa', 'og', 'tienda', 'store', 'panel', 'dashboard', 'billing', 'legal', 'bot', 'null', 'undefined', 'servers', 'settings', 'tickets', 'logout', 'admin', 'guias', 'carnet', 'musica', 'babel', 'ranking', 'partners', 'publicidad', 'staff', 'beta', 'vps', 'changelog', 'community', 'users'};
  Widget? soyNombre(String raw) {
    final n = raw.startsWith('@') ? raw.substring(1) : raw;
    if (n.toLowerCase() == 'editar') return SoyScreen(tab: u.fragment == 'plantillas' ? 3 : 0);
    if (!RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9_-]{1,19}$').hasMatch(n) || soyTaken.contains(n.toLowerCase())) return null;
    return SoyPerfilScreen(nombre: n);
  }
  if (h == 'soy.cinammon.net') {
    if (seg.isEmpty) return const SoyScreen();
    if (seg.length == 1) return soyNombre(seg.first);
    return null;
  }
  if (web && seg.isNotEmpty) {
    if (seg.first == 'soy' && (seg.length == 1 || (seg.length == 2 && seg[1] == 'entrar'))) return const SoyScreen();
    if (seg.length == 1 && seg.first.startsWith('@')) return soyNombre(seg.first);
  }
  final mcPanel = web && seg.isNotEmpty && seg.first == 'minecraft-cinammon';
  if (h == 'minecraft.cinammon.net' || mcPanel) {
    final rest = mcPanel ? seg.skip(1).toList() : seg;
    const archivos = {'logo.png', 'pack.zip', 'bailes.zip', 'icono.png', 'paquetes', 'admin'};
    if (rest.isNotEmpty && archivos.contains(rest.first)) return null;
    final ver = u.queryParameters['ver'];
    if (ver == 'obra') return const MinecraftObraScreen();
    if (ver == 'cuenta' || u.fragment == 'cuenta' || (rest.isNotEmpty && (rest.first == 'cuenta' || rest.first == 'entrar'))) return const MinecraftCuentaScreen();
    return const MinecraftScreen();
  }
  if (h == 'recursos.cinammon.net' || (web && seg.isNotEmpty && seg.first == 'recursos-web')) {
    final rest = h == 'recursos.cinammon.net' ? seg : seg.skip(1).toList();
    final sec = rest.isNotEmpty ? rest.first : (u.fragment.isEmpty ? null : u.fragment);
    return RecursosScreen(seccion: sec);
  }
  // Bots (1.3.0): bot., comandos., plantillas., musica., live., security. y shards. Sorteos y eventos desde la 1.6.0
  if (h == 'bot.cinammon.net' && u.queryParameters.containsKey('sorteo')) {
    final id = u.queryParameters['sorteo'] ?? '';
    return RegExp(r'^[a-z0-9]{6,14}$').hasMatch(id) ? SorteoScreen(id: id) : null;
  }
  if (h == 'bot.cinammon.net' && u.queryParameters.containsKey('eventos')) return const EventosScreen();
  if (h == 'bot.cinammon.net') {
    if (seg.isEmpty) return const BotsScreen();
    if (seg.first == 'dashboard') return const ServidoresBotScreen();
  }
  final bots = switch (h) {
    'comandos.cinammon.net' => const ComandosPropiosScreen(),
    'plantillas.cinammon.net' when seg.isEmpty => const PlantillasScreen(),
    'musica.cinammon.net' when seg.isEmpty => const MusicaScreen(),
    'radio.cinammon.net' when seg.isEmpty => const RadioScreen(),
    'live.cinammon.net' when seg.isEmpty => const LiveScreen(),
    'security.cinammon.net' when seg.isEmpty => const SecurityScreen(),
    'shards.cinammon.net' when seg.isEmpty => const ShardsScreen(),
    _ when web && seg.length == 1 && seg.first == 'musica' => const MusicaScreen(),
    _ when web && seg.length == 1 && seg.first == 'radio-web' => const RadioScreen(),
    _ when web && seg.length == 1 && seg.first == 'bot' => const BotsScreen(),
    _ => null,
  };
  if (bots != null) return bots;
  if (web && seg.isNotEmpty) {
    const legalViejo = {'terms': 'terminos', 'privacy': 'privacidad', 'sponsors': 'patrocinadores'};
    final w = switch (seg.first) {
      'estado' || 'status' => const EstadoScreen(),
      'changelog' when seg.length == 1 => const NovedadesScreen(),
      'reportar-error' => const FallosScreen(),
      'ayuda' => const AyudaScreen(),
      'guias' when seg.length == 1 => const GuiasScreen(),
      'guias' when seg.length == 2 => GuiaScreen(slug: seg[1]),
      'legal' when seg.length == 1 => const LegalScreen(),
      'legal' when seg.length == 2 => LegalDocScreen(slug: seg[1]),
      'terms' || 'privacy' || 'sponsors' => LegalDocScreen(slug: legalViejo[seg.first]!),
      // Herramientas de la cuenta (1.5.0): correos, contraseñas, crear web con IA y laboratorio beta
      'correos' when seg.length == 1 => const CorreosScreen(),
      'correos' when seg.length == 3 && (seg[1] == 'panel' || seg[1] == 'billing') => CorreoScreen(source: seg[1], uuid: seg[2]),
      'claves' when seg.length == 1 => const ClavesScreen(),
      'crear-web' when seg.length == 1 => const CrearWebScreen(),
      'crear-web' when seg.length == 2 && int.tryParse(seg[1]) != null => CrearWebSitioScreen(id: int.parse(seg[1])),
      'beta' when seg.length == 1 => const BetaScreen(),
      'beta' when seg.length == 2 && seg[1] == 'pro' => const BetaProScreen(),
      _ => null,
    };
    if (w != null) return w;
  }
  if (h == 'partners.cinammon.net') {
    if (seg.isEmpty) return const PartnersScreen();
    return switch (seg.first) {
      'mi-comunidad' => MiComunidadScreen(slug: u.queryParameters['c']),
      'solicitar' => const SolicitarScreen(),
      'pasaporte' => const PasaporteScreen(),
      _ when seg.length == 1 && RegExp(r'^[a-z0-9-]+$').hasMatch(seg.first) => PartnerScreen(slug: seg.first),
      _ => null,
    };
  }
  // Patrocinio y Publicidad (1.1.2); la página pública de cada patrocinado o grupo sigue en la web
  Widget? promo(List<String> s) {
    if (s.isEmpty) return null;
    final id = int.tryParse(u.queryParameters['p'] ?? u.queryParameters['c'] ?? '');
    if (s.first == 'patrocinio') {
      if (s.length == 1) return const PatrocinioScreen();
      if (s[1] == 'mi-patrocinio' && s.length == 2) return id != null ? MiPatrocinioScreen(id: id) : const PatrocinioScreen();
    }
    if (s.first == 'publicidad') {
      if (s.length == 1) return const PublicidadScreen();
      if (s[1] == 'mi-cuenta' && s.length == 2) return id != null ? MiAnuncioScreen(id: id) : const PublicidadScreen();
      if (s.length == 2 && RegExp(r'^[a-z]+$').hasMatch(s[1]) && s[1] != 'soy-staff') return const PublicidadScreen();
    }
    return null;
  }

  // Tienda y ajustes de la cuenta (1.1.3)
  if (h == 'store.cinammon.net' || h == 'billing.cinammon.net') {
    if (seg.isEmpty || seg.first == 'store') return seg.length <= 2 && !(seg.length == 2 && seg[1] == 'dominios') ? const TiendaScreen() : null;
    if (seg.length == 3 && seg.first == 'invoices' && seg[2] == 'pay' && int.tryParse(seg[1]) != null) return FacturaScreen(id: int.parse(seg[1]));
    return switch (seg.first) {
      'coins' || 'cinetas' || 'monedas' when seg.length == 1 => const TiendaScreen(tab: 1),
      'renovaciones' || 'dashboard' when seg.length == 1 => const ComprasScreen(),
      'soy' when seg.length == 1 => const SoyPremiumScreen(),
      'minecraft' when seg.length == 2 && seg[1] == 'tienda' => const MinecraftTiendaScreen(),
      _ => null,
    };
  }
  if (web && seg.isNotEmpty) {
    final s0 = seg.join('/');
    if (s0 == 'settings/profile' || s0 == 'settings') return const PerfilScreen();
    if (s0 == 'settings/password') return const SeguridadScreen();
    if (s0 == 'carnet') return const CarnetScreen();
  }
  // Comunidad (1.1.4): ranking, boosters, amigos, etiqueta, invitaciones, sugerencias, reseñas y postulaciones
  final sub = h.endsWith('.cinammon.net') ? h.substring(0, h.length - '.cinammon.net'.length) : '';
  if (seg.isEmpty) {
    final w = switch (sub) {
      'ranking' => const RankingScreen(),
      'boosters' => const BoostersScreen(),
      'amigos' => const AmigosCinammonScreen(),
      'etiqueta' => const EtiquetaScreen(),
      'invites' => const InvitacionesScreen(),
      'sugerencias' => const SugerenciasScreen(),
      'testimonios' || 'resenas' => const ResenasScreen(),
      'postulaciones' => const UneteEquipoScreen(),
      _ => null,
    };
    if (w != null) return w;
  }
  if ((web || ['ranking', 'boosters', 'amigos', 'etiqueta', 'invites', 'sugerencias', 'testimonios', 'resenas', 'postulaciones'].contains(sub)) && seg.isNotEmpty) {
    final w = switch (seg.join('/')) {
      'ranking' => const RankingScreen(),
      'boosters' => const BoostersScreen(),
      'amigos-de-cinammon' => const AmigosCinammonScreen(),
      'amigos' => const RinconScreen(),
      'etiqueta' => const EtiquetaScreen(),
      'invitaciones' => const InvitacionesScreen(),
      'sugerencias' || 'sugerencias-web' => const SugerenciasScreen(),
      'resenas' || 'reviews' => const ResenasScreen(),
      'reviews/create' => const EscribirResenaScreen(),
      'staff' => const UneteEquipoScreen(),
      _ => null,
    };
    if (w != null) return w;
  }
  if (h == 'patrocinio.cinammon.net') return promo(['patrocinio', ...seg]);
  if (h == 'publicidad.cinammon.net') return promo(['publicidad', ...seg]);
  if (web && seg.isNotEmpty) {
    final pr = promo(seg);
    if (pr != null) return pr;
    if (seg.first == 'partners' && seg.length == 1) return const PartnersScreen();
    if (seg.first == 'pasaporte') return const PasaporteScreen();
    if (seg.first == 'bosque' && seg.length > 1) return seg[1] == 'solicitar' ? const SolicitarScreen() : MiComunidadScreen(slug: u.queryParameters['c']);
    if (seg.first == 'p' && seg.length == 2) return PartnerScreen(slug: seg[1]);
    // Tickets (1.6.1): panel.cinammon.net/tickets/{id} abre el chat del ticket
    if (seg.first == 'tickets' && seg.length == 2 && int.tryParse(seg[1]) != null) return TicketChat(id: int.parse(seg[1]), subject: 'Ticket #${seg[1]}');
    if (seg.first == 'dudas') return seg.length == 2 && int.tryParse(seg[1]) != null ? DudaScreen(id: int.parse(seg[1])) : (seg.length == 1 ? const DudasScreen() : null);
  }
  return null;
}

class CinammonApp extends StatefulWidget {
  const CinammonApp({super.key});
  @override
  State<CinammonApp> createState() => _CinammonAppState();
}

class _CinammonAppState extends State<CinammonApp> {
  bool logged = Api.i.loggedIn;
  Timer? _season;

  @override
  void initState() {
    super.initState();
    // Colores de la temporada: al abrir y cada hora (cambian de un día para otro)
    Season.i.refresh();
    _season = Timer.periodic(const Duration(hours: 1), (_) => Season.i.refresh());
  }

  @override
  void dispose() {
    _season?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
        valueListenable: Season.i.key,
        builder: (context, season, _) => MaterialApp(
          // Con otra temporada se dibuja todo de nuevo con sus colores
          key: ValueKey(season),
          title: 'Cinammon',
          debugShowCheckedModeBanner: false,
          theme: cinTheme(),
          builder: (_, child) => CapaAdornos(child: child ?? const SizedBox()),
          home: logged
              ? ConVista(onLogout: () => setState(() => logged = false))
              : LoginScreen(onDone: () => setState(() => logged = true)),
        ),
      );
}

/// Menú del ordenador con sitio de sobra (1.8.5): las pestañas y, debajo, todas las secciones por temas.
/// La app entera; con «Ver como» activo, se monta de nuevo con ese rol y una franja arriba para volver.
class ConVista extends StatelessWidget {
  const ConVista({super.key, required this.onLogout});
  final VoidCallback onLogout;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
    valueListenable: Api.verComo,
    builder: (context, rol, _) => Column(children: [
      if (rol != null) FranjaVerComo(rol: rol),
      Expanded(
        child: MediaQuery.removePadding(
          context: context,
          removeTop: rol != null,
          child: Shell(key: ValueKey('vista-$rol'), onLogout: onLogout),
        ),
      ),
    ]),
  );
}

class MenuLateral extends StatefulWidget {
  const MenuLateral({super.key, required this.items, required this.tab, required this.onTab, required this.onUrl});
  final void Function(String url, String title) onUrl;
  final List<(IconData, String)> items;
  final int tab;
  final void Function(int) onTab;
  @override
  State<MenuLateral> createState() => _MenuLateralState();
}

class _MenuLateralState extends State<MenuLateral> {
  List<Map<String, dynamic>> groups = [];
  final cerrados = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      cerrados.addAll(p.getStringList('menu-cerrados') ?? const []);
      final j = await Api.i.get('/webs');
      final g = (j['groups'] as List? ?? []).cast<Map<String, dynamic>>();
      if (mounted) setState(() => groups = [...g.where((x) => x['title'] == 'Comunidad'), ...g.where((x) => x['title'] != 'Comunidad')]);
    } catch (_) {}
  }

  Future<void> _pliega(String t) async {
    setState(() => cerrados.contains(t) ? cerrados.remove(t) : cerrados.add(t));
    await (await SharedPreferences.getInstance()).setStringList('menu-cerrados', cerrados.toList());
  }

  Widget _fila(IconData icon, String t, VoidCallback onTap, {bool on = false, bool sub = false}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
    child: Material(
      color: on ? C.pink.withValues(alpha: .18) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: sub ? 7 : 10),
          child: Row(children: [
            Icon(icon, size: sub ? 16 : 19, color: on ? C.pink : C.muted),
            const SizedBox(width: 12),
            Expanded(child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: sub ? 13 : 14, fontWeight: on ? FontWeight.w800 : FontWeight.w600, color: on ? C.text : (sub ? C.muted : C.text)))),
          ]),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    width: 232,
    color: C.bar,
    child: SafeArea(
      right: false,
      child: ListView(padding: const EdgeInsets.only(bottom: 20), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
          child: Row(children: [
            Season.i.appIcon == null ? Image.asset('assets/icon/app-icon.png', width: 36) : Image.network(Season.i.appIcon!, width: 36, height: 36, errorBuilder: (_, _, _) => Image.asset('assets/icon/app-icon.png', width: 36)),
            const SizedBox(width: 10),
            const Text('Cinammon', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          ]),
        ),
        for (var i = 0; i < widget.items.length; i++) _fila(widget.items[i].$1, widget.items[i].$2, () => widget.onTab(i), on: i == widget.tab),
        for (final g in groups) ...[
          InkWell(
            onTap: () => _pliega('${g['title']}'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 18, 6),
              child: Row(children: [
                Expanded(child: Text(tr('${g['title']}').toUpperCase(), style: orbitron(size: 11, weight: 700, spacing: 1.1, color: C.muted))),
                Icon(cerrados.contains('${g['title']}') ? LucideIcons.chevronRight : LucideIcons.chevronDown, size: 14, color: C.muted),
              ]),
            ),
          ),
          if (!cerrados.contains('${g['title']}'))
            for (final w in (g['webs'] as List).cast<Map<String, dynamic>>())
              if (w['host'] != 'cinammon.net') _fila(WebsScreen.icon('${w['icon']}'), '${w['name']}', () => widget.onUrl('${w['url']}', '${w['name']}'), sub: true),
        ],
      ]),
    ),
  );
}

/// Barra de abajo: Inicio · Tienda · Tickets · Comunidad · Cuenta.
class Shell extends StatefulWidget {
  const Shell({super.key, required this.onLogout});
  final VoidCallback onLogout;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    goTab = _go;
    Avisos.i.start(onOpenTicket: (_) => _go('tickets'));
    _loadStaff();
    // Versión nueva: aviso arriba al abrir, al volver a la app y cada 6 horas (no solo al cargar Inicio)
    _checkUpdate();
    _upTimer = Timer.periodic(const Duration(hours: 6), (_) => _checkUpdate());
  }

  Timer? _upTimer;

  /// Equipo de Cinammon: rol y secciones de Gestión que le tocan (null si no es del equipo).
  Map<String, dynamic>? _staff;

  Future<void> _loadStaff() async {
    try {
      final j = await Api.i.get('/admin');
      if (mounted && j['role'] != null) setState(() => _staff = j);
    } catch (_) {
      // 403: no es del equipo, se queda la app de cliente
    }
  }

  List<String> get _ids {
    final owner = _staff?['role'] == 'Owner';
    return [
      'inicio',
      'servidores',
      // El Owner lo tiene todo gratis y no ve lo de cliente: en vez de la tienda, Gestión
      if (!owner) 'tienda',
      if (_staff != null) 'gestion',
      'tickets',
      'comunidad',
      'cuenta',
    ];
  }

  void _go(String id) {
    final i = _ids.indexOf(id == 'tienda' && !_ids.contains('tienda') ? 'gestion' : id);
    if (i < 0) return;
    setState(() => tab = i);
    _alPrincipio(id);
  }

  /// Cada sección abre sus pantallas dentro de su propio navegador, así el menú se queda siempre a la vista.
  final _navs = <String, GlobalKey<NavigatorState>>{};
  GlobalKey<NavigatorState> _nav(String id) => _navs.putIfAbsent(id, () => GlobalKey<NavigatorState>(debugLabel: id));

  /// Cierra lo abierto en una sección. Si algo tiene cambios sin guardar, pregunta y se queda: devuelve false.
  Future<bool> _alPrincipio(String id) async {
    while (true) {
      final nav = _nav(id).currentState;
      if (nav == null || !nav.canPop()) return true;
      Route<dynamic>? arriba() {
        Route<dynamic>? top;
        nav.popUntil((r) {
          top = r;
          return true;
        });
        return top;
      }

      final top = arriba();
      // Las webs usan «atrás» para su propio historial: se cierran enteras
      if (top?.settings.name == 'web' || top?.popDisposition != RoutePopDisposition.doNotPop) {
        nav.pop();
      } else {
        await nav.maybePop();
      }
      if (!nav.mounted) return false;
      if (arriba() == top) return false;
    }
  }

  void _menu(int i) {
    if (i == tab) {
      _alPrincipio(_ids[i]);
    } else {
      setState(() => tab = i);
    }
  }

  Future<void> _abrir(String url, String title) async {
    final id = _ids[tab];
    if (!await _alPrincipio(id)) return;
    final c = _nav(id).currentContext;
    if (c != null && c.mounted) await openUrl(c, url, title: title);
  }

  /// Botón atrás del móvil: primero lo abierto en la sección, luego Inicio y, desde Inicio, sale de la app.
  Future<void> _atras() async {
    if (await _nav(_ids[tab]).currentState?.maybePop() ?? false) return;
    if (!mounted) return;
    if (tab != 0) {
      setState(() => tab = 0);
    } else {
      await SystemNavigator.pop();
    }
  }

  String? _upShown;

  Future<void> _checkUpdate() async {
    final up = await checkUpdate();
    if (up == null || !mounted || _upShown == up['version']) return;
    _upShown = up['version'];
    final m = ScaffoldMessenger.of(context);
    m.clearMaterialBanners();
    m.showMaterialBanner(MaterialBanner(
      backgroundColor: C.tint,
      leading: Icon(LucideIcons.download, color: C.pink),
      content: Text('Versión ${up['version']} disponible. Tienes la $appVersion.', style: const TextStyle(fontWeight: FontWeight.w700)),
      actions: [
        TextButton(onPressed: m.hideCurrentMaterialBanner, child: const Text('Más tarde')),
        FilledButton(
          onPressed: () {
            m.hideCurrentMaterialBanner();
            installUpdate(context, up);
          },
          child: const Text('Actualizar'),
        ),
      ],
    ));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Al cambiar de vista, la nueva ya ha arrancado los avisos cuando esta se cierra
    if (goTab == _go) Avisos.i.stop();
    _upTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      Avisos.i.check();
      _checkUpdate();
    }
  }

  Future<void> _logout() async {
    await Api.i.logout();
    widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final all = <String, (IconData, String, Widget)>{
      'inicio': (LucideIcons.house, 'Inicio', InicioScreen(go: _go)),
      'servidores': (LucideIcons.server, 'Servidores', const ServidoresScreen()),
      'tienda': (LucideIcons.store, 'Tienda', const TiendaScreen()),
      'gestion': (LucideIcons.shieldCheck, 'Gestión', GestionScreen(data: _staff ?? const {}, onReload: _loadStaff)),
      // Al equipo le sirven los tickets de todos, no los suyos de cliente
      'tickets': (LucideIcons.headset, 'Tickets', ((_staff?['sections'] as List?) ?? const []).contains('tickets') ? const TicketsStaffScreen() : const TicketsScreen()),
      'comunidad': (LucideIcons.users, 'Comunidad', const ComunidadScreen()),
      'cuenta': (LucideIcons.user, 'Cuenta', CuentaScreen(onLogout: _logout)),
    };
    final ids = _ids;
    if (tab >= ids.length) tab = 0;
    final items = [for (final id in ids) (all[id]!.$1, all[id]!.$2)];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final body = IndexedStack(index: tab, children: [
      for (final id in ids)
        KeyedSubtree(
          key: ValueKey(id),
          child: Navigator(
            key: _nav(id),
            pages: [MaterialPage<void>(key: ValueKey(id), child: wide ? Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: id == 'inicio' ? 1900 : 900), child: all[id]!.$3)) : all[id]!.$3)],
            onDidRemovePage: (_) {},
          ),
        ),
    ]);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _atras();
      },
      child: _armazon(context, items, body, wide),
    );
  }

  Widget _armazon(BuildContext context, List<(IconData, String)> items, Widget body, bool wide) {
    if (wide) {
      // Ordenador (Windows y Mac): menú a la izquierda
      return Scaffold(
        body: Row(children: [
          if (MediaQuery.sizeOf(context).width >= 1180) MenuLateral(items: items, tab: tab, onTab: _menu, onUrl: _abrir) else NavigationRail(
            backgroundColor: C.bar,
            selectedIndex: tab,
            onDestinationSelected: _menu,
            labelType: NavigationRailLabelType.all,
            indicatorColor: C.pink.withValues(alpha: .22),
            leading: Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Season.i.appIcon == null ? Image.asset('assets/icon/app-icon.png', width: 44) : Image.network(Season.i.appIcon!, width: 44, height: 44, errorBuilder: (_, _, _) => Image.asset('assets/icon/app-icon.png', width: 44))),
            destinations: [for (final it in items) NavigationRailDestination(icon: Icon(it.$1), label: Text(it.$2))],
          ),
          const VerticalDivider(width: 1, color: C.line),
          // Las pantallas miden el hueco que les queda, no la ventana entera
          Expanded(
            child: LayoutBuilder(
              builder: (c, k) => MediaQuery(data: MediaQuery.of(c).copyWith(size: k.biggest), child: body),
            ),
          ),
        ]),
      );
    }
    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: _menu,
        // Con 7 secciones (equipo) solo se lee el nombre de la elegida, que si no no caben
        labelBehavior: items.length > 6 ? NavigationDestinationLabelBehavior.onlyShowSelected : null,
        destinations: [for (final it in items) NavigationDestination(icon: Icon(it.$1), label: tr(it.$2))],
      ),
    );
  }
}
