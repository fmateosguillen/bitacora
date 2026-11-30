import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../textos.dart';

const _estadosLey = {
  'tramite': tr('En trámite'),
  'aprobada': tr('Aprobada'),
  'publicada': 'En el BOE',
};
const _votos = {'si': tr('A favor'), 'no': tr('En contra'), 'abst': tr('Abstención')};

class LeyesScreen extends StatelessWidget {
  const LeyesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final leyes = AppScope.of(context).datos?.leyes;
    if (leyes == null) return const SizedBox.shrink();
    return ListView(
      padding: margenLista(context),
      children: [
        Text(tr('Leyes'), style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          tr('Lo que se vota y se aprueba, explicado en español normal.'),
          style: TextStyle(color: Tinta.of(context).suave, fontSize: 16),
        ),
        const SizedBox(height: 16),
        if (leyes.leyes.isEmpty)
          Vacio(
            icono: Icons.gavel_outlined,
            titulo: tr('Aún no hay leyes nuevas'),
            texto: leyes.vacio,
          )
        else
          for (final l in leyes.leyes) ...[
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                title: Text(
                  l.titulo,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(_estadosLey[l.estado] ?? l.estado),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => LeyScreen(l))),
              ),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class LeyScreen extends StatelessWidget {
  final Ley ley;
  const LeyScreen(this.ley, {super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final v = ley.votacion;
    return Scaffold(
      appBar: AppBar(title: const Text(tr('Ley'))),
      body: ListView(
        padding: margenLista(context, 20, 8, 20),
        children: [
          Text(ley.titulo, style: tt.headlineSmall),
          const TituloSeccion(tr('El BOE en español normal')),
          Text(ley.enEspanolNormal, style: tt.bodyLarge),
          const TituloSeccion(tr('A quién afecta')),
          Text(ley.aQuienAfecta, style: tt.bodyLarge),
          if (v != null) ...[
            const TituloSeccion(tr('Cómo se votó')),
            Text(
              '${v.aFavor} a favor · ${v.enContra} en contra · '
              '${v.abstencion} abstenciones',
              style: tt.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final e in v.porPartido.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    PartidoMarca(e.key),
                    const SizedBox(width: 10),
                    Text(_votos[e.value] ?? e.value, style: tt.bodyMedium),
                  ],
                ),
              ),
          ],
          if (ley.posturas.isNotEmpty) ...[
            const TituloSeccion(tr('Por qué votó así cada partido')),
            for (final p in ley.posturas) ...[
              Row(
                children: [
                  PartidoMarca(p.partido),
                  const SizedBox(width: 8),
                  Text(_votos[p.voto] ?? p.voto, style: tt.labelLarge),
                ],
              ),
              const SizedBox(height: 6),
              Text(p.porQue, style: tt.bodyMedium),
              const SizedBox(height: 14),
            ],
          ],
          const TituloSeccion(tr('Fuentes')),
          ListaFuentes(ley.fuentes),
        ],
      ),
    );
  }
}
