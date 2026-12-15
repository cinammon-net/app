import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'avisos.dart';
import 'season.dart';
import 'screens/comunidad.dart';
import 'screens/cuenta.dart';
import 'screens/inicio.dart';
import 'screens/servidores.dart';
import 'screens/login.dart';
import 'screens/tickets.dart';
import 'screens/tienda.dart';
import 'ui.dart';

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

  await step('sesión', Api.i.load);
  await step('avisos', Avisos.i.init);
  await step('temporada', Season.i.loadCached);
  debugPrint('Arranque: dibujando la app');
  runApp(const CinammonApp());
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
    Avisos.i.start(onOpenTicket: (_) => setState(() => tab = 2));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Avisos.i.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) Avisos.i.check();
  }

  Future<void> _logout() async {
    await Api.i.logout();
    widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      InicioScreen(go: (i) => setState(() => tab = i)),
      const ServidoresScreen(),
      const TiendaScreen(),
      const TicketsScreen(),
      const ComunidadScreen(),
      CuentaScreen(onLogout: _logout),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    const items = [
      (LucideIcons.house, 'Inicio'),
      (LucideIcons.server, 'Servidores'),
      (LucideIcons.store, 'Tienda'),
      (LucideIcons.headset, 'Tickets'),
      (LucideIcons.users, 'Comunidad'),
      (LucideIcons.user, 'Cuenta'),
    ];
    final body = IndexedStack(index: tab, children: pages);
    if (wide) {
      // Ordenador (Windows y Mac): menú a la izquierda
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            backgroundColor: const Color(0xFF120B1D),
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            labelType: NavigationRailLabelType.all,
            indicatorColor: C.pink.withValues(alpha: .22),
            leading: Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Image.asset('assets/icon/app-icon.png', width: 44)),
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
        destinations: [for (final it in items) NavigationDestination(icon: Icon(it.$1), label: it.$2)],
      ),
    );
  }
}
