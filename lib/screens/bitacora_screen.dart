import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../busqueda.dart';
import '../models.dart';
import '../territorios.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/hecho_card.dart';

/// Histórico con buscador: entiende frases, temas, partidos y épocas, y
/// tiene filtros y subfiltros a mano.
class BitacoraScreen extends StatefulWidget {
  const BitacoraScreen({super.key});

  @override
  State<BitacoraScreen> createState() => _BitacoraScreenState();
}

class _BitacoraScreenState extends State<BitacoraScreen> {
  final _ctrl = TextEditingController();
  Filtros _manual = Filtros();
  String _frase = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Filtros _combinar(Filtros a, Filtros b) => Filtros()
    ..tipos = {...a.tipos, ...b.tipos}
    ..temas = {...a.temas, ...b.temas}
    ..partidos = {...a.partidos, ...b.partidos}
    ..territorios = {...a.territorios, ...b.territorios}
    ..sello = a.sello ?? b.sello
    ..desde = a.desde ?? b.desde
    ..hasta = a.hasta ?? b.hasta;

  @override
  Widget build(BuildContext context) {
    final d = AppScope.of(context).datos;
    if (d == null) return const SizedBox.shrink();
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    final buscador = Buscador(d);
    final interp = buscador.interpretar(_frase);
    final filtros = _combinar(_manual, interp.filtros);
    final buscando = _frase.trim().isNotEmpty || !_manual.vacios;
    final resultados = buscando
        ? buscador.buscar(filtros, interp.palabras)
        : <Hecho>[];

    return ListView(
      padding: margenLista(context),
      children: [
        Text('Bitácora', style: tt.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Todo lo ocurrido desde las elecciones del 29 de noviembre de 2026. '
          'Pregunta como lo dirías: «qué pasó con el PSOE», «Senado», '
          '«vivienda con Rajoy».',
          style: TextStyle(color: t.suave, fontSize: 16),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar en la Bitácora',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _frase.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Borrar',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() {
                            _ctrl.clear();
                            _frase = '';
                          }),
                        ),
                  filled: true,
                  fillColor: t.hoja,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: t.linea),
                  ),
                ),
                onChanged: (v) => setState(() => _frase = v),
              ),
            ),
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: !_manual.vacios,
              child: IconButton.filledTonal(
                tooltip: 'Filtros',
                iconSize: 26,
                icon: const Icon(Icons.tune),
                onPressed: () async {
                  final r = await showModalBottomSheet<Filtros>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    builder: (_) =>
                        _HojaFiltros(datos: d, inicial: _manual.copia()),
                  );
                  if (r != null) setState(() => _manual = r);
                },
              ),
            ),
          ],
        ),
        if (interp.explicacion.isNotEmpty || !_manual.vacios) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Buscando:',
                style: TextStyle(color: t.suave, fontWeight: FontWeight.w700),
              ),
              for (final e in interp.explicacion)
                Chip(label: Text(e), visualDensity: VisualDensity.compact),
              for (final c in _chipsManual(d))
                InputChip(
                  label: Text(c.$1),
                  visualDensity: VisualDensity.compact,
                  onDeleted: () => setState(c.$2),
                ),
            ],
          ),
        ],
        if (!buscando)
          ..._porEntradas(d)
        else ...[
          TituloSeccion(
            '${resultados.length} '
            '${resultados.length == 1 ? 'resultado' : 'resultados'}',
          ),
          if (resultados.isEmpty)
            Vacio(
              icono: Icons.search_off,
              titulo: 'No hay nada con esa búsqueda',
              texto:
                  'De momento la Bitácora empieza el 29 de noviembre de 2026. '
                  'Iremos añadiendo legislaturas anteriores.',
            ),
          for (final h in resultados) ...[
            HechoCard(h, mostrarFecha: true),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }

  List<(String, VoidCallback)> _chipsManual(Datos d) => [
    for (final x in _manual.tipos)
      (nombresTipo[x] ?? x, () => _manual.tipos.remove(x)),
    for (final x in _manual.temas)
      (d.temas.tema(x)?.nombre ?? x, () => _manual.temas.remove(x)),
    for (final x in _manual.partidos)
      (d.congreso.partido(x)?.nombre ?? x, () => _manual.partidos.remove(x)),
    for (final x in _manual.territorios)
      ('En ${nombreTerritorio(x)}', () => _manual.territorios.remove(x)),
    if (_manual.sello != null)
      (
        _manual.sello == 'oficial' ? 'Solo oficial' : 'Solo contrastado',
        () => _manual.sello = null,
      ),
    if (_manual.desde != null || _manual.hasta != null)
      (
        _manual.periodo != null
            ? d.temas.periodos.firstWhere((p) => p.id == _manual.periodo).nombre
            : '${_manual.desde == null ? '…' : fechaCorta(_manual.desde!)} – '
                  '${_manual.hasta == null ? 'hoy' : fechaCorta(_manual.hasta!)}',
        () {
          _manual.desde = null;
          _manual.hasta = null;
          _manual.periodo = null;
        },
      ),
  ];

  List<Widget> _porEntradas(Datos d) => [
    for (final e in d.entradas) ...[
      TituloSeccion('Entrada nº ${e.numero} · ${fechaCorta(e.fecha)}'),
      for (final h in e.hechos) ...[HechoCard(h), const SizedBox(height: 10)],
    ],
  ];
}

/// Hoja de filtros y subfiltros.
class _HojaFiltros extends StatefulWidget {
  final Datos datos;
  final Filtros inicial;
  const _HojaFiltros({required this.datos, required this.inicial});

  @override
  State<_HojaFiltros> createState() => _HojaFiltrosState();
}

class _HojaFiltrosState extends State<_HojaFiltros> {
  late Filtros f = widget.inicial;
  bool _todosPartidos = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.datos;
    final t = Tinta.of(context);
    final partidos = d.congreso.partidos.where(
      (p) => _todosPartidos || p.conEscano || f.partidos.contains(p.id),
    );

    Widget chip(String texto, bool sel, VoidCallback onTap, {Widget? avatar}) =>
        FilterChip(
          avatar: avatar,
          label: Text(texto),
          selected: sel,
          onSelected: (_) => setState(onTap),
        );

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
            child: Row(
              children: [
                Text(
                  'Filtros',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() => f = Filtros()),
                  child: const Text('Quitar todos'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: margenLista(context, 16, 0, 16),
              children: [
                const TituloSeccion('Tipo'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final e in nombresTipo.entries)
                      chip(
                        e.value,
                        f.tipos.contains(e.key),
                        () => f.tipos.contains(e.key)
                            ? f.tipos.remove(e.key)
                            : f.tipos.add(e.key),
                      ),
                  ],
                ),
                const TituloSeccion('Tema'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final tm in d.temas.temas)
                      chip(
                        tm.nombre,
                        f.temas.contains(tm.id),
                        () => f.temas.contains(tm.id)
                            ? f.temas.remove(tm.id)
                            : f.temas.add(tm.id),
                      ),
                  ],
                ),
                for (final tm in d.temas.temas.where(
                  (tm) =>
                      tm.subtemas.isNotEmpty &&
                      (f.temas.contains(tm.id) ||
                          tm.subtemas.any((s) => f.temas.contains(s.id))),
                )) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 6),
                    child: Text(
                      'Dentro de ${tm.nombre}',
                      style: TextStyle(
                        color: t.suave,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final st in tm.subtemas)
                        chip(
                          st.nombre,
                          f.temas.contains(st.id),
                          () => f.temas.contains(st.id)
                              ? f.temas.remove(st.id)
                              : f.temas.add(st.id),
                        ),
                    ],
                  ),
                ],
                TituloSeccion('Partido'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in partidos)
                      chip(
                        p.nombre,
                        f.partidos.contains(p.id),
                        () => f.partidos.contains(p.id)
                            ? f.partidos.remove(p.id)
                            : f.partidos.add(p.id),
                        avatar: CircleAvatar(
                          backgroundColor: colorHex(p.color),
                          radius: 6,
                        ),
                      ),
                  ],
                ),
                if (!_todosPartidos)
                  TextButton(
                    onPressed: () => setState(() => _todosPartidos = true),
                    child: Text(
                      'Ver también los ${d.congreso.partidos.where((p) => !p.conEscano).length} sin escaño',
                    ),
                  ),
                const TituloSeccion('Zona afectada'),
                Text(
                  'Solo lo que afecta en concreto a esa zona. Lo que afecta a '
                  'todo el país sale sin este filtro.',
                  style: TextStyle(color: t.suave),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final c in comunidades)
                      chip(
                        c.nombre,
                        f.territorios.contains(c.id),
                        () => f.territorios.contains(c.id)
                            ? f.territorios.remove(c.id)
                            : f.territorios.add(c.id),
                      ),
                  ],
                ),
                for (final c in comunidades.where(
                  (c) =>
                      !c.uniprovincial &&
                      (f.territorios.contains(c.id) ||
                          c.provincias.any(
                            (p) => f.territorios.contains(p.id),
                          )),
                )) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 6),
                    child: Text(
                      'Dentro de ${c.nombre}',
                      style: TextStyle(
                        color: t.suave,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final p in c.provincias)
                        chip(
                          p.nombre,
                          f.territorios.contains(p.id),
                          () => f.territorios.contains(p.id)
                              ? f.territorios.remove(p.id)
                              : f.territorios.add(p.id),
                        ),
                    ],
                  ),
                ],
                const TituloSeccion('Época'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in d.temas.periodos.reversed)
                      chip(p.presidente, f.periodo == p.id, () {
                        if (f.periodo == p.id) {
                          f.periodo = null;
                          f.desde = null;
                          f.hasta = null;
                        } else {
                          f.periodo = p.id;
                          f.desde = p.desde;
                          f.hasta = p.hasta;
                        }
                      }),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.date_range),
                  label: Text(
                    f.desde == null && f.hasta == null
                        ? 'Elegir fechas'
                        : '${f.desde == null ? '…' : fechaCorta(f.desde!)} – '
                              '${f.hasta == null ? 'hoy' : fechaCorta(f.hasta!)}',
                  ),
                  onPressed: () async {
                    final r = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(1977),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                      locale: const Locale('es', 'ES'),
                    );
                    if (r != null) {
                      setState(() {
                        f.periodo = null;
                        f.desde = r.start;
                        f.hasta = r.end;
                      });
                    }
                  },
                ),
                const TituloSeccion('Origen'),
                Wrap(
                  spacing: 6,
                  children: [
                    chip(
                      'Solo oficial',
                      f.sello == 'oficial',
                      () => f.sello = f.sello == 'oficial' ? null : 'oficial',
                    ),
                    chip(
                      'Solo contrastado',
                      f.sello == 'contrastado',
                      () => f.sello = f.sello == 'contrastado'
                          ? null
                          : 'contrastado',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Los filtros se suman a lo que escribas en el buscador.',
                  style: TextStyle(color: t.suave),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () => Navigator.of(context).pop(f),
                child: const Text('Aplicar'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
