import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../territorios.dart';
import '../theme.dart';
import 'territorios_screen.dart';
import '../widgets/comunes.dart';
import '../widgets/hecho_card.dart';

class HoyScreen extends StatelessWidget {
  const HoyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final entradas = st.datos?.entradas ?? [];
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    if (entradas.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final e = entradas.first;
    final zonas = st.territoriosSeguidos;
    final hechos = [
      for (final h in e.hechos)
        if (interesa(h.territorios, zonas)) h,
    ];
    return RefreshIndicator(
      onRefresh: st.actualizar,
      child: ListView(
        padding: margenLista(context),
        children: [
          if (st.versionNueva != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hay una versión nueva de la app',
                      style: tt.titleMedium,
                    ),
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
                          onPressed: () =>
                              abrirEnlace(context, st.versionNueva!.url),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            'ENTRADA Nº ${e.numero}',
            style: TextStyle(
              letterSpacing: 2,
              fontWeight: FontWeight.w800,
              color: t.acento,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(fechaLarga(e.fecha), style: tt.headlineMedium),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: t.acento, width: 3)),
            ),
            child: Text(
              e.resumen,
              style: tt.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const TerritoriosScreen(),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.place_outlined, size: 18, color: t.suave),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      zonas.isEmpty
                          ? 'Viendo: todo'
                          : 'Viendo: ${[if (zonas.contains(todoElPais)) 'todo el país', ...zonas.where((z) => z != todoElPais).map(nombreTerritorio)].join(', ')}',
                      style: TextStyle(color: t.suave, fontSize: 14),
                    ),
                  ),
                  Text(
                    'Cambiar',
                    style: TextStyle(
                      color: t.acento,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final h in hechos) ...[HechoCard(h), const SizedBox(height: 12)],
          if (hechos.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Hoy no hay nada que afecte en concreto a tu zona. Puedes ver '
                'todo con «Cambiar».',
                textAlign: TextAlign.center,
                style: tt.bodyLarge,
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'Solo publicamos hechos oficiales o confirmados por varios medios '
            'de distintas líneas. Nada de rumores.',
            textAlign: TextAlign.center,
            style: TextStyle(color: t.suave, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
