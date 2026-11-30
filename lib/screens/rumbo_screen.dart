import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'programa_screen.dart';

class EstadoPromesa {
  final String texto;
  final IconData icono;
  final Color color;

  /// Color para el modo daltonismo (paleta Okabe-Ito: azul y naranja se
  /// distinguen con cualquier tipo de daltonismo). El icono también cambia.
  final Color? daltonico;
  const EstadoPromesa(this.texto, this.icono, this.color, [this.daltonico]);

  Color colorPara(BuildContext context) {
    if (daltonico == null || !AppScope.of(context).daltonismo) return color;
    return Theme.of(context).brightness == Brightness.dark
        ? Color.lerp(daltonico, Colors.white, 0.35)!
        : daltonico!;
  }
}

const estadosPromesa = {
  'gris': EstadoPromesa(
    'Sin cumplir',
    Icons.radio_button_unchecked,
    Paleta.gris,
  ),
  'amarillo': EstadoPromesa(
    'A medias',
    Icons.contrast,
    Paleta.amarillo,
    Color(0xFFE69F00),
  ),
  'verde': EstadoPromesa(
    'Cumplida',
    Icons.check_circle,
    Paleta.verde,
    Color(0xFF0072B2),
  ),
};

class RumboScreen extends StatelessWidget {
  const RumboScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = AppScope.of(context).datos;
    if (d == null) return const SizedBox.shrink();
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    return ListView(
      padding: margenLista(context),
      children: [
        Text('Rumbo', style: tt.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Lo que prometió cada partido en campaña y si lo cumple.',
          style: TextStyle(color: t.suave, fontSize: 16),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            for (final e in estadosPromesa.values)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(e.icono, color: e.colorPara(context), size: 20),
                  const SizedBox(width: 4),
                  Text(
                    e.texto,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (d.promesas.aviso.isNotEmpty)
          Text(d.promesas.aviso, style: tt.bodyMedium),
        const TituloSeccion('Partidos con escaño'),
        for (final p in d.congreso.partidos.where((p) => p.conEscano)) ...[
          _TarjetaPartido(_promesasDe(d, p.id)),
          const SizedBox(height: 10),
        ],
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              'Partidos sin escaño (${d.congreso.partidos.where((p) => !p.conEscano).length})',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: t.acento, width: 3)),
                  color: t.hoja,
                ),
                child: Text(
                  'Estos partidos no tienen diputados en el Congreso, así que no '
                  'pueden votar leyes ni aprobar lo que prometieron. Guardamos su '
                  'programa para que puedas consultarlo y compararlo, pero no '
                  'medimos si lo cumplen.',
                  style: tt.bodyMedium,
                ),
              ),
              for (final p in d.congreso.partidos.where(
                (p) => !p.conEscano,
              )) ...[
                _TarjetaPartido(_promesasDe(d, p.id)),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        const TituloSeccion('Cómo lo medimos'),
        Text(d.promesas.criterio, style: tt.bodyMedium),
      ],
    );
  }
}

PromesasPartido _promesasDe(Datos d, String id) =>
    d.promesas.partidos.where((x) => x.partido == id).firstOrNull ??
    PromesasPartido(partido: id, promesas: const []);

class _TarjetaPartido extends StatelessWidget {
  final PromesasPartido pp;
  const _TarjetaPartido(this.pp);

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).datos!.congreso.partido(pp.partido);
    final pr = pp.programa;
    final total = pr?.medidas ?? pp.promesas.length;
    int n(String e) => pr != null
        ? (e == 'verde'
              ? pr.verde
              : e == 'amarillo'
              ? pr.amarillo
              : pr.gris)
        : pp.promesas.where((x) => x.estado == e).length;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: PuntoPartido(p, size: 16),
        title: Text(
          p?.nombreCompleto ?? pp.partido,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          p != null && !p.conEscano
              ? (total == 0
                    ? 'Programa: ${pp.nota.isEmpty ? 'lo estamos pasando a la app.' : pp.nota} · sin escaño'
                    : '$total medidas · sin escaño')
              : total == 0
              ? 'Programa: ${pp.nota.isEmpty ? 'lo estamos pasando a la app.' : pp.nota}'
              : '$total medidas: ${n('verde')} cumplidas · '
                    '${n('amarillo')} a medias · ${n('gris')} sin cumplir',
        ),
        trailing: total == 0 ? null : const Icon(Icons.chevron_right),
        onTap: total == 0
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => pr != null
                      ? ProgramaScreen(pp.partido)
                      : PromesasPartidoScreen(pp),
                ),
              ),
      ),
    );
  }
}

class PromesasPartidoScreen extends StatelessWidget {
  final PromesasPartido pp;
  const PromesasPartidoScreen(this.pp, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).datos!.congreso.partido(pp.partido);
    return Scaffold(
      appBar: AppBar(title: Text(p?.nombre ?? pp.partido)),
      body: ListView(
        padding: margenLista(context),
        children: [
          for (final pr in pp.promesas) ...[
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(14),
                leading: Icon(
                  estadosPromesa[pr.estado]!.icono,
                  color: estadosPromesa[pr.estado]!.colorPara(context),
                  size: 28,
                ),
                title: Text(
                  pr.titulo,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(estadosPromesa[pr.estado]!.texto),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PromesaScreen(pr, pp.partido),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class PromesaScreen extends StatelessWidget {
  final Promesa promesa;
  final String partido;
  const PromesaScreen(this.promesa, this.partido, {super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final e = estadosPromesa[promesa.estado]!;
    return Scaffold(
      appBar: AppBar(title: const Text('Promesa')),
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
          const SizedBox(height: 12),
          Text(promesa.titulo, style: tt.headlineSmall),
          const TituloSeccion('Lo que dice el programa'),
          Text(
            '«${promesa.textoPrograma}»',
            style: tt.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
          ),
          const TituloSeccion('Cómo va'),
          Text(promesa.situacion, style: tt.bodyLarge),
          const TituloSeccion('Qué supone'),
          Text(promesa.queSupone, style: tt.bodyLarge),
          const TituloSeccion('Fuentes'),
          ListaFuentes(promesa.fuentes),
        ],
      ),
    );
  }
}
