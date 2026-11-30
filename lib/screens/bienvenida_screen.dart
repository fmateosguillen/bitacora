import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'partidos_screen.dart';
import 'tutorial_screen.dart';

class BienvenidaScreen extends StatelessWidget {
  const BienvenidaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    Widget punto(IconData i, String s) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(i, color: t.acento, size: 26),
          const SizedBox(width: 12),
          Expanded(child: Text(s, style: tt.bodyLarge)),
        ],
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: margenLista(context, 24, 32, 24),
          children: [
            Center(
              child: Icon(Icons.explore_outlined, size: 56, color: t.acento),
            ),
            const SizedBox(height: 12),
            Text(
              'Bitácora',
              textAlign: TextAlign.center,
              style: estiloLogo(context, size: 48),
            ),
            Text(
              'El diario de a bordo de la política española',
              textAlign: TextAlign.center,
              style: tt.titleMedium?.copyWith(color: t.suave),
            ),
            const SizedBox(height: 28),
            punto(
              Icons.today_outlined,
              'Cada día, lo que ha pasado en política explicado en español normal.',
            ),
            punto(
              Icons.verified_outlined,
              'Solo hechos oficiales o confirmados por varios medios. Nada de rumores.',
            ),
            punto(
              Icons.balance_outlined,
              'Todos los partidos por igual. No opinamos: explicamos.',
            ),
            punto(
              Icons.link,
              'Siempre con fuentes, para que puedas comprobarlo tú.',
            ),
            const TituloSeccion('¿Quieres seguir a algún partido?'),
            Text(
              'Es opcional y puedes cambiarlo cuando quieras en Ajustes.',
              style: TextStyle(color: t.suave),
            ),
            const SizedBox(height: 10),
            if (st.datos != null)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final p in st.datos!.congreso.partidos.where(
                    (p) => p.conEscano,
                  ))
                    FilterChip(
                      avatar: PuntoPartido(p),
                      label: Text(p.nombreCompleto),
                      selected: st.partidosSeguidos.contains(p.id),
                      onSelected: (_) => st.alternarPartido(p.id),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            if (st.datos != null)
              TextButton.icon(
                icon: const Icon(Icons.star_border),
                label: const Text('Seguir a todos los que tienen escaño'),
                onPressed: () => st.alternarTodos(
                  st.datos!.congreso.partidos
                      .where((p) => p.conEscano)
                      .map((p) => p.id),
                ),
              ),
            if (st.datos != null)
              TextButton.icon(
                icon: const Icon(Icons.groups_outlined),
                label: Text(
                  'Ver los ${st.datos!.congreso.partidos.length} partidos, también los que no tienen escaño',
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PartidosScreen()),
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (ctx) => TutorialScreen(
                    alTerminar: () {
                      Navigator.of(ctx).pop();
                      st.terminarBienvenida();
                    },
                  ),
                ),
              ),
              child: const Text('Empezar'),
            ),
          ],
        ),
      ),
    );
  }
}
