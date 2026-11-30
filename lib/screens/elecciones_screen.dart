import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../territorios.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'gobierno_screen.dart';

String _miles(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

String _coma(double v) => v.toStringAsFixed(2).replaceAll('.', ',');

/// Resultados de unas elecciones, provincia a provincia.
class ProvinciasScreen extends StatelessWidget {
  final Eleccion eleccion;
  const ProvinciasScreen(this.eleccion, {super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final tt = Theme.of(context).textTheme;
    final t = Tinta.of(context);
    final e = eleccion;
    final mias = <String>{
      for (final id in st.territoriosSeguidos)
        if (e.provincia(id) != null)
          id
        else
          ...?comunidades
              .where((c) => c.id == id)
              .firstOrNull
              ?.provincias
              .map((p) => p.id),
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Resultados por provincia')),
      body: ListView(
        padding: margenLista(context, 16, 8, 16),
        children: [
          Text(e.titulo, style: tt.headlineSmall),
          if (e.nota.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(e.nota, style: tt.bodyMedium?.copyWith(color: t.suave)),
          ],
          const SizedBox(height: 8),
          Text(
            'Cada provincia elige un número fijo de diputados según su '
            'población. Toca una para ver cuántos votos sacó cada partido.',
            style: tt.bodyLarge,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.account_balance_outlined),
              label: const Text('Ver el resultado de toda España'),
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const GobiernoScreen())),
            ),
          ),
          if (mias.isNotEmpty) ...[
            const TituloSeccion('Tu zona'),
            for (final id in mias) _FilaProvincia(e, id),
          ],
          for (final c in comunidades) ...[
            TituloSeccion(c.nombre),
            for (final p in c.provincias)
              if (e.provincia(p.id) != null) _FilaProvincia(e, p.id),
          ],
          if (e.fuentes.isNotEmpty) ...[
            const TituloSeccion('Fuentes'),
            ListaFuentes(e.fuentes),
          ],
        ],
      ),
    );
  }
}

class _FilaProvincia extends StatelessWidget {
  final Eleccion e;
  final String id;
  const _FilaProvincia(this.e, this.id);

  @override
  Widget build(BuildContext context) {
    final r = e.provincia(id)!;
    final c = AppScope.of(context).datos!.congreso;
    final t = Tinta.of(context);
    final conEscano = r.resultados.where((x) => x.escanos > 0).toList();
    final resumen = conEscano.isEmpty
        ? 'Sin datos todavía'
        : conEscano
              .map(
                (x) =>
                    '${c.partido(x.partido)?.nombre ?? x.nombre} ${x.escanos}',
              )
              .join(' · ');
    return Semantics(
      button: true,
      label: '${nombreTerritorio(id)}, ${r.escanos} diputados. $resumen',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => ProvinciaScreen(e, id))),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      nombreTerritorio(id),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${r.escanos} ${r.escanos == 1 ? 'diputado' : 'diputados'}',
                    style: TextStyle(color: t.suave, fontSize: 14),
                  ),
                  Icon(Icons.chevron_right, color: t.suave),
                ],
              ),
              const SizedBox(height: 4),
              _BarraProvincia(r, alto: 10),
              const SizedBox(height: 4),
              Text(resumen, style: TextStyle(color: t.suave, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Una casilla por escaño, del color del partido que lo ganó.
class _BarraProvincia extends StatelessWidget {
  final ResultadoProvincia r;
  final double alto;
  const _BarraProvincia(this.r, {this.alto = 22});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context).datos!.congreso;
    final t = Tinta.of(context);
    final asignados = r.resultados.fold<int>(0, (s, x) => s + x.escanos);
    final daltonismo = AppScope.of(context).daltonismo;
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: alto,
        child: Row(
          children: [
            for (final x in r.resultados.where((x) => x.escanos > 0))
              for (var i = 0; i < x.escanos; i++)
                Expanded(
                  child: Padding(
                    // Modo daltonismo: hueco más ancho entre partidos y trama.
                    padding: EdgeInsets.only(
                      right: daltonismo && i == x.escanos - 1 ? 4 : 1,
                    ),
                    child: RellenoPartido(
                      partidoId: x.partido,
                      color: colorHex(c.partido(x.partido)?.color ?? ''),
                    ),
                  ),
                ),
            for (var i = asignados; i < r.escanos; i++)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(right: 1),
                  color: t.linea,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ProvinciaScreen extends StatelessWidget {
  final Eleccion e;
  final String id;
  const ProvinciaScreen(this.e, this.id, {super.key});

  @override
  Widget build(BuildContext context) {
    final r = e.provincia(id)!;
    final c = AppScope.of(context).datos!.congreso;
    final tt = Theme.of(context).textTheme;
    final t = Tinta.of(context);
    final com = comunidadDe(id);
    return Scaffold(
      appBar: AppBar(title: Text(nombreTerritorio(id))),
      body: ListView(
        padding: margenLista(context, 20, 8, 20),
        children: [
          Text(nombreTerritorio(id), style: tt.headlineSmall),
          if (com != null && !com.uniprovincial)
            Text(com.nombre, style: tt.titleMedium?.copyWith(color: t.suave)),
          const SizedBox(height: 8),
          Text(
            'Elige ${r.escanos} ${r.escanos == 1 ? 'diputado' : 'diputados'} '
            'de los 350 del Congreso.',
            style: tt.bodyLarge,
          ),
          const SizedBox(height: 12),
          Semantics(
            excludeSemantics: true,
            label:
                'Reparto de los ${r.escanos} escaños de la provincia: '
                '${r.resultados.where((x) => x.escanos > 0).map((x) => '${c.partido(x.partido)?.nombre ?? x.nombre}, ${x.escanos}').join('; ')}.',
            child: _BarraProvincia(r),
          ),
          const SizedBox(height: 10),
          if (r.escrutado != null)
            Text('Escrutado: ${_coma(r.escrutado!)} %', style: tt.bodyMedium),
          if (r.participacion != null)
            Text(
              'Participación: ${_coma(r.participacion!)} %',
              style: tt.bodyMedium,
            ),
          if (r.votosValidos != null)
            Text(
              'Votos válidos: ${_miles(r.votosValidos!)}',
              style: tt.bodyMedium,
            ),
          if (e.provisional) ...[
            const SizedBox(height: 8),
            Text(
              'Datos provisionales del recuento. Cuando la Junta Electoral '
              'publique los definitivos en el BOE, se actualizan solos.',
              style: tt.bodyMedium?.copyWith(color: t.suave),
            ),
          ],
          const TituloSeccion('Votos por partido'),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                const Expanded(child: SizedBox()),
                SizedBox(
                  width: 52,
                  child: Text(
                    'Escaños',
                    textAlign: TextAlign.right,
                    style: TextStyle(color: t.suave, fontSize: 12),
                  ),
                ),
                SizedBox(
                  width: 72,
                  child: Text(
                    '% voto',
                    textAlign: TextAlign.right,
                    style: TextStyle(color: t.suave, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          for (final x in r.resultados)
            Semantics(
              label:
                  '${c.partido(x.partido)?.nombre ?? x.nombre}: '
                  '${x.escanos} escaños, ${_coma(x.voto)} por ciento, '
                  '${_miles(x.votos)} votos',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    PuntoPartido(c.partido(x.partido)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.partido(x.partido)?.nombreCompleto ?? x.nombre,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (c.partido(x.partido) != null &&
                              x.nombre.toUpperCase() !=
                                  c.partido(x.partido)!.nombre.toUpperCase())
                            Text(
                              'Se presentó como «${x.nombre}»',
                              style: TextStyle(color: t.suave, fontSize: 13),
                            ),
                          Text(
                            '${_miles(x.votos)} votos',
                            style: TextStyle(color: t.suave, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 52,
                      child: Text(
                        '${x.escanos}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 72,
                      child: Text(
                        '${_coma(x.voto)} %',
                        textAlign: TextAlign.right,
                        style: TextStyle(color: t.suave, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (e.fuentes.isNotEmpty) ...[
            const TituloSeccion('Fuentes'),
            ListaFuentes(e.fuentes),
          ],
        ],
      ),
    );
  }
}
