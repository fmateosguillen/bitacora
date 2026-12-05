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
  'noticia',
  'noticias',
  'novedades',
  'ultimas',
  'ultimo',
  'todo',
  'toda',
  'todos',
  'todas',
  'esta',
  'este',
  'esto',
  'eso',
  'esa',
  'ese',
  'entre',
  'contra',
  'hacer',
  'hace',
  'dice',
  'dijo',
  'ver',
  'saber',
  'quiero',
  'informacion',
  'pasa',
  'ocurrido',
  'ocurrio',
};

/// Pasa a minúsculas sin tildes y cambia signos y guiones por espacios:
/// «Castilla-La Mancha» y «castilla la mancha» quedan iguales.
String plano(String s) =>
    normalizar(s).replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

/// Raíz de una palabra, para que coincidan plural y singular, masculino y
/// femenino y palabras de la misma familia («sanitario» y «sanitaria»,
/// «universidad» y «universitaria», «leyes» y «ley»).
String raiz(String w) {
  var r = w;
  if (r.length > 4 && r.endsWith('es')) {
    r = r.substring(0, r.length - 2);
  } else if (r.length > 4 && r.endsWith('s')) {
    r = r.substring(0, r.length - 1);
  }
  if (r.length >= 10) {
    r = r.substring(0, r.length - 3);
  } else if (r.length > 6) {
    r = r.substring(0, r.length - 2);
  } else if (r.length > 4 && 'aeo'.contains(r[r.length - 1])) {
    r = r.substring(0, r.length - 1);
  }
  return r;
}

/// ¿El texto (ya pasado por [plano] y con espacios a los lados) dice esta
/// palabra o expresión? Las palabras sueltas se comparan por el principio
/// de cada palabra del texto, nunca por el medio: «ione» no encaja en
/// «elecciones». Las siglas cortas tienen que estar enteras.
bool dice(String texto, String w) {
  if (w.isEmpty) return false;
  if (w.contains(' ')) return texto.contains(' $w ');
  if (w.length <= 3) return texto.contains(' $w ');
  return texto.contains(' ${raiz(w)}');
}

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

  /// Solo en lo que sale de la frase escrita: qué palabra activó cada filtro
  /// («tema:justicia» → «fiscal»). Un hecho cumple ese filtro si lleva la
  /// etiqueta O si su texto dice la palabra, para no perder noticias mal
  /// etiquetadas. Lo elegido a mano en la hoja de filtros es estricto.
  Map<String, Set<String>> pistas = {};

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
    ..periodo = periodo
    ..pistas = {
      for (final e in pistas.entries) e.key: {...e.value},
    };

  void _pista(String clave, String palabra) =>
      (pistas[clave] ??= {}).add(palabra);
}

/// Lo que la app ha entendido de una frase.
class Interpretacion {
  final Filtros filtros;
  final List<String> palabras; // lo que queda para buscar en el texto
  final List<String> explicacion; // para mostrar «He entendido: …»

  Interpretacion(this.filtros, this.palabras, this.explicacion);
}

const _meses = {
  'enero': 1,
  'febrero': 2,
  'marzo': 3,
  'abril': 4,
  'mayo': 5,
  'junio': 6,
  'julio': 7,
  'agosto': 8,
  'septiembre': 9,
  'setiembre': 9,
  'octubre': 10,
  'noviembre': 11,
  'diciembre': 12,
};

const _nombreMes = [
  '',
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// Formas de llamar a un partido que no son su nombre oficial.
const _aliasPartidos = {
  'socialistas': 'psoe',
  'socialista': 'psoe',
  'partido socialista': 'psoe',
  'populares': 'pp',
  'bildu': 'bildu',
  'upn': 'upn',
  'esquerra': 'erc',
  'eaj': 'pnv',
};

/// Partidos cuyo nombre es una palabra corriente: solo cuentan si se
/// escriben en mayúsculas («PUEDE»), para que «qué puede hacer» no filtre
/// por ese partido.
const _nombresCorrientes = {'puede'};

class Buscador {
  final Datos datos;
  final DateTime hoy;
  Buscador(this.datos, {DateTime? hoy}) : hoy = _dia(hoy ?? DateTime.now());

  static DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);

  static String _fecha(DateTime d) =>
      '${d.day} de ${_nombreMes[d.month]} de ${d.year}';

  /// Convierte una frase como «medidas para la mujer del PP antes de Sánchez»
  /// en filtros (partido PP, tema igualdad, fecha anterior al 2-6-2018) más
  /// las palabras que sobran.
  Interpretacion interpretar(String frase) {
    final f = Filtros();
    final expl = <String>[];

    // Fechas con barras o guiones («5/12», «05-12-2026») antes de quitar
    // los signos.
    var s0 = normalizar(frase);
    final barras = RegExp(
      r'(?<![\d/-])(\d{1,2})[/-](\d{1,2})(?:[/-](\d{2,4}))?(?![\d/-])',
    ).firstMatch(s0);
    DateTime? diaBarras;
    if (barras != null) {
      final d = int.parse(barras.group(1)!);
      final m = int.parse(barras.group(2)!);
      final y = barras.group(3) == null
          ? null
          : int.parse(barras.group(3)!) +
                (barras.group(3)!.length == 2 ? 2000 : 0);
      diaBarras = _diaValido(d, m, y);
      if (diaBarras != null) s0 = s0.replaceFirst(barras.group(0)!, ' ');
    }
    var t = ' ${plano(s0)} ';

    String? forma(String txt, String w) {
      // La palabra tal cual o en plural («feminista» → «feministas»).
      for (final f in [w, '${w}s', '${w}es']) {
        if (txt.contains(' $f ')) return f;
      }
      return null;
    }

    String quitar(String txt, String trozo) =>
        txt.replaceFirst(' $trozo ', ' ');

    // 1. Épocas: «antes de Sánchez», «con Rajoy», «después de Aznar».
    Periodo?
    conPeriodo; // «con X» puede ser época o persona: se decide al final
    String? conNombre;
    var otraFecha = false;
    for (final p in datos.temas.periodos) {
      for (final al in [
        ...p.alias,
      ]..sort((a, b) => b.length.compareTo(a.length))) {
        final a = plano(al);
        for (final (prefijo, tipo) in [
          ('antes del gobierno de', 'antes'),
          ('antes de', 'antes'),
          ('despues de', 'despues'),
          ('tras', 'despues'),
          ('con', 'con'),
          ('durante', 'con'),
          ('gobierno de', 'con'),
          ('en la epoca de', 'con'),
        ]) {
          final trozo = '$prefijo $a';
          // «con Felipe VI» habla del Rey, no de Felipe González.
          if (t.contains(' $trozo ') && !t.contains(' $trozo vi ')) {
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
              if (prefijo == 'con') {
                conPeriodo = p;
                conNombre = a;
              }
            }
          }
        }
      }
    }

    // 2. Fechas: «hoy», «ayer», «esta semana», «5 de diciembre»,
    // «noviembre», «29-N», «en 2025».
    void rango(DateTime desde, DateTime hasta, String texto, String? lado) {
      otraFecha = true;
      if (lado == 'desde') {
        f.desde = desde;
        expl.add('Desde el ${texto.replaceFirst(RegExp(r'^El '), '')}');
      } else if (lado == 'hasta') {
        f.hasta = hasta;
        expl.add('Hasta el ${texto.replaceFirst(RegExp(r'^El '), '')}');
      } else {
        f.desde = desde;
        f.hasta = hasta;
        expl.add(texto);
      }
    }

    String? lado(String? prefijo) => switch (prefijo) {
      'desde' ||
      'a partir de' ||
      'a partir del' ||
      'despues de' ||
      'despues del' => 'desde',
      'hasta' || 'antes de' || 'antes del' => 'hasta',
      _ => null,
    };
    const pre =
        r'(?:(desde|hasta|a partir del?|antes del?|despues del?) )?(?:(?:el|del|de|en|la|los) )?';

    final relativos = <String, (DateTime, DateTime, String)>{
      'anteayer': (
        hoy.subtract(const Duration(days: 2)),
        hoy.subtract(const Duration(days: 2)),
        'Anteayer',
      ),
      'ayer': (
        hoy.subtract(const Duration(days: 1)),
        hoy.subtract(const Duration(days: 1)),
        'Ayer',
      ),
      'hoy': (hoy, hoy, 'Hoy'),
      'esta semana': (
        hoy.subtract(Duration(days: hoy.weekday - 1)),
        hoy,
        'Esta semana',
      ),
      'semana pasada': (
        hoy.subtract(Duration(days: hoy.weekday + 6)),
        hoy.subtract(Duration(days: hoy.weekday)),
        'La semana pasada',
      ),
      'ultima semana': (
        hoy.subtract(const Duration(days: 6)),
        hoy,
        'Últimos 7 días',
      ),
      'este mes': (DateTime(hoy.year, hoy.month), hoy, 'Este mes'),
      'mes pasado': (
        DateTime(hoy.year, hoy.month - 1),
        DateTime(hoy.year, hoy.month, 0),
        'El mes pasado',
      ),
    };
    var fechaHecha = false;
    for (final e in relativos.entries) {
      final m = RegExp(' $pre${e.key} ').firstMatch(t);
      if (m != null) {
        t = t.replaceFirst(m.group(0)!, ' ');
        rango(e.value.$1, e.value.$2, e.value.$3, lado(m.group(1)));
        fechaHecha = true;
        break;
      }
    }

    final mesesAlt = _meses.keys.join('|');
    if (!fechaHecha && diaBarras != null) {
      rango(diaBarras, diaBarras, 'El ${_fecha(diaBarras)}', null);
      fechaHecha = true;
    }
    if (!fechaHecha) {
      // «5 de diciembre (de 2026)», «5 diciembre».
      final m = RegExp(
        ' $pre(\\d{1,2}) (?:de )?($mesesAlt)(?: (?:de |del )?((?:19|20)\\d\\d))? ',
      ).firstMatch(t);
      // «29-N», «23J»: solo con iniciales que no se confunden.
      final n = m == null
          ? RegExp(' $pre(\\d{1,2}) ?([ndsf]) ').firstMatch(t)
          : null;
      if (m != null || n != null) {
        final x = (m ?? n)!;
        final d = int.parse(x.group(2)!);
        final mes = m != null
            ? _meses[x.group(3)]!
            : const {'n': 11, 'd': 12, 's': 9, 'f': 2}[x.group(3)]!;
        final y = m?.group(4) == null ? null : int.parse(m!.group(4)!);
        final dia = _diaValido(d, mes, y);
        if (dia != null) {
          t = t.replaceFirst(x.group(0)!, ' ');
          rango(dia, dia, 'El ${_fecha(dia)}', lado(x.group(1)));
          fechaHecha = true;
        }
      }
    }
    if (!fechaHecha) {
      // «noviembre», «en noviembre de 2026».
      final m = RegExp(' $pre($mesesAlt)(?: (?:de |del )?((?:19|20)\\d\\d))? ')
          .firstMatch(t);
      if (m != null) {
        final mes = _meses[m.group(2)]!;
        var y = m.group(3) == null ? hoy.year : int.parse(m.group(3)!);
        if (m.group(3) == null && mes > hoy.month) y--;
        t = t.replaceFirst(m.group(0)!, ' ');
        final nombre = _nombreMes[mes];
        rango(
          DateTime(y, mes),
          DateTime(y, mes + 1, 0),
          '${nombre[0].toUpperCase()}${nombre.substring(1)} de $y',
          lado(m.group(1)),
        );
        fechaHecha = true;
      }
    }
    if (!fechaHecha) {
      // «en 2025», «2026».
      final m = RegExp(' $pre((?:19[7-9]|20\\d)\\d) ').firstMatch(t);
      if (m != null) {
        final y = int.parse(m.group(2)!);
        t = t.replaceFirst(m.group(0)!, ' ');
        rango(DateTime(y), DateTime(y, 12, 31), 'Año $y', lado(m.group(1)));
      }
    }

    // 3. Partidos, por siglas, nombre o apodo (el más largo primero).
    final candidatos = <(String, String)>[];
    for (final p in datos.congreso.partidos) {
      candidatos.add((plano(p.nombre), p.id));
      candidatos.add((plano(p.nombreLargo), p.id));
    }
    for (final e in _aliasPartidos.entries) {
      if (datos.congreso.partido(e.value) != null) {
        candidatos.add((e.key, e.value));
      }
    }
    candidatos.sort((a, b) => b.$1.length.compareTo(a.$1.length));
    for (final (nombre, id) in candidatos) {
      if (nombre.length < 2) continue;
      if (RegExp(r'^\d+$').hasMatch(nombre)) continue; // «29»: es una fecha
      if (_nombresCorrientes.contains(nombre) &&
          !frase.contains(nombre.toUpperCase())) {
        continue;
      }
      if (t.contains(' $nombre ')) {
        t = quitar(t, nombre);
        // Un nombre que es palabra corriente no se busca en el texto.
        if (!_nombresCorrientes.contains(nombre)) {
          f._pista('partido:$id', nombre);
        }
        if (f.partidos.add(id)) {
          expl.add(datos.congreso.partido(id)?.nombre ?? id);
        }
      }
    }

    // 3b. Territorios: «vivienda en Sevilla», «Canarias».
    final zonas = [for (final (n, id) in candidatosTerritorio()) (plano(n), id)]
      ..sort((a, b) => b.$1.length.compareTo(a.$1.length));
    for (final (nombre, id) in zonas) {
      if (nombre.length < 3) continue;
      if (t.contains(' $nombre ')) {
        t = quitar(t, nombre);
        f._pista('zona:$id', nombre);
        if (f.territorios.add(id)) expl.add('En ${nombreTerritorio(id)}');
      }
    }

    // 4. Temas y subtemas, por nombre o sinónimo.
    final temasCand = <(String, Tema)>[];
    for (final tm in datos.temas.temas) {
      for (final x in [tm, ...tm.subtemas]) {
        temasCand.add((plano(x.nombre), x));
        for (final s in x.sinonimos) {
          temasCand.add((plano(s), x));
        }
      }
    }
    temasCand.sort((a, b) => b.$1.length.compareTo(a.$1.length));
    for (final (palabra, tema) in temasCand) {
      final encontrada = forma(t, palabra);
      if (encontrada != null) {
        t = quitar(t, encontrada);
        f._pista('tema:${tema.id}', encontrada);
        if (f.temas.add(tema.id)) expl.add('Tema: ${tema.nombre}');
      }
    }

    // 5. Tipos y sello.
    const tipos = {
      'leyes': ('ley', ['ley']),
      'ley': ('ley', ['ley']),
      'boe': ('boe', ['boe']),
      'votacion': ('votacion', _votar),
      'votaciones': ('votacion', _votar),
    };
    for (final e in tipos.entries) {
      if (t.contains(' ${e.key} ')) {
        t = quitar(t, e.key);
        f.tipos.add(e.value.$1);
        for (final w in e.value.$2) {
          f._pista('tipo:${e.value.$1}', w);
        }
      }
    }
    final sello = RegExp(r' contrastad[ao]s? ').firstMatch(t);
    if (sello != null) {
      t = t.replaceFirst(sello.group(0)!, ' ');
      f.sello = 'contrastado';
      expl.add('Solo contrastadas');
    }

    var palabras = t
        .split(' ')
        .where((w) => w.length > 2 && !_vacias.contains(w))
        .toList();

    // «Qué pasó con Sánchez»: si no hay nada más, se busca a la persona,
    // no toda su época de gobierno.
    if (conPeriodo != null &&
        palabras.isEmpty &&
        !otraFecha &&
        f.temas.isEmpty &&
        f.partidos.isEmpty &&
        f.territorios.isEmpty &&
        f.tipos.isEmpty &&
        f.sello == null) {
      f.desde = null;
      f.hasta = null;
      f.periodo = null;
      expl.remove(conPeriodo.nombre);
      palabras = conNombre!.split(' ').where((w) => w.length > 2).toList();
    }
    return Interpretacion(f, palabras, expl);
  }

  /// Un día que exista; sin año, el más reciente que no sea futuro.
  DateTime? _diaValido(int d, int m, int? y) {
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    var anio = y ?? hoy.year;
    var r = DateTime(anio, m, d);
    if (r.month != m) return null; // 31 de noviembre
    if (y == null && r.isAfter(hoy)) {
      anio--;
      r = DateTime(anio, m, d);
    }
    return r;
  }

  /// Palabras clave de un tema, incluidos sus sinónimos y subtemas.
  bool _encajaTema(Hecho h, String temaId) {
    if (h.temas.contains(temaId) || h.subtemas.contains(temaId)) return true;
    final tm = datos.temas.tema(temaId);
    if (tm == null) return false;
    // Un tema padre incluye sus subtemas.
    return tm.subtemas.any((s) => h.subtemas.contains(s.id));
  }

  String _texto(Hecho h) =>
      ' ${plano([
        h.titulo,
        h.resumen,
        h.queSignifica,
        ...h.etiquetas,
        for (final t in [...h.temas, ...h.subtemas]) datos.temas.tema(t)?.nombre ?? t,
        for (final p in h.partidos) ...[datos.congreso.partido(p)?.nombre ?? p, datos.congreso.partido(p)?.nombreLargo ?? ''],
        // Los titulares de las fuentes también cuentan: nombran a personas
        // y medios que no siempre salen en el resumen.
        for (final fu in h.fuentes) fu.nombre,
        h.documentoEsperado ?? '',
      ].join(' '))} ';

  /// Devuelve los hechos que cumplen los filtros, ordenados por relevancia
  /// y, a igualdad, del más reciente al más antiguo.
  List<Hecho> buscar(Filtros f, List<String> palabras) {
    final res = <(Hecho, int)>[];
    for (final e in datos.entradas) {
      for (final h in e.hechos) {
        if (f.sello != null && h.sello != f.sello) continue;
        if (f.desde != null && h.fecha.isBefore(f.desde!)) continue;
        if (f.hasta != null && h.fecha.isAfter(f.hasta!)) continue;
        final txt = _texto(h);
        final titulo = ' ${plano(h.titulo)} ';
        var puntos = 0;

        // Un filtro sacado de la frase se cumple con la etiqueta o con la
        // palabra en el texto; uno elegido a mano, solo con la etiqueta.
        int? cumple(String clave, bool etiqueta) {
          var p = etiqueta ? 2 : 0;
          final ws = f.pistas[clave] ?? const <String>{};
          // Partidos y zonas, con el nombre entero: «Junts» no es «juntas».
          final entero =
              clave.startsWith('partido:') || clave.startsWith('zona:');
          bool en(String texto, String w) =>
              entero ? texto.contains(' $w ') : dice(texto, w);
          if (ws.any((w) => en(titulo, w))) {
            p += 2;
          } else if (ws.any((w) => en(txt, w))) {
            p += 1;
          }
          return p > 0 ? p : null;
        }

        int? grupo(Set<String> ids, String tipo, bool Function(String) tiene) {
          int? mejor;
          for (final id in ids) {
            final p = cumple('$tipo:$id', tiene(id));
            if (p != null && (mejor == null || p > mejor)) mejor = p;
          }
          return mejor;
        }

        if (f.tipos.isNotEmpty) {
          final p = grupo(f.tipos, 'tipo', (x) => h.tipo == x);
          if (p == null) continue;
          puntos += p;
        }
        if (f.partidos.isNotEmpty) {
          final p = grupo(f.partidos, 'partido', h.partidos.contains);
          if (p == null) continue;
          puntos += p;
        }
        if (f.temas.isNotEmpty) {
          var vale = true;
          for (final tm in f.temas) {
            final p = cumple('tema:$tm', _encajaTema(h, tm));
            if (p == null) {
              vale = false;
              break;
            }
            puntos += p;
          }
          if (!vale) continue;
        }
        if (f.territorios.isNotEmpty) {
          final p = grupo(
            f.territorios,
            'zona',
            (z) => afectaEnConcreto(h.territorios, {z}),
          );
          if (p == null) continue;
          puntos += p;
        }

        if (palabras.isNotEmpty) {
          var encontradas = 0;
          for (final w in palabras) {
            if (dice(titulo, w)) {
              puntos += 3;
              encontradas++;
            } else if (dice(txt, w)) {
              puntos += 1;
              encontradas++;
            }
          }
          if (encontradas == 0) continue;
          if (encontradas == palabras.length && palabras.length > 1) {
            puntos += 2;
          }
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

/// Palabras que indican que se votó algo.
const _votar = ['votacion', 'votaron', 'votado', 'voto', 'vota', 'unanimidad'];
