import 'models.dart';
import 'territorios.dart';

/// Quita tildes y pasa a minúsculas, para comparar sin fallos.
String normalizar(String s) {
  const de = 'áàäâéèëêíìïîóòöôúùüûñç';
  const a = 'aaaaeeeeiiiioooouuuunc';
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = de.indexOf(ch);
    b.write(i >= 0 ? a[i] : ch);
  }
  return b.toString();
}

/// Palabras que no aportan nada a una búsqueda («que», «el», «de»…).
bool esVacia(String w) => _vacias.contains(w);

const _vacias = {
  'que',
  'cual',
  'cuales',
  'como',
  'cuando',
  'donde',
  'quien',
  'quienes',
  'el',
  'la',
  'los',
  'las',
  'un',
  'una',
  'unos',
  'unas',
  'de',
  'del',
  'al',
  'a',
  'en',
  'y',
  'o',
  'e',
  'u',
  'por',
  'para',
  'con',
  'sin',
  'sobre',
  'se',
  'su',
  'sus',
  'lo',
  'le',
  'les',
  'es',
  'son',
  'fue',
  'ha',
  'han',
  'hizo',
  'hicieron',
  'implemento',
  'implementaron',
  'aprobo',
  'aprobaron',
  'medidas',
  'medida',
  'cosas',
  'mi',
  'me',
  'hay',
  'hubo',
  'ya',
  'mas',
  'muy',
  'pasado',
  'paso',
  'gobierno',
  'partido',
};

/// Filtros activos. Se rellenan a mano (pantalla de filtros) o al
/// interpretar la frase escrita.
class Filtros {
  Set<String> tipos = {};
  Set<String> temas = {}; // temas o subtemas
  Set<String> partidos = {};
  Set<String> territorios = {}; // comunidades o provincias
  String? sello;
  DateTime? desde;
  DateTime? hasta;
  String? periodo; // id del periodo de gobierno, para mostrarlo

  bool get vacios =>
      tipos.isEmpty &&
      temas.isEmpty &&
      partidos.isEmpty &&
      territorios.isEmpty &&
      sello == null &&
      desde == null &&
      hasta == null;

  Filtros copia() => Filtros()
    ..tipos = {...tipos}
    ..temas = {...temas}
    ..partidos = {...partidos}
    ..territorios = {...territorios}
    ..sello = sello
    ..desde = desde
    ..hasta = hasta
    ..periodo = periodo;
}

/// Lo que la app ha entendido de una frase.
class Interpretacion {
  final Filtros filtros;
  final List<String> palabras; // lo que queda para buscar en el texto
  final List<String> explicacion; // para mostrar «He entendido: …»

  Interpretacion(this.filtros, this.palabras, this.explicacion);
}

class Buscador {
  final Datos datos;
  Buscador(this.datos);

  /// Convierte una frase como «medidas para la mujer del PP antes de Sánchez»
  /// en filtros (partido PP, tema igualdad, fecha anterior al 2-6-2018) más
  /// las palabras que sobran.
  Interpretacion interpretar(String frase) {
    final f = Filtros();
    final expl = <String>[];
    var t =
        ' ${normalizar(frase).replaceAll(RegExp(r'[¿?¡!.,;:«»"()]'), ' ')} ';
    t = t.replaceAll(RegExp(r'\s+'), ' ');

    // Busca la palabra tal cual o en plural («feminista» → «feministas»).
    String? forma(String txt, String w) {
      for (final f in [w, '${w}s', '${w}es']) {
        if (txt.contains(' $f ')) return f;
      }
      return null;
    }

    String quitar(String txt, String trozo) =>
        txt.replaceFirst(' $trozo ', ' ');

    // 1. Épocas: «antes de Sánchez», «con Rajoy», «después de Aznar», «en 2025».
    for (final p in datos.temas.periodos) {
      for (final al in [
        ...p.alias,
      ]..sort((a, b) => b.length.compareTo(a.length))) {
        final a = normalizar(al);
        for (final (prefijo, tipo) in [
          ('antes de', 'antes'),
          ('antes del gobierno de', 'antes'),
          ('despues de', 'despues'),
          ('tras', 'despues'),
          ('con', 'con'),
          ('durante', 'con'),
          ('gobierno de', 'con'),
          ('en la epoca de', 'con'),
        ]) {
          final trozo = '$prefijo $a';
          if (t.contains(' $trozo ')) {
            t = quitar(t, trozo);
            if (tipo == 'antes') {
              f.hasta = p.desde.subtract(const Duration(days: 1));
              expl.add('Antes de ${p.presidente}');
            } else if (tipo == 'despues') {
              f.desde = p.hasta?.add(const Duration(days: 1)) ?? p.desde;
              expl.add('Después de ${p.presidente}');
            } else {
              f.desde = p.desde;
              f.hasta = p.hasta;
              f.periodo = p.id;
              expl.add(p.nombre);
            }
          }
        }
      }
    }
    final anio = RegExp(r' (?:en|del|de) (19[7-9]\d|20\d\d) ').firstMatch(t);
    if (anio != null) {
      final y = int.parse(anio.group(1)!);
      f.desde = DateTime(y);
      f.hasta = DateTime(y, 12, 31);
      t = t.replaceFirst(anio.group(0)!, ' ');
      expl.add('Año $y');
    }

    // 2. Partidos, por siglas o nombre (el más largo primero).
    final candidatos = <(String, String)>[];
    for (final p in datos.congreso.partidos) {
      candidatos.add((normalizar(p.nombre), p.id));
      candidatos.add((normalizar(p.nombreLargo), p.id));
    }
    candidatos.sort((a, b) => b.$1.length.compareTo(a.$1.length));
    for (final (nombre, id) in candidatos) {
      if (nombre.length < 2) continue;
      if (t.contains(' $nombre ')) {
        t = quitar(t, nombre);
        if (f.partidos.add(id)) {
          expl.add(datos.congreso.partido(id)?.nombre ?? id);
        }
      }
    }

    // 2b. Territorios: «vivienda en Sevilla», «Canarias».
    for (final (nombre, id) in candidatosTerritorio()) {
      if (nombre.length < 3) continue;
      if (t.contains(' $nombre ')) {
        t = quitar(t, nombre);
        if (f.territorios.add(id)) expl.add('En ${nombreTerritorio(id)}');
      }
    }

    // 3. Temas y subtemas, por nombre o sinónimo.
    final temasCand = <(String, Tema)>[];
    for (final tm in datos.temas.temas) {
      for (final x in [tm, ...tm.subtemas]) {
        temasCand.add((normalizar(x.nombre), x));
        for (final s in x.sinonimos) {
          temasCand.add((normalizar(s), x));
        }
      }
    }
    temasCand.sort((a, b) => b.$1.length.compareTo(a.$1.length));
    for (final (palabra, tema) in temasCand) {
      final encontrada = forma(t, palabra);
      if (encontrada != null) {
        t = quitar(t, encontrada);
        if (f.temas.add(tema.id)) expl.add('Tema: ${tema.nombre}');
      }
    }

    // 4. Tipos.
    const tipos = {
      'leyes': 'ley',
      'ley': 'ley',
      'boe': 'boe',
      'votacion': 'votacion',
      'votaciones': 'votacion',
      'elecciones': 'elecciones',
    };
    for (final e in tipos.entries) {
      if (t.contains(' ${e.key} ')) {
        t = quitar(t, e.key);
        f.tipos.add(e.value);
      }
    }

    final palabras = t
        .split(' ')
        .where((w) => w.length > 2 && !_vacias.contains(w))
        .toList();
    return Interpretacion(f, palabras, expl);
  }

  /// Palabras clave de un tema, incluidos sus sinónimos y subtemas.
  bool _encajaTema(Hecho h, String temaId) {
    if (h.temas.contains(temaId) || h.subtemas.contains(temaId)) return true;
    final tm = datos.temas.tema(temaId);
    if (tm == null) return false;
    // Un tema padre incluye sus subtemas.
    return tm.subtemas.any((s) => h.subtemas.contains(s.id));
  }

  String _texto(Hecho h) => normalizar(
    [
      h.titulo,
      h.resumen,
      h.queSignifica,
      ...h.etiquetas,
      for (final t in [...h.temas, ...h.subtemas])
        datos.temas.tema(t)?.nombre ?? t,
      for (final p in h.partidos) ...[
        datos.congreso.partido(p)?.nombre ?? p,
        datos.congreso.partido(p)?.nombreLargo ?? '',
      ],
    ].join(' '),
  );

  /// Devuelve los hechos que cumplen los filtros, ordenados por relevancia
  /// y, a igualdad, del más reciente al más antiguo.
  List<Hecho> buscar(Filtros f, List<String> palabras) {
    final res = <(Hecho, int)>[];
    for (final e in datos.entradas) {
      for (final h in e.hechos) {
        if (f.tipos.isNotEmpty && !f.tipos.contains(h.tipo)) continue;
        if (f.partidos.isNotEmpty && !f.partidos.any(h.partidos.contains)) {
          continue;
        }
        if (f.temas.isNotEmpty && !f.temas.every((t) => _encajaTema(h, t))) {
          continue;
        }
        if (f.territorios.isNotEmpty &&
            !afectaEnConcreto(h.territorios, f.territorios)) {
          continue;
        }
        if (f.sello != null && h.sello != f.sello) continue;
        if (f.desde != null && h.fecha.isBefore(f.desde!)) continue;
        if (f.hasta != null && h.fecha.isAfter(f.hasta!)) continue;
        var puntos = 0;
        if (palabras.isNotEmpty) {
          final txt = _texto(h);
          final titulo = normalizar(h.titulo);
          for (final w in palabras) {
            // Coincidencia por raíz, para que «escaños» encuentre «escaño».
            final raiz = w.length > 5 ? w.substring(0, w.length - 2) : w;
            if (titulo.contains(raiz)) {
              puntos += 3;
            } else if (txt.contains(raiz)) {
              puntos += 1;
            }
          }
          if (puntos == 0) continue;
        }
        res.add((h, puntos));
      }
    }
    res.sort((a, b) {
      final c = b.$2.compareTo(a.$2);
      return c != 0 ? c : b.$1.fecha.compareTo(a.$1.fecha);
    });
    return [for (final r in res) r.$1];
  }
}
