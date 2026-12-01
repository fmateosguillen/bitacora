import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'constitucion_screen.dart';
import 'elecciones_screen.dart';
import 'leyes_screen.dart';
import 'partidos_screen.dart';
import 'rumbo_screen.dart';
import 'tutorial_screen.dart';

/// Pestañas de la barra de abajo, para que las tarjetas puedan saltar a ellas.
enum Pestana { inicio, hoy, buscar, ajustes }

/// Pantalla de inicio: todas las secciones a la vista, cada una con su nombre
/// y una frase que dice para qué sirve. Así nadie tiene que adivinar qué
/// significa un icono.
class InicioScreen extends StatelessWidget {
  final ValueChanged<Pestana> irA;
  const InicioScreen({super.key, required this.irA});

  static String saludo(DateTime ahora) {
    final h = ahora.hour;
    if (h >= 6 && h < 14) return 'Buenos días';
    if (h >= 14 && h < 21) return 'Buenas tardes';
    return 'Buenas noches';
  }

  @override
  Widget build(BuildContext context) {
    final d = AppScope.of(context).datos;
    final tt = Theme.of(context).textTheme;
    final t = Tinta.of(context);
    final hoy = d?.entradas.firstOrNull;
    final eleccion = d?.elecciones.firstOrNull;

    void abrir(Widget pantalla) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => pantalla));

    return ListView(
      padding: margenLista(context),
      children: [
        const AvisoVersionNueva(),
        Text(
          '${saludo(DateTime.now())}. ¿Qué quieres saber?',
          style: tt.headlineSmall,
        ),
        const SizedBox(height: 12),
        if (hoy != null) ...[
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => irA(Pestana.hoy),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HOY · ${fechaLarga(hoy.fecha).toUpperCase()}',
                      style: TextStyle(
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: t.suave,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hoy.resumen,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: tt.bodyLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Leer lo de hoy ›',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: t.texto,
                        decoration: TextDecoration.underline,
                        decorationColor: t.acento,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        const TituloSeccion('Secciones'),
        TarjetaSeccion(
          icono: Icons.today_outlined,
          titulo: 'Lo de hoy',
          texto: 'Qué ha pasado hoy, explicado fácil.',
          alTocar: () => irA(Pestana.hoy),
        ),
        if (eleccion != null)
          TarjetaSeccion(
            icono: Icons.map_outlined,
            titulo: 'Mapa de resultados',
            texto:
                'Las elecciones en un mapa de España. Busca tu pueblo y mira '
                'quién sale elegido en tu provincia.',
            alTocar: () => abrir(ProvinciasScreen(eleccion)),
          ),
        TarjetaSeccion(
          icono: Icons.gavel_outlined,
          titulo: 'Leyes y votaciones',
          texto: 'Qué se aprueba y quién vota qué.',
          alTocar: () => abrir(const PantallaSeccion(child: LeyesScreen())),
        ),
        TarjetaSeccion(
          icono: Icons.history_edu_outlined,
          titulo: 'Constitución',
          texto: 'La ley de leyes, artículo a artículo y explicada fácil.',
          alTocar: () => abrir(const ConstitucionScreen()),
        ),
        TarjetaSeccion(
          icono: Icons.explore_outlined,
          titulo: 'Promesas',
          texto: 'Qué prometió cada partido y si lo cumple.',
          alTocar: () => abrir(const PantallaSeccion(child: RumboScreen())),
        ),
        TarjetaSeccion(
          icono: Icons.groups_outlined,
          titulo: 'Partidos',
          texto: 'Quién es quién y qué propone cada uno.',
          alTocar: () => abrir(const PartidosScreen()),
        ),
        TarjetaSeccion(
          icono: Icons.menu_book_outlined,
          titulo: 'Bitácora',
          texto: 'Todo lo que ya ha pasado, por fechas, con buscador.',
          alTocar: () => irA(Pestana.buscar),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.help_outline),
          label: const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(
              '¿Primera vez? Te enseñamos la app en un minuto',
              textAlign: TextAlign.center,
            ),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: t.texto,
            side: BorderSide(color: t.linea, width: 2),
          ),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (ctx) =>
                  TutorialScreen(alTerminar: () => Navigator.of(ctx).pop()),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tarjeta grande de una sección: icono, nombre y para qué sirve.
class TarjetaSeccion extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String texto;
  final VoidCallback alTocar;
  const TarjetaSeccion({
    super.key,
    required this.icono,
    required this.titulo,
    required this.texto,
    required this.alTocar,
  });

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Semantics(
          button: true,
          label: '$titulo. $texto',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: alTocar,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(icono, size: 30, color: t.acento),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titulo,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            texto,
                            style: TextStyle(fontSize: 15, color: t.suave),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: t.suave),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Envuelve una sección que se abre desde el inicio, con un botón claro
/// para volver («‹ Inicio») en vez de una flecha sola.
class PantallaSeccion extends StatelessWidget {
  final Widget child;
  const PantallaSeccion({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leadingWidth: 120, leading: const BotonVolver('Inicio')),
      body: child,
    );
  }
}

/// Botón de volver con texto, más fácil de entender que una flecha sola.
class BotonVolver extends StatelessWidget {
  final String texto;
  const BotonVolver(this.texto, {super.key});

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      style: TextButton.styleFrom(foregroundColor: Tinta.of(context).texto),
      icon: const Icon(Icons.chevron_left, size: 28),
      label: Text(
        texto,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      onPressed: () => Navigator.of(context).maybePop(),
    );
  }
}

/// Aviso de versión nueva de la app, con su botón para descargarla.
/// Sale arriba del todo en el inicio, que es lo primero que se ve.
class AvisoVersionNueva extends StatelessWidget {
  const AvisoVersionNueva({super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final tt = Theme.of(context).textTheme;
    if (st.versionNueva == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hay una versión nueva de la app', style: tt.titleMedium),
              const SizedBox(height: 4),
              const Text(
                'Descárgala e instálala encima de esta: no pierdes '
                'nada de lo que tienes.',
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: st.descartarVersion,
                    child: const Text('Ahora no'),
                  ),
                  FilledButton.icon(
                    icon: const Icon(Icons.download),
                    label: const Text('Descargar'),
                    onPressed: () => abrirEnlace(context, st.versionNueva!.url),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
