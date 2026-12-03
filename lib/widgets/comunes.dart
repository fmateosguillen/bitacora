import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../models.dart';
import '../screens/partidos_screen.dart';
import '../territorios.dart';
import '../theme.dart';

String fechaLarga(DateTime d) {
  final s = DateFormat("EEEE d 'de' MMMM 'de' y", 'es').format(d);
  return s[0].toUpperCase() + s.substring(1);
}

String fechaCorta(DateTime d) => DateFormat("d MMM y", 'es').format(d);

Color colorHex(String hex) => hex.isEmpty
    ? const Color(0x00000000)
    : Color(int.parse(hex.replaceFirst('#', ''), radix: 16) | 0xFF000000);

/// Trama de cada partido en el modo daltonismo, para no depender solo del
/// color: cada partido lleva un dibujo distinto (rayas, puntos, cuadros…)
/// en las barras y en su punto de la leyenda.
enum Trama {
  lisa,
  diagonal,
  puntos,
  horizontal,
  cuadros,
  contraria,
  vertical,
  aspas,
  puntosGrandes,
  diagonalAncha,
  horizontalAncha,
  verticalAncha,
}

Trama tramaDe(BuildContext context, String? id) {
  final ps = AppScope.of(context).datos?.congreso.partidos ?? const <Partido>[];
  final i = ps.indexWhere((p) => p.id == id);
  return i < 0 ? Trama.lisa : Trama.values[i % Trama.values.length];
}

/// Tinta que se lee encima de un color (negra sobre claros, blanca sobre
/// oscuros).
Color tintaSobre(Color fondo) => fondo.computeLuminance() > 0.35
    ? const Color(0xFF000000)
    : const Color(0xFFFFFFFF);

/// Superficie del color de un partido; en modo daltonismo, con su trama.
class RellenoPartido extends StatelessWidget {
  final String? partidoId;
  final Color color;
  final Widget? child;
  const RellenoPartido({
    super.key,
    required this.partidoId,
    required this.color,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!AppScope.of(context).daltonismo || color.a == 0) {
      return Container(color: color, child: child);
    }
    return CustomPaint(
      painter: _PintaTrama(color, tramaDe(context, partidoId)),
      child: child ?? const SizedBox.expand(),
    );
  }
}

class _PintaTrama extends CustomPainter {
  final Color color;
  final Trama trama;
  _PintaTrama(this.color, this.trama);

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(r, Paint()..color = color);
    if (trama == Trama.lisa) return;
    canvas.save();
    canvas.clipRect(r);
    final tinta = Paint()
      ..color = tintaSobre(color).withValues(alpha: 0.7)
      ..strokeWidth = 1.4;
    final w = size.width, h = size.height, m = w + h;
    void diagonales(double paso, {bool contraria = false}) {
      for (double x = -h; x < m; x += paso) {
        contraria
            ? canvas.drawLine(Offset(x, 0), Offset(x + h, h), tinta)
            : canvas.drawLine(Offset(x, h), Offset(x + h, 0), tinta);
      }
    }

    void horizontales(double paso) {
      for (double y = paso / 2; y < h; y += paso) {
        canvas.drawLine(Offset(0, y), Offset(w, y), tinta);
      }
    }

    void verticales(double paso) {
      for (double x = paso / 2; x < w; x += paso) {
        canvas.drawLine(Offset(x, 0), Offset(x, h), tinta);
      }
    }

    void puntos(double paso, double radio) {
      for (double y = paso / 2; y < h; y += paso) {
        for (double x = paso / 2; x < w; x += paso) {
          canvas.drawCircle(Offset(x, y), radio, tinta);
        }
      }
    }

    switch (trama) {
      case Trama.lisa:
        break;
      case Trama.diagonal:
        diagonales(5);
      case Trama.contraria:
        diagonales(5, contraria: true);
      case Trama.aspas:
        diagonales(6);
        diagonales(6, contraria: true);
      case Trama.diagonalAncha:
        diagonales(9);
      case Trama.horizontal:
        horizontales(4);
      case Trama.horizontalAncha:
        horizontales(7);
      case Trama.vertical:
        verticales(4);
      case Trama.verticalAncha:
        verticales(7);
      case Trama.cuadros:
        horizontales(5);
        verticales(5);
      case Trama.puntos:
        puntos(4, 0.9);
      case Trama.puntosGrandes:
        puntos(7, 1.8);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PintaTrama old) =>
      old.color != color || old.trama != trama;
}

/// Punto de color de un partido. Si aún no hemos verificado su color
/// oficial, se dibuja solo el borde (nunca gris: el gris es de las promesas).
/// En modo daltonismo es un cuadrado algo mayor con la trama del partido,
/// para poder casarlo con las barras.
class PuntoPartido extends StatelessWidget {
  final Partido? partido;
  final double size;
  const PuntoPartido(this.partido, {super.key, this.size = 12});

  @override
  Widget build(BuildContext context) {
    final c = partido?.color ?? '';
    if (c.isNotEmpty && AppScope.of(context).daltonismo) {
      final lado = size < 16 ? 16.0 : size;
      return ExcludeSemantics(
        child: Container(
          width: lado,
          height: lado,
          decoration: BoxDecoration(
            border: Border.all(color: Tinta.of(context).texto, width: 1),
            borderRadius: BorderRadius.circular(3),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: RellenoPartido(partidoId: partido!.id, color: colorHex(c)),
          ),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.isEmpty ? null : colorHex(c),
        shape: BoxShape.circle,
        border: c.isEmpty
            ? Border.all(color: Tinta.of(context).suave, width: 1.5)
            : null,
      ),
    );
  }
}

const nombresTipo = <String, String>{
  'elecciones': 'Elecciones',
  'gobierno': 'Gobierno',
  'partidos': 'Partidos',
  'ley': 'Leyes',
  'boe': 'BOE',
  'votacion': 'Votaciones',
};

const iconosTipo = <String, IconData>{
  'elecciones': Icons.how_to_vote_outlined,
  'gobierno': Icons.account_balance_outlined,
  'partidos': Icons.groups_outlined,
  'ley': Icons.gavel_outlined,
  'boe': Icons.description_outlined,
  'votacion': Icons.how_to_reg_outlined,
};

/// Sello de origen, como un tampón de tinta.
class Sello extends StatelessWidget {
  final String sello;

  /// En las tarjetas va un poco torcido, como un tampón de tinta; en el
  /// detalle de la noticia, recto.
  final bool inclinado;
  const Sello(this.sello, {super.key, this.inclinado = true});

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    final oficial = sello == 'oficial';
    final texto = oficial ? 'OFICIAL' : 'CONTRASTADO';
    final icono = oficial ? Icons.verified_outlined : Icons.fact_check_outlined;
    return Semantics(
      label: oficial ? 'Dato oficial' : 'Dato contrastado en varios medios',
      child: Transform.rotate(
        angle: inclinado ? -0.07 : 0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            border: Border.all(color: t.acento, width: 1.5),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, size: 14, color: t.acento),
              const SizedBox(width: 4),
              Text(
                texto,
                style: TextStyle(
                  color: t.acento,
                  fontSize: 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Punto de color + nombre del partido. Mismo tamaño para todos.
class PartidoMarca extends StatelessWidget {
  final String id;
  const PartidoMarca(this.id, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).datos?.congreso.partido(id);
    final t = Tinta.of(context);
    final marca = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: t.linea),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PuntoPartido(p, size: 10),
          const SizedBox(width: 6),
          Text(
            p?.nombre ?? id.toUpperCase(),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
    if (p == null) return marca;
    return Semantics(
      button: true,
      label: 'Ver ficha de ${p.nombreCompleto}',
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => PartidoScreen(p))),
        child: marca,
      ),
    );
  }
}

String numero(int n) => NumberFormat.decimalPattern('es').format(n);
String porcentaje(double v) =>
    '${v < 0.01 ? '<0,01' : v.toStringAsFixed(2).replaceAll('.', ',')} %';

Future<void> abrirEnlace(BuildContext context, String url) async {
  final ok = await launchUrl(
    Uri.parse(url),
    mode: LaunchMode.externalApplication,
  );
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No se ha podido abrir el enlace')),
    );
  }
}

/// Lista de fuentes con enlace. Siempre visible en las fichas.
class ListaFuentes extends StatelessWidget {
  final List<Fuente> fuentes;
  const ListaFuentes(this.fuentes, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final f in fuentes)
          InkWell(
            onTap: () => abrirEnlace(context, f.url),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    switch (f.tipo) {
                      'oficial' => Icons.account_balance_outlined,
                      'protagonista' => Icons.campaign_outlined,
                      _ => Icons.newspaper_outlined,
                    },
                    size: 20,
                    color: t.acento,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          f.nombre,
                          style: TextStyle(
                            fontSize: 16,
                            decoration: TextDecoration.underline,
                            decorationColor: t.linea,
                          ),
                        ),
                        Text(
                          Uri.parse(f.url).host.replaceFirst('www.', ''),
                          style: TextStyle(fontSize: 13, color: t.suave),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.open_in_new, size: 18, color: t.suave),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Título de sección con una línea fina, como en un cuaderno.
class TituloSeccion extends StatelessWidget {
  final String texto;
  const TituloSeccion(this.texto, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Row(
        children: [
          Text(
            texto.toUpperCase(),
            style: TextStyle(
              fontSize: 13,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w800,
              color: t.acento,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Divider(color: t.linea, height: 1)),
        ],
      ),
    );
  }
}

/// Mensaje para listas vacías, explicando por qué.
class Vacio extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String texto;
  const Vacio({
    super.key,
    required this.icono,
    required this.titulo,
    required this.texto,
  });

  @override
  Widget build(BuildContext context) {
    final t = Tinta.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(icono, size: 40, color: t.acento),
            const SizedBox(height: 12),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: t.suave),
            ),
          ],
        ),
      ),
    );
  }
}

/// Etiquetas de tema de un hecho (temas, subtemas y palabras clave).
class EtiquetasTema extends StatelessWidget {
  final Hecho hecho;
  final bool conEtiquetas;
  const EtiquetasTema(this.hecho, {super.key, this.conEtiquetas = false});

  @override
  Widget build(BuildContext context) {
    final d = AppScope.of(context).datos;
    final t = Tinta.of(context);
    final nombres = [
      for (final id in [...hecho.temas, ...hecho.subtemas])
        d?.temas.tema(id)?.nombre ?? id,
      if (conEtiquetas) ...hecho.etiquetas,
    ];
    final zona = hecho.territorios.map(nombreTerritorio).join(', ');
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            border: Border.all(color: t.linea),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.place_outlined, size: 14, color: t.suave),
              const SizedBox(width: 3),
              Text(zona, style: TextStyle(fontSize: 13, color: t.texto)),
            ],
          ),
        ),
        for (final n in nombres)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: t.linea.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text('#$n', style: TextStyle(fontSize: 13, color: t.texto)),
          ),
      ],
    );
  }
}

/// Dirección del código de la app.
const repoUrl = 'https://github.com/fmateosguillen/bitacora';

/// Política de privacidad pública (la misma que figura en Google Play).
const privacidadUrl = '$repoUrl/blob/main/docs/privacidad.md';

/// Número de compilación que pone GitHub Actions (o «local»).
const numeroCompilacion = String.fromEnvironment(
  'BUILD',
  defaultValue: 'local',
);
const versionApp = '0.1.0-$numeroCompilacion';

/// Relleno de las listas: deja aire al final para que lo último no quede
/// pegado al borde, contando también la barra de gestos del sistema.
EdgeInsets margenLista(
  BuildContext context, [
  double izq = 16,
  double arriba = 16,
  double der = 16,
]) => EdgeInsets.fromLTRB(
  izq,
  arriba,
  der,
  72 + MediaQuery.paddingOf(context).bottom,
);
