import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../programas.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'rumbo_screen.dart' show estadosPromesa;

/// El programa electoral de un partido, medida a medida, con buscador.
class ProgramaScreen extends StatefulWidget {
  final String partido;
  const ProgramaScreen(this.partido, {super.key});

  @override
  State<ProgramaScreen> createState() => _ProgramaScreenState();
}

class _ProgramaScreenState extends State<ProgramaScreen> {
  Programa? _p;
  bool _cargando = true;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final local = await ProgramasRepo.local(widget.partido);
    if (!mounted) return;
    setState(() {
      _p = local;
      _cargando = local == null;
    });
    final nuevo = await ProgramasRepo.remoto(widget.partido);
    if (!mounted) return;
    setState(() {
      _p = nuevo ?? _p;
      _cargando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = AppScope.of(context).datos!;
    final partido = d.congreso.partido(widget.partido);
    final tt = Theme.of(context).textTheme;
    final p = _p;
    final palabras = palabrasBusqueda(_q);
    final lista = p == null
        ? const <Medida>[]
        : p.medidas.where((m) => m.coincide(palabras)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(partido?.nombre ?? widget.partido)),
      body: p == null
          ? Center(
              child: _cargando
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No se ha podido cargar el programa. Comprueba la '
                        'conexión e inténtalo de nuevo.',
                        textAlign: TextAlign.center,
                        style: tt.bodyLarge,
                      ),
                    ),
            )
          : ListView.builder(
              padding: margenLista(context, 16, 8, 16),
              itemCount: lista.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) return _cabecera(context, p, lista.length);
                final m = lista[i - 1];
                final nuevoApartado =
                    i == 1 || lista[i - 2].apartado != m.apartado;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (nuevoApartado && m.apartado.isNotEmpty)
                      TituloSeccion(m.apartado),
                    _TarjetaMedida(m, widget.partido),
                    const SizedBox(height: 8),
                  ],
                );
              },
            ),
    );
  }

  Widget _cabecera(BuildContext context, Programa p, int n) {
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    int c(String e) => p.medidas.where((m) => m.estado == e).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(p.titulo, style: tt.headlineSmall),
        const SizedBox(height: 6),
        Text(
          '${p.medidas.length} medidas, copiadas tal cual del programa. '
          '${c('verde')} cumplidas · ${c('amarillo')} a medias · '
          '${c('gris')} sin cumplir.',
          style: tt.bodyMedium?.copyWith(color: t.suave),
        ),
        const SizedBox(height: 8),
        ListaFuentes([
          Fuente(
            nombre: 'Programa completo (${p.fuente})',
            url: p.url,
            tipo: 'oficial',
          ),
        ]),
        const SizedBox(height: 12),
        TextField(
          decoration: InputDecoration(
            hintText: 'Buscar en el programa: vivienda, pensiones…',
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
        Semantics(
          liveRegion: true,
          child: Text(
            _q.trim().isEmpty
                ? ''
                : n == 0
                ? 'Ninguna medida con esas palabras.'
                : n == 1
                ? '1 medida'
                : '$n medidas',
            style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _TarjetaMedida extends StatelessWidget {
  final Medida m;
  final String partido;
  const _TarjetaMedida(this.m, this.partido);

  @override
  Widget build(BuildContext context) {
    final e = estadosPromesa[m.estado] ?? estadosPromesa['gris']!;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Icon(e.icono, color: e.colorPara(context), size: 26),
        title: Text(
          m.titulo.isNotEmpty ? m.titulo : m.texto,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(e.texto),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => MedidaScreen(m, partido))),
      ),
    );
  }
}

class MedidaScreen extends StatelessWidget {
  final Medida m;
  final String partido;
  const MedidaScreen(this.m, this.partido, {super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final t = Tinta.of(context);
    final e = estadosPromesa[m.estado] ?? estadosPromesa['gris']!;
    return Scaffold(
      appBar: AppBar(title: const Text('Medida del programa')),
      body: ListView(
        padding: margenLista(context, 20, 8, 20),
        children: [
          Row(
            children: [
              PartidoMarca(partido),
              const Spacer(),
              Icon(e.icono, color: e.colorPara(context)),
              const SizedBox(width: 6),
              Text(
                e.texto,
                style: TextStyle(
                  color: e.colorPara(context),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (m.apartado.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(m.apartado, style: tt.titleMedium?.copyWith(color: t.suave)),
          ],
          if (m.titulo.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(m.titulo, style: tt.headlineSmall),
          ],
          if (m.resumen.isNotEmpty) ...[
            const SizedBox(height: 16),
            // Recuadro dorado: lo primero que hay que leer.
            Semantics(
              container: true,
              label: 'En resumen',
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                decoration: BoxDecoration(
                  color: t.acento.withValues(alpha: 0.12),
                  border: Border.all(color: t.acento, width: 1.5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          size: 20,
                          color: t.acento,
                        ),
                        const SizedBox(width: 6),
                        ExcludeSemantics(
                          child: Text(
                            'En resumen',
                            style: tt.titleMedium?.copyWith(
                              color: t.acento,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(m.resumen, style: tt.bodyLarge),
                  ],
                ),
              ),
            ),
          ],
          const TituloSeccion('Lo que dice el programa'),
          Text(
            '«${m.texto}»',
            style: tt.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
          ),
          if (m.pagina != null) ...[
            const SizedBox(height: 6),
            Text(
              'Página ${m.pagina} del programa.',
              style: tt.bodyMedium?.copyWith(color: t.suave),
            ),
          ],
          if (m.claves.isNotEmpty) ...[
            const TituloSeccion('Palabras clave'),
            for (final (palabra, explicacion) in m.claves)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$palabra: ',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      TextSpan(text: explicacion),
                    ],
                  ),
                  style: tt.bodyLarge,
                ),
              ),
          ],
          const TituloSeccion('Cómo va'),
          Text(
            m.situacion.isNotEmpty
                ? m.situacion
                : 'Todavía no hay ninguna norma ni dato oficial que la cumpla.',
            style: tt.bodyLarge,
          ),
          if (m.fuentes.isNotEmpty) ...[
            const TituloSeccion('Fuentes'),
            ListaFuentes(m.fuentes),
          ],
        ],
      ),
    );
  }
}
