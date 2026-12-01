part of 'elecciones_screen.dart';

// Resultados por zonas: España (mapa y lista), comunidades, provincias y
// pueblos, con un buscador que encuentra cualquiera de ellos.

Partido? _partido(BuildContext context, String id) =>
    AppScope.of(context).datos!.congreso.partido(id);

Color? _colorPartido(BuildContext context, String? id) {
  if (id == null) return null;
  final c = _partido(context, id)?.color ?? '';
  return c.isEmpty ? null : colorHex(c);
}

/// Suma los votos y escaños de varias provincias (una comunidad).
List<ResultadoPartido> _sumar(Eleccion e, Iterable<String> provincias) {
  final votos = <String, int>{};
  final escanos = <String, int>{};
  final nombres = <String, String>{};
  var validos = 0;
  for (final id in provincias) {
    final r = e.provincia(id);
    if (r == null) continue;
    validos += r.votosValidos ?? 0;
    for (final x in r.resultados) {
      votos[x.partido] = (votos[x.partido] ?? 0) + x.votos;
      escanos[x.partido] = (escanos[x.partido] ?? 0) + x.escanos;
      nombres.putIfAbsent(x.partido, () => x.nombre);
    }
  }
  return [
    for (final p in votos.keys)
      ResultadoPartido(
        partido: p,
        nombre: nombres[p]!,
        votos: votos[p]!,
        voto: validos == 0 ? 0 : votos[p]! * 100 / validos,
        escanos: escanos[p]!,
      ),
  ]..sort((a, b) => b.votos.compareTo(a.votos));
}

/// Partido más votado en una provincia.
String? _ganadorProvincia(Eleccion e, String id) {
  final r = e.provincia(id);
  if (r == null || r.resultados.isEmpty) return null;
  return r.resultados.first.partido;
}

/// Resultados de unas elecciones: mapa o lista, y buscador.
class ProvinciasScreen extends StatefulWidget {
  final Eleccion eleccion;
  const ProvinciasScreen(this.eleccion, {super.key});

  @override
  State<ProvinciasScreen> createState() => _ProvinciasScreenState();
}

class _ProvinciasScreenState extends State<ProvinciasScreen> {
  String _q = '';
  bool _verMapa = true;
  final _buscador = TextEditingController();

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final v = p.getBool('resultados_mapa');
      if (v != null && mounted) setState(() => _verMapa = v);
    });
  }

  @override
  void dispose() {
    _buscador.dispose();
    super.dispose();
  }

  void _elegirVista(bool mapa) {
    setState(() => _verMapa = mapa);
    SharedPreferences.getInstance().then(
      (p) => p.setBool('resultados_mapa', mapa),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final tt = Theme.of(context).textTheme;
    final t = Tinta.of(context);
    final e = widget.eleccion;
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
    final buscando = _q.trim().length >= 2;
    return Scaffold(
      appBar: AppBar(title: const Text('Resultados de las elecciones')),
      body: ListView(
        padding: margenLista(context, 16, 8, 16),
        children: [
          Text(e.titulo, style: tt.headlineSmall),
          if (e.nota.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(e.nota, style: tt.bodyMedium?.copyWith(color: t.suave)),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _buscador,
            decoration: InputDecoration(
              labelText: 'Busca tu pueblo, provincia o comunidad',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _q.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Borrar la búsqueda',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _buscador.clear();
                        setState(() => _q = '');
                      },
                    ),
              filled: true,
              fillColor: t.hoja,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: t.linea),
              ),
            ),
            textInputAction: TextInputAction.search,
            onChanged: (v) => setState(() => _q = v),
          ),
          if (buscando)
            _ResultadosBusqueda(e, _q)
          else ...[
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: true,
                  label: Text('Mapa'),
                  icon: Icon(Icons.map_outlined),
                ),
                ButtonSegment(
                  value: false,
                  label: Text('Lista'),
                  icon: Icon(Icons.list),
                ),
              ],
              selected: {_verMapa},
              onSelectionChanged: (s) => _elegirVista(s.first),
            ),
            const SizedBox(height: 12),
            if (_verMapa)
              _MapaEspana(e)
            else ...[
              Text(
                'Cada provincia elige un número fijo de diputados según su '
                'población. Toca una para ver cuántos votos sacó cada partido '
                'y cómo votó cada pueblo.',
                style: tt.bodyLarge,
              ),
              if (mias.isNotEmpty) ...[
                const TituloSeccion('Tu zona'),
                for (final id in mias) _FilaProvincia(e, id),
              ],
              for (final c in comunidades) ...[
                TituloSeccion(c.nombre),
                if (!c.uniprovincial) _EnlaceComunidad(e, c),
                for (final p in c.provincias)
                  if (e.provincia(p.id) != null) _FilaProvincia(e, p.id),
              ],
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.account_balance_outlined),
                label: const Text('Ver el resultado de toda España'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const GobiernoScreen()),
                ),
              ),
            ),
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

class _EnlaceComunidad extends StatelessWidget {
  final Eleccion e;
  final Comunidad c;
  const _EnlaceComunidad(this.e, this.c);

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      icon: const Icon(Icons.chevron_right),
      label: Text('Toda ${c.nombre}'),
      onPressed: () =>
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => ComunidadScreen(e, c))),
    ),
  );
}

/// España por provincias, cada una del color del partido más votado.
class _MapaEspana extends StatelessWidget {
  final Eleccion e;
  final Set<String>? soloProvincias;
  const _MapaEspana(this.e, {this.soloProvincias});

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    return FutureBuilder<MapaEspana>(
      future: Mapas.espana(),
      builder: (context, snap) {
        final m = snap.data;
        if (m == null) {
          return const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final formas = soloProvincias == null
            ? m.provincias
            : m.provincias
                  .where((f) => soloProvincias!.contains(f.id))
                  .toList();
        final limites = soloProvincias == null
            ? m.limites
            : formas
                  .map((f) => f.limites)
                  .reduce((a, b) => a.expandToInclude(b))
                  .inflate(40);
        final ganadores = {
          for (final f in formas) f.id: _ganadorProvincia(e, f.id),
        };
        final enLeyenda = <String>{for (final g in ganadores.values) ?g};
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              decoration: BoxDecoration(
                color: t.hoja,
                border: Border.all(color: t.linea),
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(8),
              child: MapaInteractivo(
                formas: formas,
                limites: limites,
                colorDe: (id) => _colorPartido(context, ganadores[id]),
                sinDatos: t.linea,
                borde: t.hoja,
                bordesGruesos: soloProvincias == null
                    ? m.comunidades
                    : const [],
                recuadro: soloProvincias == null ? m.recuadroCanarias : null,
                recuadros: [
                  for (final r in m.recuadros)
                    if (soloProvincias == null ||
                        soloProvincias!.contains(r.id))
                      r,
                ],
                lineaRecuadro: t.suave,
                descripcion:
                    'Mapa de ${soloProvincias == null ? 'España' : 'la comunidad'} '
                    'por provincias, cada una del color del partido más '
                    'votado. Debajo tienes la misma información en forma de '
                    'lista.',
                alTocar: (f) => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ProvinciaScreen(e, f.id)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Partido más votado en cada provincia',
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                for (final id in enLeyenda)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PuntoPartido(_partido(context, id), size: 16),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _partido(context, id)?.nombreCompleto ?? id,
                          style: tt.bodyMedium,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// «España › Andalucía › Sevilla › Dos Hermanas», cada paso se puede tocar.
class MigasZona extends StatelessWidget {
  final Eleccion e;
  final Comunidad? comunidad;
  final String? provincia;
  const MigasZona(this.e, {super.key, this.comunidad, this.provincia});

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    void ir(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    final pasos = <Widget>[
      _Miga('España', () => ir(ProvinciasScreen(e))),
      if (comunidad != null && !comunidad!.uniprovincial)
        _Miga(comunidad!.nombre, () => ir(ComunidadScreen(e, comunidad!))),
      if (provincia != null)
        _Miga(
          nombreTerritorio(provincia!),
          () => ir(ProvinciaScreen(e, provincia!)),
        ),
    ];
    return Semantics(
      container: true,
      label: 'Dónde estás',
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < pasos.length; i++) ...[
            if (i > 0)
              ExcludeSemantics(
                child: Text('›', style: TextStyle(color: t.suave)),
              ),
            pasos[i],
          ],
        ],
      ),
    );
  }
}

class _Miga extends StatelessWidget {
  final String texto;
  final VoidCallback alTocar;
  const _Miga(this.texto, this.alTocar);

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      minimumSize: const Size(44, 44),
      padding: const EdgeInsets.symmetric(horizontal: 6),
    ),
    onPressed: alTocar,
    child: Text(texto),
  );
}

/// Una fila de votos de un partido, con su barra.
class _FilaVotos extends StatelessWidget {
  final ResultadoPartido x;
  final bool conEscanos;
  const _FilaVotos(this.x, {this.conEscanos = false});

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final p = _partido(context, x.partido);
    final nombre = p?.nombreCompleto ?? x.nombre;
    final escanos = conEscanos
        ? ' · ${x.escanos} ${x.escanos == 1 ? 'escaño' : 'escaños'}'
        : '';
    return Semantics(
      excludeSemantics: true,
      label:
          '$nombre: ${_coma(x.voto)} por ciento, ${_miles(x.votos)} votos'
          '$escanos',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    nombre,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${_coma(x.voto)} %$escanos',
                  style: const TextStyle(fontSize: 16),
                ),
              ],
            ),
            Text(
              '${_miles(x.votos)} votos',
              style: TextStyle(color: t.suave, fontSize: 14),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                height: 10,
                child: Stack(
                  children: [
                    Container(color: t.linea),
                    FractionallySizedBox(
                      widthFactor: (x.voto / 100).clamp(0.0, 1.0),
                      child: RellenoPartido(
                        partidoId: x.partido,
                        color:
                            colorHex(p?.color ?? '') == const Color(0x00000000)
                            ? t.suave
                            : colorHex(p!.color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lista de votos con «ver todos» si hay muchos partidos.
class _ListaVotos extends StatefulWidget {
  final List<ResultadoPartido> resultados;
  final bool conEscanos;
  const _ListaVotos(this.resultados, {this.conEscanos = false});

  @override
  State<_ListaVotos> createState() => _ListaVotosState();
}

class _ListaVotosState extends State<_ListaVotos> {
  bool _todos = false;

  @override
  Widget build(BuildContext context) {
    final rs = widget.resultados;
    final vistos = _todos ? rs : rs.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final x in vistos) _FilaVotos(x, conEscanos: widget.conEscanos),
        if (rs.length > vistos.length)
          OutlinedButton(
            onPressed: () => setState(() => _todos = true),
            child: Text('Ver los ${rs.length} partidos'),
          ),
      ],
    );
  }
}

/// Una comunidad autónoma: sus votos sumados y sus provincias.
class ComunidadScreen extends StatelessWidget {
  final Eleccion e;
  final Comunidad c;
  const ComunidadScreen(this.e, this.c, {super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final t = Tinta.of(context);
    final ids = c.provincias.map((p) => p.id).toSet();
    final suma = _sumar(e, ids);
    final escanos = ids.fold<int>(
      0,
      (s, id) => s + (e.provincia(id)?.escanos ?? 0),
    );
    return Scaffold(
      appBar: AppBar(title: Text(c.nombre)),
      body: ListView(
        padding: margenLista(context, 20, 8, 20),
        children: [
          MigasZona(e),
          Text(c.nombre, style: tt.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'Sus ${c.provincias.length} provincias eligen entre todas '
            '$escanos diputados. Cada provincia reparte los suyos por '
            'separado: aquí ves la suma.',
            style: tt.bodyLarge,
          ),
          const SizedBox(height: 12),
          _MapaEspana(e, soloProvincias: ids),
          const TituloSeccion('Votos en la comunidad'),
          _ListaVotos(suma, conEscanos: true),
          const TituloSeccion('Provincias'),
          for (final p in c.provincias)
            if (e.provincia(p.id) != null) _FilaProvincia(e, p.id),
          if (e.provisional) ...[
            const SizedBox(height: 8),
            Text(
              'Datos provisionales del recuento.',
              style: tt.bodyMedium?.copyWith(color: t.suave),
            ),
          ],
        ],
      ),
    );
  }
}

/// Mapa de los pueblos de una provincia, pintados del partido más votado.
class _MapaYPueblos extends StatefulWidget {
  final Eleccion e;
  final String provincia;
  final String? resaltado;
  const _MapaYPueblos(this.e, this.provincia, {this.resaltado});

  @override
  State<_MapaYPueblos> createState() => _MapaYPueblosState();
}

Future<(MapaProvincia?, VotosMunicipios?)> _cargarMapaYVotos(
  String eleccion,
  String provincia,
) async => (
  await Mapas.provincia(provincia),
  await VotosMunicipios.de(eleccion, provincia),
);

Future<(List<Municipio>, VotosMunicipios?)> _cargarPueblosYVotos(
  String eleccion,
  String provincia,
) async =>
    (await Mapas.municipios(), await VotosMunicipios.de(eleccion, provincia));

class _MapaYPueblosState extends State<_MapaYPueblos> {
  late final _carga = _cargarMapaYVotos(widget.e.id, widget.provincia);

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    final e = widget.e;
    final provincia = widget.provincia;
    final resaltado = widget.resaltado;
    return FutureBuilder<(MapaProvincia?, VotosMunicipios?)>(
      future: _carga,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 160,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final (mapa, votos) = snap.data ?? (null, null);
        if (mapa == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: t.hoja,
                  border: Border.all(color: t.linea),
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(8),
                child: MapaInteractivo(
                  formas: mapa.municipios,
                  limites: mapa.limites,
                  colorDe: (ine) => _colorPartido(
                    context,
                    votos?.porIne[ine]?.ganador?.partido,
                  ),
                  sinDatos: t.hoja,
                  borde: t.texto.withValues(alpha: 0.55),
                  resaltado: resaltado,
                  descripcion:
                      'Mapa de los ${mapa.municipios.length} municipios de '
                      '${nombreTerritorio(provincia)}. Más abajo están en una '
                      'lista con buscador.',
                  alTocar: resaltado != null
                      ? null
                      : (f) => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MunicipioScreen(
                              e,
                              Municipio(f.id, f.nombre, provincia),
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                votos == null
                    ? 'Los votos de cada pueblo todavía no están publicados en '
                          'la app. En cuanto lleguen, cada pueblo saldrá del color '
                          'del partido más votado allí, sin actualizar la app.'
                    : 'Cada pueblo, del color del partido más votado allí.',
                style: tt.bodyMedium?.copyWith(color: t.suave),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Quién sale elegido en la provincia.
class _Diputados extends StatelessWidget {
  final Eleccion e;
  final ResultadoProvincia r;
  const _Diputados(this.e, this.r);

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    final con = r.resultados.where((x) => x.escanos > 0).toList();
    if (con.isEmpty) return const SizedBox.shrink();
    final cs = AppScope.of(context).datos!.candidaturas;
    final listas = cs != null && cs.eleccion == e.id ? cs : null;
    final renuncias = <Renuncia>[
      if (listas != null)
        for (final x in con)
          if (listas.de(r.id, x.partido) case final c?)
            ...listas.renunciasDe(r.id, c),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TituloSeccion('Sus ${r.escanos} diputados'),
        Container(
          decoration: BoxDecoration(
            color: t.hoja,
            border: Border.all(color: t.linea),
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final x in con)
                _DiputadosPartido(
                  partido: x.partido,
                  nombreBoe: x.nombre,
                  escanos: x.escanos,
                  electos:
                      listas?.electos(r.id, x.partido, x.escanos) ?? const [],
                ),
              for (final rn in renuncias)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${rn.nombre} ha renunciado al escaño. ${rn.nota}',
                    style: tt.bodyMedium,
                  ),
                ),
              const Divider(),
              Text(
                listas == null
                    ? 'Las listas son cerradas: entra la gente de cada lista en '
                          'su orden, según los escaños de su partido.'
                    : 'Electos previstos: las listas son cerradas y entran los '
                          'primeros de cada una, en el orden publicado en el BOE. '
                          'Serán oficiales cuando la Junta Electoral Provincial '
                          'los proclame tras el escrutinio. Si alguien renuncia, '
                          'entra el siguiente de su lista.',
                style: tt.bodyMedium?.copyWith(color: t.suave),
              ),
              if (listas != null &&
                  (listas.porProvincia[r.id]?.isNotEmpty ?? false))
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    icon: const Icon(Icons.format_list_numbered),
                    label: const Text('Ver todas las listas de la provincia'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ListasScreen(listas, r.id),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DiputadosPartido extends StatelessWidget {
  final String partido;
  final String nombreBoe;
  final int escanos;
  final List<Electo> electos;
  const _DiputadosPartido({
    required this.partido,
    required this.nombreBoe,
    required this.escanos,
    required this.electos,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final t = Tinta.of(context);
    final nombre = _partido(context, partido)?.nombreCompleto ?? nombreBoe;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: PuntoPartido(_partido(context, partido), size: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  electos.isEmpty
                      ? '$nombre: ${escanos == 1 ? 'el número 1 de su lista' : 'los números 1 a $escanos de su lista'}'
                      : '$nombre · $escanos ${escanos == 1 ? 'escaño' : 'escaños'}',
                  style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                for (final el in electos)
                  Text(
                    el.suplente
                        ? '${el.nombre} (suplente ${el.puesto})'
                        : '${el.puesto}. ${el.nombre}',
                    style: tt.bodyLarge,
                  ),
                if (electos.isNotEmpty && electos.length < escanos)
                  Text(
                    'Faltan nombres en la lista publicada.',
                    style: tt.bodyMedium?.copyWith(color: t.suave),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Todas las listas al Congreso de una provincia, tal como salen en el BOE.
class ListasScreen extends StatelessWidget {
  final Candidaturas listas;
  final String provincia;
  const ListasScreen(this.listas, this.provincia, {super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final t = Tinta.of(context);
    final cs = listas.porProvincia[provincia] ?? const <Candidatura>[];
    return Scaffold(
      appBar: AppBar(title: Text('Listas de ${nombreTerritorio(provincia)}')),
      body: ListView(
        padding: margenLista(context, 20, 8, 20),
        children: [
          Text(
            'Las ${cs.length} candidaturas al Congreso que se presentaron en '
            '${nombreTerritorio(provincia)}, en el orden del BOE.',
            style: tt.bodyLarge,
          ),
          if (listas.nota.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(listas.nota, style: tt.bodyMedium?.copyWith(color: t.suave)),
          ],
          for (final c in cs) ...[
            TituloSeccion(
              c.partido == null
                  ? c.nombre
                  : (_partido(context, c.partido!)?.nombreCompleto ?? c.nombre),
            ),
            if (c.partido != null &&
                normalizar(
                      _partido(context, c.partido!)?.nombreCompleto ?? '',
                    ) !=
                    normalizar(c.nombre))
              Text(
                'En el BOE: ${c.nombre}',
                style: tt.bodyMedium?.copyWith(color: t.suave),
              ),
            for (var i = 0; i < c.titulares.length; i++)
              Text('${i + 1}. ${c.titulares[i]}', style: tt.bodyLarge),
            if (c.suplentes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Suplentes',
                style: tt.bodyMedium?.copyWith(
                  color: t.suave,
                  fontWeight: FontWeight.w700,
                ),
              ),
              for (var i = 0; i < c.suplentes.length; i++)
                Text('${i + 1}. ${c.suplentes[i]}', style: tt.bodyMedium),
            ],
          ],
          if (listas.fuentes.isNotEmpty) ...[
            const TituloSeccion('Fuentes'),
            ListaFuentes(listas.fuentes),
          ],
        ],
      ),
    );
  }
}

/// Los pueblos de una provincia, con buscador.
class _ListaPueblos extends StatefulWidget {
  final Eleccion e;
  final String provincia;
  const _ListaPueblos(this.e, this.provincia);

  @override
  State<_ListaPueblos> createState() => _ListaPueblosState();
}

class _ListaPueblosState extends State<_ListaPueblos> {
  String _q = '';
  bool _todos = false;
  late final _carga = _cargarPueblosYVotos(widget.e.id, widget.provincia);

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    return FutureBuilder<(List<Municipio>, VotosMunicipios?)>(
      future: _carga,
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox(height: 48);
        final (todos, votos) = snap.data!;
        final aqui =
            todos.where((m) => m.provincia == widget.provincia).toList()..sort(
              (a, b) => normalizar(a.nombre).compareTo(normalizar(b.nombre)),
            );
        final q = normalizar(_q.trim());
        final filtrados = q.isEmpty
            ? aqui
            : aqui.where((m) => m.clave.contains(q)).toList();
        final vistos = _todos || q.isNotEmpty
            ? filtrados
            : filtrados.take(20).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText:
                    'Buscar entre los ${aqui.length} pueblos de '
                    '${nombreTerritorio(widget.provincia)}',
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
            const SizedBox(height: 4),
            for (final m in vistos)
              _FilaMunicipio(widget.e, m, votos?.porIne[m.ine]),
            if (q.isNotEmpty && filtrados.isEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text('No hay ningún pueblo con ese nombre aquí.'),
              ),
            if (vistos.length < filtrados.length)
              OutlinedButton(
                onPressed: () => setState(() => _todos = true),
                child: Text('Ver los ${filtrados.length} pueblos'),
              ),
          ],
        );
      },
    );
  }
}

class _FilaMunicipio extends StatelessWidget {
  final Eleccion e;
  final Municipio m;
  final ResultadoMunicipio? votos;
  final bool conProvincia;
  const _FilaMunicipio(this.e, this.m, this.votos, {this.conProvincia = false});

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final g = votos?.ganador;
    final sub = [
      if (conProvincia)
        'Pueblo · ${nombreTerritorio(m.provincia)}'
            '${comunidadDe(m.provincia)?.uniprovincial == false ? ' · ${comunidadDe(m.provincia)!.nombre}' : ''}',
      if (g != null)
        'Más votado: ${_partido(context, g.partido)?.nombreCompleto ?? g.nombre}',
    ].join('\n');
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      minTileHeight: 56,
      leading: g == null
          ? null
          : PuntoPartido(_partido(context, g.partido), size: 14),
      title: Text(
        m.nombreLegible,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
      subtitle: sub.isEmpty
          ? null
          : Text(sub, style: TextStyle(color: t.suave, fontSize: 15)),
      trailing: Icon(Icons.chevron_right, color: t.suave),
      onTap: () =>
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => MunicipioScreen(e, m))),
    );
  }
}

/// Un pueblo: dónde está, cómo votó y de qué provincia salen sus diputados.
class MunicipioScreen extends StatelessWidget {
  final Eleccion e;
  final Municipio m;
  const MunicipioScreen(this.e, this.m, {super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final t = Tinta.of(context);
    final prov = nombreTerritorio(m.provincia);
    final escanos = e.provincia(m.provincia)?.escanos;
    return Scaffold(
      appBar: AppBar(title: Text(m.nombreLegible)),
      body: ListView(
        padding: margenLista(context, 20, 8, 20),
        children: [
          MigasZona(
            e,
            comunidad: comunidadDe(m.provincia),
            provincia: m.provincia,
          ),
          Text(m.nombreLegible, style: tt.headlineSmall),
          Text(
            'Pueblo de la provincia de $prov',
            style: tt.titleMedium?.copyWith(color: t.suave),
          ),
          _MapaYPueblos(e, m.provincia, resaltado: m.ine),
          FutureBuilder<VotosMunicipios?>(
            future: VotosMunicipios.de(e.id, m.provincia),
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const SizedBox(height: 48);
              }
              final v = snap.data?.porIne[m.ine];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TituloSeccion('Cómo votó ${m.nombreLegible}'),
                  if (v == null)
                    Text(
                      'Los votos de este pueblo todavía no están en la app. '
                      'Salen del Ministerio del Interior y aparecerán aquí '
                      'solos, sin actualizar la app.',
                      style: tt.bodyLarge,
                    )
                  else if (v.resultados.isEmpty)
                    Text(
                      'Sin datos: la mesa de este pueblo aún no estaba '
                      'escrutada en el recuento provisional. Saldrá cuando '
                      'se publiquen los resultados definitivos.',
                      style: tt.bodyLarge,
                    )
                  else ...[
                    if (v.participacion != null)
                      Text(
                        'Participación: ${_coma(v.participacion!)} %',
                        style: tt.bodyMedium,
                      ),
                    if (v.votosValidos != null)
                      Text(
                        'Votos válidos: ${_miles(v.votosValidos!)}',
                        style: tt.bodyMedium,
                      ),
                    const SizedBox(height: 4),
                    _ListaVotos(v.resultados),
                    if (snap.data!.nota.isNotEmpty)
                      Text(
                        snap.data!.nota,
                        style: tt.bodyMedium?.copyWith(color: t.suave),
                      ),
                  ],
                  if (snap.data?.fuentes.isNotEmpty ?? false) ...[
                    const TituloSeccion('Fuentes'),
                    ListaFuentes(snap.data!.fuentes),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: t.hoja,
              border: Border.all(color: t.acento, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '¿Qué diputados salen de aquí?',
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Los diputados no se eligen por pueblo, sino por provincia. '
                  '${m.nombreLegible} vota junto al resto de $prov'
                  '${escanos == null ? '.' : ', que elige $escanos.'}',
                  style: tt.bodyLarge,
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 48),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProvinciaScreen(e, m.provincia),
                    ),
                  ),
                  child: Text('Ver los diputados de $prov'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lo que encuentra el buscador: comunidades, provincias y pueblos.
class _ResultadosBusqueda extends StatelessWidget {
  final Eleccion e;
  final String q;
  const _ResultadosBusqueda(this.e, this.q);

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    final n = normalizar(q.trim());
    int puesto(String clave) => clave.startsWith(n)
        ? 0
        : clave.contains(' $n')
        ? 1
        : clave.contains(n)
        ? 2
        : -1;
    final coms = [
      for (final c in comunidades)
        if (!c.uniprovincial &&
            [c.nombre, ...c.alias].any((x) => puesto(normalizar(x)) >= 0))
          c,
    ];
    final provs = [
      for (final c in comunidades)
        for (final p in c.provincias)
          if (e.provincia(p.id) != null &&
              [p.nombre, ...p.alias].any((x) => puesto(normalizar(x)) >= 0))
            p,
    ];
    return FutureBuilder<List<Municipio>>(
      future: Mapas.municipios(),
      builder: (context, snap) {
        final pueblos =
            (snap.data ?? const <Municipio>[])
                .where((m) => puesto(m.clave) >= 0)
                .toList()
              ..sort((a, b) {
                final d = puesto(a.clave).compareTo(puesto(b.clave));
                return d != 0 ? d : a.clave.compareTo(b.clave);
              });
        final total = coms.length + provs.length + pueblos.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 4),
            Text(
              'Da igual escribir con o sin tildes y mayúsculas.',
              style: tt.bodyMedium?.copyWith(color: t.suave),
            ),
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  total == 0
                      ? (snap.hasData
                            ? 'No hay ninguna zona con ese nombre.'
                            : 'Buscando…')
                      : total == 1
                      ? '1 resultado'
                      : '$total resultados',
                  style: tt.bodyLarge,
                ),
              ),
            ),
            for (final c in coms)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                minTileHeight: 56,
                title: Text(
                  c.nombre,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Comunidad autónoma · ${c.provincias.length} provincias',
                  style: TextStyle(color: t.suave, fontSize: 15),
                ),
                trailing: Icon(Icons.chevron_right, color: t.suave),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ComunidadScreen(e, c)),
                ),
              ),
            for (final p in provs)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                minTileHeight: 56,
                title: Text(
                  p.nombre,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  comunidadDe(p.id)?.uniprovincial ?? true
                      ? 'Provincia y comunidad autónoma'
                      : 'Provincia · ${comunidadDe(p.id)!.nombre}',
                  style: TextStyle(color: t.suave, fontSize: 15),
                ),
                trailing: Icon(Icons.chevron_right, color: t.suave),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ProvinciaScreen(e, p.id)),
                ),
              ),
            for (final m in pueblos.take(50))
              _FilaMunicipio(e, m, null, conProvincia: true),
            if (pueblos.length > 50)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  'Hay ${pueblos.length} pueblos con ese nombre. Escribe un '
                  'poco más para afinar.',
                  style: tt.bodyMedium?.copyWith(color: t.suave),
                ),
              ),
          ],
        );
      },
    );
  }
}
