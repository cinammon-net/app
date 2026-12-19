import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'avisos.dart';
import 'season.dart';
import 'screens/bots.dart';
import 'screens/bots_otros.dart';
import 'screens/comandos_propios.dart';
import 'screens/plantillas.dart';
import 'screens/ayuda.dart';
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
import 'update.dart';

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
  debugPrint('Arranque: dibujando la app');
  runApp(const CinammonApp());
}

/// Enlaces que son una pestaña de la barra de abajo: la portada de la web es Inicio y el panel, Servidores.
String? _tab(Uri u) {
  final h = u.host.toLowerCase();
  final seg = u.pathSegments.where((x) => x.isNotEmpty).toList();
  if ((h == 'cinammon.net' || h == 'www.cinammon.net') && (seg.isEmpty || (seg.length == 1 && seg.first == 'dashboard'))) return 'inicio';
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
    'live.cinammon.net' when seg.isEmpty => const LiveScreen(),
    'security.cinammon.net' when seg.isEmpty => const SecurityScreen(),
    'shards.cinammon.net' when seg.isEmpty => const ShardsScreen(),
    _ when web && seg.length == 1 && seg.first == 'musica' => const MusicaScreen(),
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
          home: logged
              ? Shell(onLogout: () => setState(() => logged = false))
              : LoginScreen(onDone: () => setState(() => logged = true)),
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
    if (i >= 0) setState(() => tab = i);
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
    Avisos.i.stop();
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
    final pages = [for (final id in ids) KeyedSubtree(key: ValueKey(id), child: all[id]!.$3)];
    final items = [for (final id in ids) (all[id]!.$1, all[id]!.$2)];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final body = IndexedStack(index: tab, children: pages);
    if (wide) {
      // Ordenador (Windows y Mac): menú a la izquierda
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            backgroundColor: C.bar,
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            labelType: NavigationRailLabelType.all,
            indicatorColor: C.pink.withValues(alpha: .22),
            leading: Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Season.i.appIcon == null ? Image.asset('assets/icon/app-icon.png', width: 44) : Image.network(Season.i.appIcon!, width: 44, height: 44, errorBuilder: (_, _, _) => Image.asset('assets/icon/app-icon.png', width: 44))),
            destinations: [for (final it in items) NavigationRailDestination(icon: Icon(it.$1), label: Text(it.$2))],
          ),
          const VerticalDivider(width: 1, color: C.line),
          Expanded(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 900), child: body))),
        ]),
      );
    }
    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        // Con 7 secciones (equipo) solo se lee el nombre de la elegida, que si no no caben
        labelBehavior: items.length > 6 ? NavigationDestinationLabelBehavior.onlyShowSelected : null,
        destinations: [for (final it in items) NavigationDestination(icon: Icon(it.$1), label: it.$2)],
      ),
    );
  }
}
