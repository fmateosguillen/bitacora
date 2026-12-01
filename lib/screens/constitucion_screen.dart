import 'package:material_ui/material_ui.dart';

import '../constitucion.dart';
import '../models.dart' show Fuente;
import '../theme.dart';
import '../widgets/comunes.dart';
import 'inicio_screen.dart' show BotonVolver;

/// La Constitución en tres pasos como mucho: parte → artículo → lectura.
/// O directamente con el buscador.
class ConstitucionScreen extends StatefulWidget {
  const ConstitucionScreen({super.key});

  @override
  State<ConstitucionScreen> createState() => _ConstitucionScreenState();
}

class _ConstitucionScreenState extends State<ConstitucionScreen> {
  Constitucion? _c;
  bool _cargando = true;
  final _ctrl = TextEditingController();
  String _frase = '';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final local = await ConstitucionRepo.local();
    if (!mounted) return;
    setState(() {
      _c = local;
      _cargando = local == null;
    });
    final nueva = await ConstitucionRepo.remoto();
    if (!mounted) return;
    setState(() {
      _c = nueva ?? _c;
      _cargando = false;
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Scaffold(
      appBar: AppBar(leadingWidth: 130, leading: const BotonVolver('Inicio')),
      body: c == null
          ? Center(
              child: _cargando
                  ? const CircularProgressIndicator()
                  : const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No se ha podido cargar la Constitución. Revisa la '
                        'conexión y vuelve a intentarlo.',
                        textAlign: TextAlign.center,
                      ),
                    ),
            )
          : _contenido(context, c),
    );
  }

  Widget _contenido(BuildContext context, Constitucion c) {
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    final resultados = c.buscar(_frase);
    final buscando = _frase.trim().isNotEmpty;
    return ListView(
      padding: margenLista(context, 16, 4, 16),
      children: [
        Text('La Constitución', style: tt.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'La ley más importante de España, de 1978, artículo a artículo y '
          'explicada fácil. El texto oficial sale del BOE.',
          style: TextStyle(color: t.suave, fontSize: 16),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ctrl,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Busca: huelga, vivienda, rey, 49…',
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
        const SizedBox(height: 6),
        Text(
          'Da igual cómo lo escribas: con o sin tildes y mayúsculas.',
          style: TextStyle(color: t.suave, fontSize: 14),
        ),
        if (buscando) ...[
          TituloSeccion(
            '${resultados.length} '
            '${resultados.length == 1 ? 'resultado' : 'resultados'}',
          ),
          if (resultados.isEmpty)
            Vacio(
              icono: Icons.search_off,
              titulo: 'No hay nada con esa búsqueda',
              texto:
                  'Prueba con otra palabra, por ejemplo «trabajo», «elecciones» '
                  'o el número de un artículo.',
            ),
          for (final a in resultados.take(60))
            FilaArticulo(c, a, volver: 'Constitución'),
        ] else ...[
          const SizedBox(height: 12),
          _TarjetaReformas(c),
          const TituloSeccion('Sus partes'),
          for (final p in c.partes) _FilaParte(c, p),
          const SizedBox(height: 8),
          Text(
            'Fuente: ${c.fuente}.',
            style: TextStyle(color: t.suave, fontSize: 14),
          ),
        ],
      ],
    );
  }
}

/// Etiqueta «Reformado». El dorado no tiene contraste suficiente para texto
/// sobre el papel, así que solo se usa en el borde y el icono.
class EtiquetaReformado extends StatelessWidget {
  final String texto;
  const EtiquetaReformado(this.texto, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: t.acento, width: 1.5),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.edit_outlined, size: 14, color: t.acento),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              texto,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: t.texto,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaReformas extends StatelessWidget {
  final Constitucion c;
  const _TarjetaReformas(this.c);

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final anios = c.reformas.map((r) => r.fecha.year).join(', ');
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => ReformasScreen(c))),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.edit_note, size: 32, color: t.acento),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sus ${c.reformas.length} reformas',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Cuándo se cambió y cómo ($anios).',
                      style: TextStyle(color: t.suave, fontSize: 15),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: t.suave),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaParte extends StatelessWidget {
  final Constitucion c;
  final ParteConstitucion p;
  const _FilaParte(this.c, this.p);

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final cambios = c.reformadosEn(p);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => ParteScreen(c, p))),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.nombre,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (p.resumen.isNotEmpty)
                        Text(p.resumen, style: const TextStyle(fontSize: 16)),
                      Text(
                        p.rango(c),
                        style: TextStyle(color: t.suave, fontSize: 15),
                      ),
                      if (cambios > 0) ...[
                        const SizedBox(height: 6),
                        EtiquetaReformado(
                          cambios == 1
                              ? '1 artículo cambiado'
                              : '$cambios artículos cambiados',
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: t.suave),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Una parte (un Título): sus artículos, agrupados por capítulos.
class ParteScreen extends StatelessWidget {
  final Constitucion c;
  final ParteConstitucion p;
  const ParteScreen(this.c, this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    final hijos = <Widget>[];
    String? grupo;
    for (final id in p.articulos) {
      final a = c.articulo(id);
      if (a == null) continue;
      final g = a.ruta.join(' · ');
      if (g.isNotEmpty && g != grupo) {
        hijos.add(TituloSeccion(g));
      }
      grupo = g;
      hijos.add(FilaArticulo(c, a, volver: p.nombre));
    }
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 170,
        leading: const BotonVolver('Constitución'),
      ),
      body: ListView(
        padding: margenLista(context, 16, 4, 16),
        children: [
          Text(p.nombre, style: tt.headlineSmall),
          const SizedBox(height: 4),
          Text(
            '${p.oficial} · ${p.rango(c)}',
            style: TextStyle(color: t.suave, fontSize: 15),
          ),
          if (p.resumen.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(p.resumen, style: tt.bodyLarge),
          ],
          const SizedBox(height: 8),
          ...hijos,
        ],
      ),
    );
  }
}

class FilaArticulo extends StatelessWidget {
  final Constitucion c;
  final Articulo a;

  /// Texto del botón de volver en el artículo: de dónde viene la persona.
  final String volver;
  const FilaArticulo(this.c, this.a, {super.key, required this.volver});

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final r = c.ultimaReforma(a);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ArticuloScreen(c, a, volver: volver),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.titulo,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(a.resumen, style: const TextStyle(fontSize: 16)),
                      if (r != null) ...[
                        const SizedBox(height: 6),
                        EtiquetaReformado('Reformado en ${r.fecha.year}'),
                      ],
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: t.suave),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Un artículo: «Explicado fácil» o «Texto oficial», y su historia.
class ArticuloScreen extends StatefulWidget {
  final Constitucion c;
  final Articulo a;
  final String volver;
  const ArticuloScreen(this.c, this.a, {super.key, required this.volver});

  @override
  State<ArticuloScreen> createState() => _ArticuloScreenState();
}

class _ArticuloScreenState extends State<ArticuloScreen> {
  bool _oficial = false;
  bool _verAntes = false;

  void _ir(Articulo otro) => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => ArticuloScreen(widget.c, otro, volver: widget.volver),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final a = widget.a;
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    final parte = c.parte(a.parte);
    final r = c.ultimaReforma(a);
    final i = c.articulos.indexOf(a);
    final anterior = i > 0 ? c.articulos[i - 1] : null;
    final siguiente = i < c.articulos.length - 1 ? c.articulos[i + 1] : null;

    return Scaffold(
      appBar: AppBar(leadingWidth: 220, leading: BotonVolver(widget.volver)),
      body: ListView(
        padding: margenLista(context, 16, 4, 16),
        children: [
          Text(a.titulo, style: tt.headlineMedium),
          if (r != null) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: EtiquetaReformado('Reformado en ${r.fecha.year}'),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            [parte?.oficial, ...a.ruta].whereType<String>().join(' · '),
            style: TextStyle(color: t.suave, fontSize: 14),
          ),
          const SizedBox(height: 14),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: t.acento.withValues(alpha: 0.22),
              selectedForegroundColor: t.texto,
              foregroundColor: t.texto,
              side: BorderSide(color: t.linea, width: 1.5),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            segments: const [
              ButtonSegment(value: false, label: Text('Explicado fácil')),
              ButtonSegment(value: true, label: Text('Texto oficial')),
            ],
            selected: {_oficial},
            onSelectionChanged: (s) => setState(() => _oficial = s.first),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _oficial
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final p in a.texto)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(p, style: tt.bodyLarge),
                          ),
                      ],
                    )
                  : a.pendiente
                  ? Text(
                      'Este artículo ha cambiado hace poco en el BOE y estamos '
                      'revisando su explicación. Mientras tanto, puedes leer el '
                      'texto oficial.',
                      style: tt.bodyLarge,
                    )
                  : Text(a.explicacion, style: tt.bodyLarge),
            ),
          ),
          if (r != null) ...[
            const TituloSeccion('Último cambio'),
            Container(
              padding: const EdgeInsets.only(left: 12),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: t.acento, width: 4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.nombre, style: tt.titleMedium),
                  Text(
                    'Publicada en el BOE el ${fechaLarga(r.fecha).toLowerCase()}',
                    style: TextStyle(color: t.suave, fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                  if (r.cambio.isNotEmpty) Text(r.cambio, style: tt.bodyLarge),
                  if (r.como.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      r.como,
                      style: tt.bodyMedium?.copyWith(color: t.suave),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: t.texto),
              icon: Icon(_verAntes ? Icons.expand_less : Icons.expand_more),
              label: Text(
                _verAntes ? 'Ocultar cómo era antes' : 'Ver cómo era antes',
              ),
              onPressed: () => setState(() => _verAntes = !_verAntes),
            ),
            if (_verAntes)
              for (final v in a.versiones.reversed.skip(1))
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v.norma == a.versiones.first.norma
                              ? 'Texto original de 1978'
                              : 'Texto desde el ${fechaCorta(v.fecha)}',
                          style: tt.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        for (final p in v.texto)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              p,
                              style: tt.bodyMedium?.copyWith(color: t.suave),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
          ],
          const TituloSeccion('Fuentes'),
          ListaFuentes([
            Fuente(
              nombre: 'Texto consolidado de la Constitución (BOE)',
              url: a.url,
              tipo: 'oficial',
            ),
            if (r != null)
              Fuente(nombre: '${r.nombre} (BOE)', url: r.url, tipo: 'oficial'),
            if (r != null)
              for (final f in r.fuentes)
                Fuente(nombre: f.$1, url: f.$2, tipo: 'oficial'),
          ]),
          const SizedBox(height: 16),
          Row(
            children: [
              if (anterior != null)
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _ir(anterior),
                    child: Text(
                      '‹ ${anterior.titulo}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                const Spacer(),
              const SizedBox(width: 8),
              if (siguiente != null)
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _ir(siguiente),
                    child: Text(
                      '${siguiente.titulo} ›',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                const Spacer(),
            ],
          ),
        ],
      ),
    );
  }
}

/// Las reformas de la Constitución, de la más antigua a la más reciente.
class ReformasScreen extends StatelessWidget {
  final Constitucion c;
  const ReformasScreen(this.c, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 170,
        leading: const BotonVolver('Constitución'),
      ),
      body: ListView(
        padding: margenLista(context, 16, 4, 16),
        children: [
          Text('Sus ${c.reformas.length} reformas', style: tt.headlineSmall),
          const SizedBox(height: 4),
          Text(
            'Desde 1978 la Constitución solo se ha cambiado '
            '${c.reformas.length} veces. Para cambiarla hace falta una mayoría '
            'muy amplia en el Congreso y en el Senado (artículos 166 a 169).',
            style: tt.bodyLarge,
          ),
          for (final r in c.reformas) ...[
            TituloSeccion('${r.fecha.year}'),
            Text(r.nombre, style: tt.titleMedium),
            Text(
              'Publicada en el BOE el ${fechaCorta(r.fecha)}',
              style: TextStyle(color: t.suave, fontSize: 14),
            ),
            const SizedBox(height: 6),
            if (r.cambio.isNotEmpty) Text(r.cambio, style: tt.bodyLarge),
            if (r.como.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(r.como, style: tt.bodyMedium?.copyWith(color: t.suave)),
            ],
            const SizedBox(height: 6),
            for (final id in r.articulos)
              if (c.articulo(id) case final a?)
                FilaArticulo(c, a, volver: 'Reformas'),
            ListaFuentes([
              Fuente(nombre: '${r.nombre} (BOE)', url: r.url, tipo: 'oficial'),
              for (final f in r.fuentes)
                Fuente(nombre: f.$1, url: f.$2, tipo: 'oficial'),
            ]),
          ],
        ],
      ),
    );
  }
}
