import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'avisos_push.dart';
import 'data_repo.dart';
import 'screens/ajustes_screen.dart';
import 'screens/bienvenida_screen.dart';
import 'screens/bitacora_screen.dart';
import 'screens/hoy_screen.dart';
import 'screens/inicio_screen.dart';
import 'theme.dart';
import 'widgets/gobierno_banner.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  final state = AppState(DataRepo());
  await state.iniciar();
  runApp(BitacoraApp(state: state));
}

class BitacoraApp extends StatelessWidget {
  final AppState state;
  const BitacoraApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          title: 'Bitácora',
          navigatorKey: AvisosPush.navegador,
          debugShowCheckedModeBanner: false,
          theme: temaDia,
          darkTheme: temaNoche,
          themeMode: state.modo,
          locale: const Locale('es', 'ES'),
          supportedLocales: const [Locale('es', 'ES')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            final sistema = mq.textScaler.scale(1);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(sistema * state.escalaTexto),
              ),
              child: child!,
            );
          },
          home: state.bienvenidaVista
              ? const Inicio()
              : const BienvenidaScreen(),
        ),
      ),
    );
  }
}

class Inicio extends StatefulWidget {
  const Inicio({super.key});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  Pestana _tab = Pestana.inicio;

  void _irA(Pestana p) => setState(() => _tab = p);

  Widget get _pantalla => switch (_tab) {
    Pestana.inicio => InicioScreen(irA: _irA),
    Pestana.hoy => const HoyScreen(),
    Pestana.buscar => const BitacoraScreen(),
    Pestana.ajustes => const AjustesScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    return PopScope(
      // El botón «atrás» del móvil vuelve primero al inicio, no cierra la app.
      canPop: _tab == Pestana.inicio,
      onPopInvokedWithResult: (hecho, _) {
        if (!hecho) _irA(Pestana.inicio);
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 64,
          title: Row(
            children: [
              Icon(Icons.explore_outlined, color: t.acento),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bitácora', style: estiloLogo(context, size: 28)),
                  Text(
                    'El diario de a bordo de la política española',
                    style: TextStyle(
                      fontSize: 12,
                      color: t.suave,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            const GobiernoBanner(),
            Expanded(child: _pantalla),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab.index,
          onDestinationSelected: (i) => _irA(Pestana.values[i]),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.today_outlined),
              selectedIcon: Icon(Icons.today),
              label: 'Hoy',
            ),
            NavigationDestination(icon: Icon(Icons.search), label: 'Buscar'),
            NavigationDestination(
              icon: Icon(Icons.tune_outlined),
              selectedIcon: Icon(Icons.tune),
              label: 'Ajustes',
            ),
          ],
        ),
      ),
    );
  }
}
