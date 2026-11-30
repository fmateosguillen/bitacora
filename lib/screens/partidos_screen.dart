import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/hecho_card.dart';

/// Todos los partidos que se presentaron, con buscador.
class PartidosScreen extends StatefulWidget {
  const PartidosScreen({super.key});

  @override
  State<PartidosScreen> createState() => _PartidosScreenState();
}

class _PartidosScreenState extends State<PartidosScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final t = Tinta.of(context);
    final todos = st.datos!.congreso.partidos;
    final q = _q.toLowerCase();
    final lista = todos
        .where(
          (p) =>
              q.isEmpty ||
              p.nombre.toLowerCase().contains(q) ||
              p.nombreLargo.toLowerCase().contains(q),
        )
        .toList();
    final con = lista.where((p) => p.conEscano).toList();
    final sin = lista.where((p) => !p.conEscano).toList()
      ..sort((a, b) => (b.votos ?? 0).compareTo(a.votos ?? 0));

    return Scaffold(
      appBar: AppBar(title: const Text('Partidos')),
      body: ListView(
        padding: margenLista(context, 16, 4, 16),
        children: [
          Text(
            'Las ${todos.length} candidaturas que se presentaron a las elecciones '
            'del 29 de noviembre. Toca la estrella para seguir a un partido.',
            style: TextStyle(color: t.suave, fontSize: 16),
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: InputDecoration(
              hintText: 'Buscar partido',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: t.hoja,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: t.linea),
              ),
            ),
            onChanged: (v) => setState(() => _q = v),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: Icon(
                todos.every((p) => st.partidosSeguidos.contains(p.id))
                    ? Icons.star
                    : Icons.star_border,
              ),
              label: Text(
                todos.every((p) => st.partidosSeguidos.contains(p.id))
                    ? 'Dejar de seguir a todos'
                    : 'Seguir a todos',
              ),
              onPressed: () => st.alternarTodos(todos.map((p) => p.id)),
            ),
          ),
          if (con.isNotEmpty) ...[
            TituloSeccion('Con escaño en el Congreso (${con.length})'),
            for (final p in con) _FilaPartido(p),
          ],
          if (sin.isNotEmpty) ...[
            TituloSeccion('Sin escaño (${sin.length})'),
            for (final p in sin) _FilaPartido(p),
          ],
          if (lista.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Text(
                'No hay ningún partido con ese nombre.',
                textAlign: TextAlign.center,
                style: TextStyle(color: t.suave),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilaPartido extends StatelessWidget {
  final Partido p;
  const _FilaPartido(this.p);

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final t = Tinta.of(context);
    final sigue = st.partidosSeguidos.contains(p.id);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: PuntoPartido(p, size: 14),
      minLeadingWidth: 16,
      title: Text(
        p.nombreLargo == p.nombre ? p.nombre : '${p.nombre} · ${p.nombreLargo}',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        [
          if (p.conEscano)
            '${p.escanos} ${p.escanos == 1 ? 'escaño' : 'escaños'}',
          if (p.votos != null) '${numero(p.votos!)} votos',
          porcentaje(p.voto),
        ].join(' · '),
        style: TextStyle(color: t.suave),
      ),
      trailing: IconButton(
        tooltip: sigue ? 'Dejar de seguir' : 'Seguir',
        icon: Icon(
          sigue ? Icons.star : Icons.star_border,
          color: sigue ? t.acento : t.suave,
        ),
        onPressed: () => st.alternarPartido(p.id),
      ),
      onTap: () =>
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => PartidoScreen(p))),
    );
  }
}

/// Ficha de un partido.
class PartidoScreen extends StatelessWidget {
  final Partido p;
  const PartidoScreen(this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final d = st.datos!;
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    final sigue = st.partidosSeguidos.contains(p.id);
    final hechos = [
      for (final e in d.entradas)
        for (final h in e.hechos)
          if (h.partidos.contains(p.id)) h,
    ];
    final promesas = d.promesas.partidos
        .where((x) => x.partido == p.id)
        .firstOrNull;
    final dif = p.escanos2023 == null ? null : p.escanos - p.escanos2023!;

    Widget dato(String valor, String etiqueta) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(valor, style: tt.titleLarge),
          Text(etiqueta, style: TextStyle(color: t.suave, fontSize: 14)),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(p.nombre)),
      body: ListView(
        padding: margenLista(context, 20, 8, 20),
        children: [
          Row(
            children: [
              PuntoPartido(p, size: 16),
              const SizedBox(width: 10),
              Expanded(child: Text(p.nombreLargo, style: tt.headlineSmall)),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: Icon(sigue ? Icons.star : Icons.star_border),
            label: Text(
              sigue ? 'Sigues a este partido' : 'Seguir a este partido',
            ),
            onPressed: () => st.alternarPartido(p.id),
          ),
          const TituloSeccion('Elecciones del 29-N'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  dato('${p.escanos}', p.escanos == 1 ? 'escaño' : 'escaños'),
                  if (p.votos != null) dato(numero(p.votos!), 'votos'),
                  dato(porcentaje(p.voto), 'del voto'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            [
              if (dif != null)
                dif == 0
                    ? 'Los mismos escaños que en 2023.'
                    : dif > 0
                    ? '$dif ${dif == 1 ? 'escaño' : 'escaños'} más que en 2023.'
                    : '${-dif} ${dif == -1 ? 'escaño' : 'escaños'} menos que en 2023.',
              if (!p.conEscano) 'No obtuvo ningún diputado.',
              if (d.congreso.provisional) 'Datos provisionales.',
            ].join(' '),
            style: TextStyle(color: t.suave),
          ),
          if (p.descripcion != null) ...[
            const SizedBox(height: 12),
            Text(p.descripcion!, style: tt.bodyLarge),
          ],
          const TituloSeccion('Noticias'),
          if (hechos.isEmpty)
            Text(
              'Todavía no hay noticias verificadas de este partido. '
              'Aparecerán aquí en cuanto las haya.',
              style: TextStyle(color: t.suave),
            )
          else
            for (final h in hechos) ...[
              HechoCard(h, mostrarFecha: true),
              const SizedBox(height: 10),
            ],
          const TituloSeccion('Promesas'),
          Text(
            promesas == null || promesas.promesas.isEmpty
                ? 'Estamos pasando a limpio su programa electoral. Solo publicaremos '
                      'promesas que podamos citar del programa oficial.'
                : '${promesas.promesas.length} promesas en seguimiento. Míralas en la pestaña Rumbo.',
            style: TextStyle(color: t.suave),
          ),
          if (p.fuentes.isNotEmpty || d.congreso.fuentes.isNotEmpty) ...[
            const TituloSeccion('Fuentes'),
            ListaFuentes(p.fuentes.isNotEmpty ? p.fuentes : d.congreso.fuentes),
          ],
        ],
      ),
    );
  }
}
