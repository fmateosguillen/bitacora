import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../mapa.dart';
import '../models.dart';
import '../territorios.dart';
import '../theme.dart';

/// Dibujos a tinta (`assets/dibujos/nombre-n.webp`) y lo que se
/// ve en ellos, para los lectores de pantalla. Los hace
/// robot/dibujos/generar_dibujos.py. Los primeros son los de los temas (los que
/// más salen llevan varios, que se van turnando); los demás son de asuntos
/// concretos y los elige quien escribe la noticia, en su campo «dibujo». La
/// lista está también en robot/GUIA-REDACCION.md.
const dibujos = <String, List<String>>{
  'justicia': [
    'una balanza',
    'tres libros de leyes apilados: Constitución, Código Penal y Código Civil',
    'un libro de leyes abierto con una pluma',
  ],
  'gobierno': [
    'el timón de un barco',
    'una cartera de ministro',
    'un documento con sello y una pluma',
  ],
  'cortes': [
    'un palacio con columnas y una bandera',
    'un hemiciclo con sus asientos',
    'una tribuna con dos micrófonos',
  ],
  'elecciones': ['una urna con votos'],
  'partidos': ['cuatro banderas iguales, sin siglas'],
  'igualdad': ['los símbolos de mujer y hombre con un signo igual'],
  'vivienda': ['una fila de casas'],
  'empleo': ['dos engranajes y una llave inglesa'],
  'pensiones': ['un reloj de arena y unas monedas'],
  'impuestos': ['un recibo y tres montones de monedas'],
  'sanidad': ['un maletín médico y un fonendoscopio'],
  'educacion': ['unos libros y un birrete'],
  'inmigracion': ['una maleta y un pasaporte'],
  'territorial': ['un mapa desplegado'],
  'europa': ['un globo terráqueo'],
  'medio_ambiente': ['montañas, árboles y molinos de viento'],
  'seguridad': ['un escudo con una llave'],
  'corrupcion': ['una lupa sobre unos documentos'],
  'consumo': ['una cesta de la compra'],
  // Asuntos concretos.
  'peaje': ['una cabina de peaje con la barrera bajada y un coche'],
  'carretera': ['un coche en una carretera que va hacia los montes'],
  'transporte': ['un autobús en su parada'],
  'tren': ['un tren de frente'],
  'trafico': ['un semáforo y una señal de velocidad'],
  'patinete': ['un patinete eléctrico'],
  'gasolina': ['un surtidor de gasolina'],
  'gas': ['una olla sobre un fogón de gas'],
  'luz': ['una bombilla encendida'],
  'agua': ['un grifo que gotea sobre un vaso'],
  'telefono': ['un teléfono de mesa'],
  'barco': ['un barco de carga en el mar'],
  'ciberataque': ['un ordenador portátil con un candado en la pantalla'],
  'videojuego': ['un mando de videoconsola'],
  'vacuna': ['una jeringuilla y un frasco'],
  'mascarilla': ['una mascarilla sanitaria'],
  'corona': ['una corona sobre un cojín'],
  'reunion': ['una mesa con dos sillas, una frente a otra'],
  'turismo': ['una sombrilla y una hamaca al sol'],
  'television': ['un televisor con antena'],
  'basura': ['un contenedor y una bolsa de basura'],
  'discapacidad': ['una tarjeta con el símbolo de la silla de ruedas'],
  'bebe': ['un cochecito de bebé'],
  'calendario': ['un calendario con un día marcado'],
  'cultura': ['una máscara de teatro y una entrada'],
  'campo': ['un tractor'],
};

/// Qué imagen le toca a un hecho: el mapa de su territorio, el dibujo que se le
/// haya elegido o, si no se eligió ninguno, el de su tema principal.
class Ilustracion {
  final Set<String> provincias; // no vacío = mapa
  final String? archivo;
  final String descripcion;
  const Ilustracion._(this.provincias, this.archivo, this.descripcion);

  /// Null si no hay nada que encaje: mejor sin dibujo que con uno que confunda.
  /// [turno] elige entre los dibujos de un mismo tema.
  static Ilustracion? de(Hecho h, {int turno = 0, bool conMapa = true}) {
    if (conMapa && !h.territorios.contains(todoElPais)) {
      final provincias = <String>{};
      for (final id in h.territorios) {
        final c = comunidadDe(id);
        if (c == null) continue;
        provincias.addAll(c.id == id ? c.provincias.map((p) => p.id) : [id]);
      }
      if (provincias.isNotEmpty) {
        return Ilustracion._(
          provincias,
          null,
          'Mapa: ${h.territorios.map(nombreTerritorio).join(', ')}',
        );
      }
    }
    for (final nombre in h.dibujo == null ? h.temas : [h.dibujo]) {
      final ds = dibujos[nombre];
      if (ds == null) continue;
      final n = turno % ds.length;
      return Ilustracion._(
        const {},
        'assets/dibujos/$nombre-${n + 1}.webp',
        'Dibujo: ${ds[n]}',
      );
    }
    return null;
  }
}

/// Reparte las imágenes de todas las noticias, de la más antigua a la más
/// nueva, para que no se repitan seguidas: los dibujos de un mismo tema se
/// turnan, y si en un día hay varias noticias de la misma zona, solo la
/// primera lleva el mapa. Las ya publicadas no cambian al llegar días nuevos.
Map<String, Ilustracion> repartirIlustraciones(List<Entrada> entradas) {
  final cuenta = <String, int>{};
  final reparto = <String, Ilustracion>{};
  final orden = [...entradas]..sort((a, b) => a.fecha.compareTo(b.fecha));
  for (final e in orden) {
    final mapas = <String>{};
    for (final h in e.hechos) {
      var i = Ilustracion.de(h);
      if (i == null) continue;
      if (i.archivo == null) {
        final zona = (i.provincias.toList()..sort()).join(' ');
        if (mapas.add(zona)) {
          reparto[h.id] = i;
          continue;
        }
        final dibujo = Ilustracion.de(h, conMapa: false);
        if (dibujo == null) {
          reparto[h.id] = i;
          continue;
        }
        i = dibujo;
      }
      final clave = i.archivo!;
      final n = cuenta[clave] ?? 0;
      cuenta[clave] = n + 1;
      reparto[h.id] = Ilustracion.de(h, turno: n, conMapa: false)!;
    }
  }
  return reparto;
}

final _repartos = Expando<Map<String, Ilustracion>>();

/// Imagen de una noticia. No ocupa nada si la persona las ha quitado en
/// Ajustes o si no hay dibujo.
class IlustracionHecho extends StatelessWidget {
  final Hecho hecho;
  const IlustracionHecho(this.hecho, {super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    if (!st.dibujos) return const SizedBox.shrink();
    final entradas = st.datos?.entradas;
    final reparto = entradas == null
        ? const <String, Ilustracion>{}
        : _repartos[entradas] ??= repartirIlustraciones(entradas);
    final i = reparto[hecho.id] ?? Ilustracion.de(hecho);
    if (i == null) return const SizedBox.shrink();
    final t = Tinta.of(context);
    return Semantics(
      image: true,
      label: i.descripcion,
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: t.hoja,
          border: Border(bottom: BorderSide(color: t.linea)),
        ),
        child: AspectRatio(
          aspectRatio: 2.4,
          child: i.archivo == null
              ? _MapaTerritorio(i.provincias)
              : Image.asset(
                  i.archivo!,
                  color: t.texto,
                  colorBlendMode: BlendMode.srcIn,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
        ),
      ),
    );
  }
}

/// Lo que hace falta para pintar los mapas; se carga una sola vez.
class MapaNoticias {
  final MapaEspana espana;
  final Path vecinos;
  MapaNoticias(this.espana, this.vecinos);

  static MapaNoticias? cargado;
  static Future<MapaNoticias>? _enCurso;

  static Future<MapaNoticias> cargar() => _enCurso ??= _leer();

  static Future<MapaNoticias> _leer() async {
    final espana = await Mapas.espana();
    final j = jsonDecode(
      await rootBundle.loadString('assets/mapa/vecinos.json'),
    ) as Map<String, dynamic>;
    return cargado = MapaNoticias(espana, trazo(j['anillos'] as List));
  }
}

class _MapaTerritorio extends StatelessWidget {
  final Set<String> provincias;
  const _MapaTerritorio(this.provincias);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: MapaNoticias.cargar(),
    initialData: MapaNoticias.cargado,
    builder: (context, s) => s.data == null
        ? const SizedBox.expand()
        : RepaintBoundary(
            child: ClipRect(
              child: CustomPaint(
                size: Size.infinite,
                painter: _PintaTerritorio(
                  s.data!,
                  provincias,
                  Tinta.of(context),
                ),
              ),
            ),
          ),
  );
}

const _canarias = {'las-palmas', 'santa-cruz-de-tenerife'};

/// Ceuta y Melilla son tan pequeñas que se marcan con una chincheta en su
/// sitio real (en las coordenadas de robot/generar_mapa.py).
const _ciudades = {'ceuta': Offset(3007, 7804), 'melilla': Offset(4719, 8367)};

class _PintaTerritorio extends CustomPainter {
  final MapaNoticias mapa;
  final Set<String> elegidas;
  final Tinta t;
  _PintaTerritorio(this.mapa, this.elegidas, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    // Se dibuja sobre un papel de 720 × 300, como los demás dibujos.
    canvas.scale(size.width / 720);
    const papel = Rect.fromLTWH(0, 0, 720, 300);

    // Canarias está en un recuadro aparte, abajo a la izquierda. Si va sola
    // se pinta solo ella; si va con otras zonas, el mapa entero.
    final soloCanarias = elegidas.every(_canarias.contains);
    final conRecuadro = !soloCanarias && elegidas.any(_canarias.contains);
    final visibles = [
      for (final f in mapa.espana.provincias)
        if (!_ciudades.containsKey(f.id) &&
            (conRecuadro || _canarias.contains(f.id) == soloCanarias))
          f,
    ];
    final marcadas = visibles.where((f) => elegidas.contains(f.id)).toList();
    final ciudades = [
      for (final c in _ciudades.entries)
        if (elegidas.contains(c.key)) c.value,
    ];
    if (marcadas.isEmpty && ciudades.isEmpty) return;
    final zona = conRecuadro
        ? mapa.espana.limites
        : [
            for (final f in soloCanarias ? visibles : marcadas) f.limites,
            for (final c in ciudades)
              Rect.fromCircle(center: c, radius: marcadas.isEmpty ? 900 : 150),
          ].reduce((a, b) => a.expandToInclude(b));
    final s = math.min(460 / zona.width, 216 / zona.height);
    const centro = Offset(310, 150);

    Path enPapel(Path p) => p.transform(
      (Matrix4.identity()
            ..translateByDouble(centro.dx, centro.dy, 0, 1)
            ..scaleByDouble(s, s, 1, 1)
            ..translateByDouble(-zona.center.dx, -zona.center.dy, 0, 1))
          .storage,
    );

    final hoja = Paint()..color = t.hoja;
    Paint linea(double w) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w
      ..color = t.texto;

    // El mar, y encima la tierra.
    if (!conRecuadro) {
      final ola = linea(1.2);
      for (var y = 20.0; y < 300; y += 26) {
        for (var x = -10 + (y % 52); x < 720; x += 70) {
          canvas.drawPath(
            Path()
              ..moveTo(x, y)
              ..relativeQuadraticBezierTo(9, -7, 18, 0)
              ..relativeQuadraticBezierTo(9, 7, 18, 0),
            ola,
          );
        }
      }
      if (!soloCanarias) {
        final v = enPapel(mapa.vecinos);
        canvas.drawPath(v, hoja);
        canvas.drawPath(v, linea(1.2));
      }
    }
    for (final f in visibles) {
      final p = enPapel(f.contorno);
      if (!p.getBounds().overlaps(papel)) continue;
      canvas.drawPath(p, hoja);
      canvas.drawPath(p, linea(1.2));
    }
    if (conRecuadro) {
      canvas.drawPath(enPapel(mapa.espana.recuadroCanarias), linea(1.2));
    }

    // La zona de la noticia: latón, rayado y borde grueso.
    for (final f in marcadas) {
      final p = enPapel(f.contorno);
      canvas.drawPath(p, Paint()..color = t.acento.withValues(alpha: 0.28));
      canvas.save();
      canvas.clipPath(p);
      final b = p.getBounds();
      final raya = linea(1.3);
      for (var x = b.left - b.height; x < b.right; x += 10) {
        canvas.drawLine(Offset(x, b.bottom), Offset(x + b.height, b.top), raya);
      }
      canvas.restore();
      canvas.drawPath(p, linea(marcadas.length > 3 ? 2.4 : 3.4));
    }
    for (final c in ciudades) {
      _chincheta(canvas, centro + (c - zona.center) * s, linea);
    }
    _rosa(canvas, const Offset(642, 214), hoja, linea(1.4));
  }

  /// Chincheta de mapa con la punta en [p].
  void _chincheta(Canvas canvas, Offset p, Paint Function(double) linea) {
    final gota = Path()
      ..moveTo(p.dx, p.dy)
      ..quadraticBezierTo(p.dx - 24, p.dy - 32, p.dx - 24, p.dy - 48)
      ..arcToPoint(
        Offset(p.dx + 24, p.dy - 48),
        radius: const Radius.circular(24),
      )
      ..quadraticBezierTo(p.dx + 24, p.dy - 32, p.dx, p.dy)
      ..close();
    canvas.drawPath(gota, Paint()..color = t.hoja);
    canvas.drawPath(gota, Paint()..color = t.acento.withValues(alpha: 0.6));
    canvas.drawPath(gota, linea(3.4));
    canvas.drawCircle(p - const Offset(0, 48), 8, Paint()..color = t.hoja);
    canvas.drawCircle(p - const Offset(0, 48), 8, linea(2.4));
  }

  /// Rosa de los vientos.
  void _rosa(Canvas canvas, Offset c, Paint hoja, Paint linea) {
    canvas.drawCircle(c, 56, hoja);
    canvas.drawCircle(c, 46, linea);
    Offset p(double r, double a) =>
        c + Offset(r * math.sin(a), -r * math.cos(a));
    final tinta = Paint()..color = t.texto;
    for (final impar in [true, false]) {
      for (var i = impar ? 1 : 0; i < 8; i += 2) {
        final a = i * math.pi / 4;
        for (final lado in [-1, 1]) {
          final punta = Path()
            ..moveTo(c.dx, c.dy)
            ..lineTo(p(11, a + lado * 0.39).dx, p(11, a + lado * 0.39).dy)
            ..lineTo(p(impar ? 30 : 52, a).dx, p(impar ? 30 : 52, a).dy)
            ..close();
          canvas.drawPath(punta, lado < 0 ? tinta : hoja);
          canvas.drawPath(punta, linea);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_PintaTerritorio old) =>
      old.elegidas != elegidas || old.t != t || old.mapa != mapa;
}
