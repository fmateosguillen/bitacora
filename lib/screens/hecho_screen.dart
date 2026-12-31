import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/ilustracion.dart';

class HechoScreen extends StatelessWidget {
  final Hecho hecho;
  const HechoScreen(this.hecho, {super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final t = Tinta.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(nombresTipo[hecho.tipo] ?? 'Hecho')),
      body: ListView(
        padding: margenLista(context, 20, 8, 20),
        children: [
          IlustracionHecho(hecho),
          const SizedBox(height: 12),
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
          const TituloSeccion('Qué ha pasado'),
          Text(hecho.resumen, style: tt.bodyLarge),
          const TituloSeccion('¿Y esto qué significa?'),
          Text(hecho.queSignifica, style: tt.bodyLarge),
          const TituloSeccion('Fuentes'),
          Text(
            notaFuentes(hecho),
            style: tt.bodyMedium?.copyWith(color: t.suave),
          ),
          const SizedBox(height: 4),
          ListaFuentes(hecho.fuentes),
        ],
      ),
    );
  }
}

/// Explica de dónde sale el dato. Solo promete enlazar un documento oficial
/// cuando el hecho dice cuál se espera (`documentoEsperado`): el robot lo
/// busca cada mañana durante un mes y, si sale, lo añade y cambia el sello.
String notaFuentes(Hecho h) {
  if (h.sello == 'oficial') {
    return 'Dato tomado de un documento oficial: es el primer enlace.';
  }
  final protagonista = h.fuentes.any((f) => f.tipo == 'protagonista');
  final base = protagonista
      ? 'Lo ha anunciado el propio protagonista en su canal oficial y lo '
            'cuenta la prensa.'
      : 'Lo cuentan varios medios de líneas editoriales distintas.';
  final doc = h.documentoEsperado?.trim();
  if (doc == null || doc.isEmpty) return base;
  return '$base Falta que se publique $doc. Lo buscamos cada mañana '
      'durante un mes y, si sale, lo enlazaremos aquí.';
}
