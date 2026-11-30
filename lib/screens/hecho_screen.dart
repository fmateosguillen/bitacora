import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../textos.dart';

class HechoScreen extends StatelessWidget {
  final Hecho hecho;
  const HechoScreen(this.hecho, {super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final t = Tinta.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(nombresTipo[hecho.tipo] ?? tr('Hecho'))),
      body: ListView(
        padding: margenLista(context, 20, 8, 20),
        children: [
          Text(
            fechaLarga(hecho.fecha),
            textAlign: TextAlign.center,
            style: TextStyle(color: t.suave, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Center(child: Sello(hecho.sello, inclinado: false)),
          const SizedBox(height: 12),
          Text(hecho.titulo, style: tt.headlineSmall),
          if (hecho.partidos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final p in hecho.partidos) PartidoMarca(p)],
            ),
          ],
          const SizedBox(height: 12),
          EtiquetasTema(hecho, conEtiquetas: true),
          const TituloSeccion(tr('Qué ha pasado')),
          Text(hecho.resumen, style: tt.bodyLarge),
          const TituloSeccion(tr('¿Y esto qué significa?')),
          Text(hecho.queSignifica, style: tt.bodyLarge),
          const TituloSeccion(tr('Fuentes')),
          Text(
            hecho.sello == 'oficial'
                ? tr('Dato tomado de un documento oficial.')
                : tr('Dato confirmado por varios medios. Cuando se publique el '
                      'documento oficial, lo enlazaremos aquí.'),
            style: tt.bodyMedium?.copyWith(color: t.suave),
          ),
          const SizedBox(height: 4),
          ListaFuentes(hecho.fuentes),
        ],
      ),
    );
  }
}
