/// Mapas de resultados: España por provincias y cada provincia por municipios.
///
/// Los límites son los oficiales del Instituto Geográfico Nacional (IGN), ya
/// proyectados y simplificados por robot/generar_mapa.py, y van dentro de la
/// app (assets/mapa/) porque no cambian con las elecciones. Los votos de cada
/// municipio se descargan de GitHub (data/municipios/), así que se actualizan
/// sin sacar versión nueva.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'busqueda.dart';
import 'data_repo.dart';
import 'models.dart';

/// Un trozo del mapa (provincia o municipio) con su contorno.
class Forma {
  final String id; // id de provincia de la app, o código INE del municipio
  final String nombre;
  final Path contorno;
  final Rect limites;
  Forma(this.id, this.nombre, this.contorno) : limites = contorno.getBounds();
}

/// Contorno a partir de anillos [x0, y0, x1, y1…].
Path trazo(List anillos) {
  final p = Path()..fillType = PathFillType.evenOdd;
  for (final a in anillos) {
    final r = (a as List).cast<num>();
    if (r.length < 6) continue;
    p.moveTo(r[0].toDouble(), r[1].toDouble());
    for (var i = 2; i + 1 < r.length; i += 2) {
      p.lineTo(r[i].toDouble(), r[i + 1].toDouble());
    }
    p.close();
  }
  return p;
}

Rect _union(Iterable<Forma> fs) =>
    fs.map((f) => f.limites).reduce((a, b) => a.expandToInclude(b));

/// Recuadro con una zona ampliada (Ceuta, Melilla): se toca entero.
class RecuadroMapa {
  final String id;
  final String etiqueta;
  final Rect caja;
  const RecuadroMapa(this.id, this.etiqueta, this.caja);
}

class MapaEspana {
  final List<Forma> provincias;
  final List<Path> comunidades;
  final Path recuadroCanarias;
  final List<RecuadroMapa> recuadros;
  final Rect limites;
  MapaEspana(
    this.provincias,
    this.comunidades,
    this.recuadroCanarias,
    this.recuadros,
  ) : limites = recuadros
          .map((r) => r.caja)
          .fold(_union(provincias), (a, b) => a.expandToInclude(b))
          .inflate(60);
}

class MapaProvincia {
  final List<Forma> municipios;
  final Rect limites;
  MapaProvincia(this.municipios) : limites = _union(municipios).inflate(20);
}

/// Un municipio para el buscador.
class Municipio {
  final String ine;
  final String nombre; // tal como lo da el IGN, p. ej. «Ayala/Aiara»
  final String provincia; // id de provincia de la app
  final String clave; // normalizado, para buscar
  Municipio(this.ine, this.nombre, this.provincia)
    : clave = normalizar(nombre.replaceAll('/', ' '));

  /// «Ayala/Aiara» → «Ayala / Aiara», más fácil de leer.
  String get nombreLegible => nombre.replaceAll('/', ' / ');
}

/// Código INE de provincia (dos cifras) → id de la app.
const provinciaPorIne = <String, String>{
  '01': 'alava',
  '02': 'albacete',
  '03': 'alicante',
  '04': 'almeria',
  '05': 'avila',
  '06': 'badajoz',
  '07': 'baleares',
  '08': 'barcelona',
  '09': 'burgos',
  '10': 'caceres',
  '11': 'cadiz',
  '12': 'castellon',
  '13': 'ciudad-real',
  '14': 'cordoba',
  '15': 'a-coruna',
  '16': 'cuenca',
  '17': 'girona',
  '18': 'granada',
  '19': 'guadalajara',
  '20': 'gipuzkoa',
  '21': 'huelva',
  '22': 'huesca',
  '23': 'jaen',
  '24': 'leon',
  '25': 'lleida',
  '26': 'la-rioja',
  '27': 'lugo',
  '28': 'madrid',
  '29': 'malaga',
  '30': 'murcia',
  '31': 'navarra',
  '32': 'ourense',
  '33': 'asturias',
  '34': 'palencia',
  '35': 'las-palmas',
  '36': 'pontevedra',
  '37': 'salamanca',
  '38': 'santa-cruz-de-tenerife',
  '39': 'cantabria',
  '40': 'segovia',
  '41': 'sevilla',
  '42': 'soria',
  '43': 'tarragona',
  '44': 'teruel',
  '45': 'toledo',
  '46': 'valencia',
  '47': 'valladolid',
  '48': 'bizkaia',
  '49': 'zamora',
  '50': 'zaragoza',
  '51': 'ceuta',
  '52': 'melilla',
};

/// Carga (una sola vez) los mapas que van dentro de la app.
class Mapas {
  static MapaEspana? _espana;
  static List<Municipio>? _municipios;
  static final _provincias = <String, MapaProvincia>{};

  static Future<MapaEspana> espana() async {
    if (_espana != null) return _espana!;
    final j = jsonDecode(
      await rootBundle.loadString('assets/mapa/espana.json'),
    ) as Map<String, dynamic>;
    final recuadro = Path();
    final r = (j['recuadroCanarias'] as List).cast<num>();
    recuadro.moveTo(r[0].toDouble(), r[1].toDouble());
    for (var i = 2; i + 1 < r.length; i += 2) {
      recuadro.lineTo(r[i].toDouble(), r[i + 1].toDouble());
    }
    return _espana = MapaEspana(
      [
        for (final p in j['provincias'] as List)
          Forma(p['id'] as String, p['nombre'] as String, trazo(p['anillos'])),
      ],
      [for (final c in j['comunidades'] as List) trazo(c['anillos'])],
      recuadro,
      [
        for (final r in (j['recuadros'] as List?) ?? const [])
          RecuadroMapa(
            r['id'] as String,
            r['etiqueta'] as String,
            Rect.fromLTRB(
              (r['caja'][0] as num).toDouble(),
              (r['caja'][1] as num).toDouble(),
              (r['caja'][2] as num).toDouble(),
              (r['caja'][3] as num).toDouble(),
            ),
          ),
      ],
    );
  }

  static Future<MapaProvincia?> provincia(String id) async {
    if (_provincias[id] != null) return _provincias[id];
    try {
      final j = jsonDecode(
        await rootBundle.loadString('assets/mapa/provincias/$id.json'),
      ) as Map<String, dynamic>;
      return _provincias[id] = MapaProvincia([
        for (final m in j['municipios'] as List)
          Forma(m['ine'] as String, m['nombre'] as String, trazo(m['anillos'])),
      ]);
    } catch (_) {
      return null;
    }
  }

  static Future<List<Municipio>> municipios() async {
    if (_municipios != null) return _municipios!;
    final j = jsonDecode(
      await rootBundle.loadString('assets/mapa/municipios.json'),
    ) as Map<String, dynamic>;
    return _municipios = [
      for (final m in j['municipios'] as List)
        if (provinciaPorIne[(m[0] as String).substring(0, 2)] != null)
          Municipio(
            m[0] as String,
            m[1] as String,
            provinciaPorIne[(m[0] as String).substring(0, 2)]!,
          ),
    ];
  }
}

/// Votos de un municipio.
class ResultadoMunicipio {
  final String ine;
  final int? censo;
  final double? participacion;
  final int? votosValidos;
  final List<ResultadoPartido> resultados;

  ResultadoMunicipio({
    required this.ine,
    required this.censo,
    required this.participacion,
    required this.votosValidos,
    required this.resultados,
  });

  factory ResultadoMunicipio.fromJson(Map<String, dynamic> j) =>
      ResultadoMunicipio(
        ine: j['ine'] as String,
        censo: j['censo'] as int?,
        participacion: (j['participacion'] as num?)?.toDouble(),
        votosValidos: j['votosValidos'] as int?,
        resultados:
            ((j['resultados'] as List?) ?? const [])
                .map(
                  (e) => ResultadoPartido.fromJson({
                    'escanos': 0,
                    ...(e as Map<String, dynamic>),
                  }),
                )
                .toList()
              ..sort((a, b) => b.votos.compareTo(a.votos)),
      );

  ResultadoPartido? get ganador => resultados.firstOrNull;
}

/// Votos por municipio de una provincia en unas elecciones.
class VotosMunicipios {
  final String estado; // provisional | definitivo
  final String nota;
  final List<Fuente> fuentes;
  final Map<String, ResultadoMunicipio> porIne;
  VotosMunicipios(this.estado, this.nota, this.fuentes, this.porIne);

  factory VotosMunicipios.fromJson(Map<String, dynamic> j) => VotosMunicipios(
    (j['estado'] as String?) ?? 'provisional',
    (j['nota'] as String?) ?? '',
    [
      for (final f in (j['fuentes'] as List?) ?? const [])
        Fuente.fromJson(f as Map<String, dynamic>),
    ],
    {
      for (final m in (j['municipios'] as List?) ?? const [])
        (m as Map<String, dynamic>)['ine'] as String:
            ResultadoMunicipio.fromJson(m),
    },
  );

  static final _memoria = <String, VotosMunicipios?>{};
  static final _sinPublicar = <String, DateTime>{};

  /// Descarga los votos (y guarda una copia para usarlos sin conexión).
  /// Devuelve null si todavía no se han publicado.
  static Future<VotosMunicipios?> de(
    String eleccion,
    String provincia, {
    http.Client? cliente,
  }) async {
    final clave = '$eleccion/$provincia';
    if (_memoria.containsKey(clave)) return _memoria[clave];
    // Si hace poco que no estaban, no se vuelve a preguntar todavía.
    final antes = _sinPublicar[clave];
    if (antes != null && DateTime.now().difference(antes).inMinutes < 10) {
      return null;
    }
    final prefs = await SharedPreferences.getInstance();
    final cache = 'cache_municipios_$clave';
    try {
      final r = await (cliente ?? http.Client())
          .get(Uri.parse('${DataRepo.remoteBase}municipios/$clave.json'))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode == 200) {
        final texto = utf8.decode(r.bodyBytes);
        final v = VotosMunicipios.fromJson(
          jsonDecode(texto) as Map<String, dynamic>,
        );
        await prefs.setString(cache, texto);
        return _memoria[clave] = v;
      }
    } catch (_) {}
    final guardado = prefs.getString(cache);
    if (guardado != null) {
      try {
        return _memoria[clave] = VotosMunicipios.fromJson(
          jsonDecode(guardado) as Map<String, dynamic>,
        );
      } catch (_) {}
    }
    _sinPublicar[clave] = DateTime.now(); // puede llegar luego
    return null;
  }
}

/// Dorado de la brújula del icono, para marcar lo elegido en el mapa.
const doradoMapa = Color(0xFFD9A955);
const _bordeOscuro = Color(0xFF0F1A2A);

/// Mapa que se puede acercar (pellizcando o con + y −) y tocar.
///
/// Es un apoyo visual: todo lo que se puede hacer en el mapa se puede hacer
/// también en la lista de debajo, que es la que leen los lectores de pantalla.
class MapaInteractivo extends StatefulWidget {
  final List<Forma> formas;
  final Rect limites;
  final Color? Function(String id) colorDe;
  final Color sinDatos;
  final Color borde;
  final List<Path> bordesGruesos;
  final Path? recuadro;
  final List<RecuadroMapa> recuadros;
  final Color lineaRecuadro;
  final String? resaltado;
  final void Function(Forma f)? alTocar;
  final String descripcion;

  const MapaInteractivo({
    super.key,
    required this.formas,
    required this.limites,
    required this.colorDe,
    required this.sinDatos,
    required this.borde,
    required this.descripcion,
    this.bordesGruesos = const [],
    this.recuadro,
    this.recuadros = const [],
    this.lineaRecuadro = const Color(0xFF8A8F98),
    this.resaltado,
    this.alTocar,
  });

  @override
  State<MapaInteractivo> createState() => _MapaInteractivoState();
}

class _MapaInteractivoState extends State<MapaInteractivo> {
  final _ctrl = TransformationController();
  double _zoom = 1;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() {
      final z = _ctrl.value.getMaxScaleOnAxis();
      if ((z - _zoom).abs() > 0.05) setState(() => _zoom = z);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _zoomBoton(double factor, Size tam) {
    final actual = _ctrl.value.getMaxScaleOnAxis();
    final nuevo = (actual * factor).clamp(1.0, 12.0);
    final f = nuevo / actual;
    final c = tam.center(Offset.zero);
    // Acercar o alejar respecto al centro de lo que se ve.
    final m = Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(f, f, 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
    _ctrl.value = m.multiplied(_ctrl.value);
    if (nuevo == 1) _ctrl.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.limites;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, cons) {
            final ancho = cons.maxWidth;
            final alto = ancho * l.height / l.width;
            final tam = Size(ancho, alto);
            final escala = ancho / l.width;
            return Semantics(
              label: widget.descripcion,
              image: true,
              excludeSemantics: true,
              child: ClipRect(
                child: SizedBox(
                  width: ancho,
                  height: alto,
                  child: InteractiveViewer(
                    transformationController: _ctrl,
                    minScale: 1,
                    maxScale: 12,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: widget.alTocar == null
                          ? null
                          : (d) {
                              final p = d.localPosition / escala + l.topLeft;
                              for (final r in widget.recuadros) {
                                if (!r.caja.contains(p)) continue;
                                final f = widget.formas
                                    .where((f) => f.id == r.id)
                                    .firstOrNull;
                                if (f != null) widget.alTocar!(f);
                                return;
                              }
                              for (final f in widget.formas) {
                                if (f.limites.contains(p) &&
                                    f.contorno.contains(p)) {
                                  widget.alTocar!(f);
                                  return;
                                }
                              }
                            },
                      child: CustomPaint(
                        size: tam,
                        painter: _PintaMapa(
                          formas: widget.formas,
                          limites: l,
                          colorDe: widget.colorDe,
                          sinDatos: widget.sinDatos,
                          borde: widget.borde,
                          bordesGruesos: widget.bordesGruesos,
                          recuadro: widget.recuadro,
                          recuadros: widget.recuadros,
                          lineaRecuadro: widget.lineaRecuadro,
                          resaltado: widget.resaltado,
                          zoom: _zoom,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, cons) {
            final l2 = widget.limites;
            final tam = Size(
              cons.maxWidth,
              cons.maxWidth * l2.height / l2.width,
            );
            return Row(
              children: [
                Expanded(
                  child: Text(
                    widget.alTocar == null
                        ? 'Pellizca o usa + y − para acercar.'
                        : 'Toca para abrir. Pellizca o usa + y − para acercar.',
                    style: tt.bodyMedium,
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Alejar el mapa',
                  onPressed: _zoom <= 1.01
                      ? null
                      : () => _zoomBoton(1 / 1.8, tam),
                  icon: const Icon(Icons.remove),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: 'Acercar el mapa',
                  onPressed: _zoom >= 11.9 ? null : () => _zoomBoton(1.8, tam),
                  icon: const Icon(Icons.add),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PintaMapa extends CustomPainter {
  final List<Forma> formas;
  final Rect limites;
  final Color? Function(String id) colorDe;
  final Color sinDatos;
  final Color borde;
  final List<Path> bordesGruesos;
  final Path? recuadro;
  final List<RecuadroMapa> recuadros;
  final Color lineaRecuadro;
  final String? resaltado;
  final double zoom;

  _PintaMapa({
    required this.formas,
    required this.limites,
    required this.colorDe,
    required this.sinDatos,
    required this.borde,
    required this.bordesGruesos,
    required this.recuadro,
    required this.recuadros,
    required this.lineaRecuadro,
    required this.resaltado,
    required this.zoom,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / limites.width;
    // Grosor en píxeles de pantalla, sea cual sea el zoom.
    double px(double v) => v / (s * zoom);
    canvas.save();
    canvas.scale(s);
    canvas.translate(-limites.left, -limites.top);
    final relleno = Paint()..style = PaintingStyle.fill;
    final linea = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..color = borde
      ..strokeWidth = px(0.7);
    for (final f in formas) {
      relleno.color = colorDe(f.id) ?? sinDatos;
      canvas.drawPath(f.contorno, relleno);
      canvas.drawPath(f.contorno, linea);
    }
    final gruesa = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..color = _bordeOscuro
      ..strokeWidth = px(1.4);
    for (final b in bordesGruesos) {
      canvas.drawPath(b, gruesa);
    }
    final marco = Paint()
      ..style = PaintingStyle.stroke
      ..color = lineaRecuadro
      ..strokeWidth = px(1);
    if (recuadro != null) canvas.drawPath(recuadro!, marco);
    for (final r in recuadros) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(r.caja, Radius.circular(px(6))),
        marco,
      );
      // El nombre, en píxeles de pantalla legibles sea cual sea el zoom.
      final tp = TextPainter(
        text: TextSpan(
          text: r.etiqueta,
          style: TextStyle(
            color: lineaRecuadro,
            fontSize: px(13),
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(r.caja.center.dx - tp.width / 2, r.caja.top + px(4)),
      );
    }
    final r = formas.where((f) => f.id == resaltado).firstOrNull;
    if (r != null) {
      canvas.drawPath(
        r.contorno,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..color = _bordeOscuro
          ..strokeWidth = px(6),
      );
      canvas.drawPath(
        r.contorno,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..color = doradoMapa
          ..strokeWidth = px(3.5),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PintaMapa old) =>
      old.zoom != zoom ||
      old.resaltado != resaltado ||
      old.formas != formas ||
      old.colorDe != colorDe ||
      old.sinDatos != sinDatos;
}
