import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../screens/hecho_screen.dart';
import '../theme.dart';
import 'comunes.dart';
import 'ilustracion.dart';

class HechoCard extends StatelessWidget {
  final Hecho hecho;
  final bool mostrarFecha;

  /// Las listas largas (buscador, partidos) van sin dibujo, para verlas de un
  /// vistazo.
  final bool conDibujo;
  const HechoCard(
    this.hecho, {
    super.key,
    this.mostrarFecha = false,
    this.conDibujo = true,
  });

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => HechoScreen(hecho))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (conDibujo) IlustracionHecho(hecho),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        iconosTipo[hecho.tipo] ?? Icons.circle_outlined,
                        size: 18,
                        color: t.suave,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        [
                          nombresTipo[hecho.tipo] ?? hecho.tipo,
                          if (mostrarFecha) fechaCorta(hecho.fecha),
                        ].join(' · '),
                        style: TextStyle(
                          fontSize: 14,
                          color: t.suave,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Sello(hecho.sello),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(hecho.titulo, style: tt.titleLarge),
                  const SizedBox(height: 8),
                  Text(hecho.resumen, style: tt.bodyMedium),
                  if (hecho.partidos.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final p in hecho.partidos) PartidoMarca(p),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  EtiquetasTema(hecho),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        '¿Qué significa? · ${hecho.fuentes.length} '
                        '${hecho.fuentes.length == 1 ? 'fuente' : 'fuentes'}',
                        style: TextStyle(
                          color: t.acento,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward, size: 18, color: t.acento),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
