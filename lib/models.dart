// Modelos de datos de Bitácora. Se leen de los JSON de la carpeta data/.

class Fuente {
  final String nombre;
  final String url;
  final String tipo; // oficial | protagonista | prensa

  Fuente({required this.nombre, required this.url, required this.tipo});

  factory Fuente.fromJson(Map<String, dynamic> j) => Fuente(
    nombre: j['nombre'] as String,
    url: j['url'] as String,
    tipo: (j['tipo'] as String?) ?? 'prensa',
  );
}

List<Fuente> _fuentes(dynamic l) => ((l as List?) ?? const [])
    .map((e) => Fuente.fromJson(e as Map<String, dynamic>))
    .toList();

class Fase {
  final String id;
  final String nombre;
  final String estado; // hecho | actual | pendiente
  final DateTime? fecha;
  final String explicacion;

  Fase({
    required this.id,
    required this.nombre,
    required this.estado,
    required this.fecha,
    required this.explicacion,
  });

  factory Fase.fromJson(Map<String, dynamic> j) => Fase(
    id: j['id'] as String,
    nombre: j['nombre'] as String,
    estado: j['estado'] as String,
    fecha: j['fecha'] == null ? null : DateTime.parse(j['fecha'] as String),
    explicacion: j['explicacion'] as String,
  );
}

class Gobierno {
  final String estado;
  final String titulo;
  final String presidente;
  final String explicacion;
  final List<Fase> fases;
  final List<Fuente> fuentes;

  Gobierno({
    required this.estado,
    required this.titulo,
    required this.presidente,
    required this.explicacion,
    required this.fases,
    required this.fuentes,
  });

  Fase? get faseActual => fases.where((f) => f.estado == 'actual').firstOrNull;

  factory Gobierno.fromJson(Map<String, dynamic> j) => Gobierno(
    estado: j['estado'] as String,
    titulo: j['titulo'] as String,
    presidente: j['presidente'] as String,
    explicacion: j['explicacion'] as String,
    fases: (j['fases'] as List)
        .map((e) => Fase.fromJson(e as Map<String, dynamic>))
        .toList(),
    fuentes: _fuentes(j['fuentes']),
  );
}

class Partido {
  final String id;
  final String nombre;
  final String nombreLargo;
  final int escanos;
  final double voto;
  final int? escanos2023;
  final String color;
  final int? votos;
  final String? descripcion;
  final List<Fuente> fuentes;

  bool get conEscano => escanos > 0;

  /// Nombre completo con las siglas al lado, p. ej. «Partido Popular (PP)».
  /// Ayuda a quien conoce el partido solo por sus siglas o solo por su nombre.
  String get nombreCompleto =>
      nombre.isEmpty || nombreLargo.toLowerCase().contains(nombre.toLowerCase())
      ? nombreLargo
      : '$nombreLargo ($nombre)';

  Partido({
    required this.id,
    required this.nombre,
    required this.nombreLargo,
    required this.escanos,
    required this.voto,
    required this.escanos2023,
    required this.color,
    this.votos,
    this.descripcion,
    this.fuentes = const [],
  });

  factory Partido.fromJson(Map<String, dynamic> j) => Partido(
    id: j['id'] as String,
    nombre: j['nombre'] as String,
    nombreLargo: j['nombreLargo'] as String,
    escanos: j['escanos'] as int,
    voto: (j['voto'] as num).toDouble(),
    escanos2023: j['escanos2023'] as int?,
    color: j['color'] as String,
    votos: j['votos'] as int?,
    descripcion: j['descripcion'] as String?,
    fuentes: _fuentes(j['fuentes']),
  );
}

class Congreso {
  final bool provisional;
  final String nota;
  final int total;
  final int mayoria;
  final double participacion;
  final List<Partido> partidos;
  final List<Fuente> fuentes;

  Congreso({
    required this.provisional,
    required this.nota,
    required this.total,
    required this.mayoria,
    required this.participacion,
    required this.partidos,
    required this.fuentes,
  });

  Partido? partido(String id) => partidos.where((p) => p.id == id).firstOrNull;

  factory Congreso.fromJson(Map<String, dynamic> j) => Congreso(
    provisional: j['provisional'] as bool,
    nota: j['nota'] as String,
    total: j['total'] as int,
    mayoria: j['mayoria'] as int,
    participacion: (j['participacion'] as num).toDouble(),
    partidos: (j['partidos'] as List)
        .map((e) => Partido.fromJson(e as Map<String, dynamic>))
        .toList(),
    fuentes: _fuentes(j['fuentes']),
  );
}

class Hecho {
  final String id;
  final String tipo; // elecciones | gobierno | partidos | ley | boe | votacion
  final List<String> partidos;
  final String titulo;
  final String resumen;
  final String queSignifica;
  final String sello; // oficial | contrastado
  final List<Fuente> fuentes;
  final List<String> temas;
  final List<String> subtemas;
  final List<String> etiquetas;
  final List<String> territorios; // «estado», una comunidad o una provincia
  // Solo en hechos contrastados: el documento oficial que se espera y que el
  // robot busca cada mañana durante un mes («el decreto en el DOE»…).
  final String? documentoEsperado;
  // Qué dibujo le va (los de widgets/ilustracion.dart) o «ninguno». Si falta,
  // se usa el de su tema.
  final String? dibujo;
  DateTime fecha;

  Hecho({
    required this.id,
    required this.tipo,
    required this.partidos,
    required this.titulo,
    required this.resumen,
    required this.queSignifica,
    required this.sello,
    required this.fuentes,
    required this.fecha,
    this.temas = const [],
    this.subtemas = const [],
    this.etiquetas = const [],
    this.territorios = const ['estado'],
    this.documentoEsperado,
    this.dibujo,
  });

  factory Hecho.fromJson(Map<String, dynamic> j, DateTime fecha) => Hecho(
    id: j['id'] as String,
    tipo: j['tipo'] as String,
    partidos: ((j['partidos'] as List?) ?? const []).cast<String>(),
    titulo: j['titulo'] as String,
    resumen: j['resumen'] as String,
    queSignifica: j['queSignifica'] as String,
    sello: j['sello'] as String,
    fuentes: _fuentes(j['fuentes']),
    fecha: fecha,
    temas: ((j['temas'] as List?) ?? const []).cast<String>(),
    subtemas: ((j['subtemas'] as List?) ?? const []).cast<String>(),
    territorios: ((j['territorios'] as List?) ?? const ['estado'])
        .cast<String>(),
    etiquetas: ((j['etiquetas'] as List?) ?? const []).cast<String>(),
    documentoEsperado: j['documentoEsperado'] as String?,
    dibujo: j['dibujo'] as String?,
  );
}

class Entrada {
  final DateTime fecha;
  final int numero;
  final String resumen;
  final List<Hecho> hechos;

  Entrada({
    required this.fecha,
    required this.numero,
    required this.resumen,
    required this.hechos,
  });

  factory Entrada.fromJson(Map<String, dynamic> j) {
    final fecha = DateTime.parse(j['fecha'] as String);
    return Entrada(
      fecha: fecha,
      numero: j['numero'] as int,
      resumen: j['resumen'] as String,
      hechos: (j['hechos'] as List)
          .map((e) => Hecho.fromJson(e as Map<String, dynamic>, fecha))
          .toList(),
    );
  }
}

class Votacion {
  final int aFavor;
  final int enContra;
  final int abstencion;
  final Map<String, String> porPartido; // id partido -> si | no | abst

  Votacion({
    required this.aFavor,
    required this.enContra,
    required this.abstencion,
    required this.porPartido,
  });

  factory Votacion.fromJson(Map<String, dynamic> j) => Votacion(
    aFavor: j['aFavor'] as int,
    enContra: j['enContra'] as int,
    abstencion: j['abstencion'] as int,
    porPartido: (j['porPartido'] as Map).cast<String, String>(),
  );
}

class Postura {
  final String partido;
  final String voto;
  final String porQue;
  final Fuente? fuente;

  Postura({
    required this.partido,
    required this.voto,
    required this.porQue,
    this.fuente,
  });

  factory Postura.fromJson(Map<String, dynamic> j) => Postura(
    partido: j['partido'] as String,
    voto: j['voto'] as String,
    porQue: j['porQue'] as String,
    fuente: j['fuente'] == null
        ? null
        : Fuente.fromJson(j['fuente'] as Map<String, dynamic>),
  );
}

class Ley {
  final String id;
  final String titulo;
  final String estado; // tramite | aprobada | publicada
  final DateTime? fecha;
  final String enEspanolNormal;
  final String aQuienAfecta;
  final Votacion? votacion;
  final List<Postura> posturas;
  final List<Fuente> fuentes;

  Ley({
    required this.id,
    required this.titulo,
    required this.estado,
    required this.fecha,
    required this.enEspanolNormal,
    required this.aQuienAfecta,
    required this.votacion,
    required this.posturas,
    required this.fuentes,
  });

  factory Ley.fromJson(Map<String, dynamic> j) => Ley(
    id: j['id'] as String,
    titulo: j['titulo'] as String,
    estado: j['estado'] as String,
    fecha: j['fecha'] == null ? null : DateTime.parse(j['fecha'] as String),
    enEspanolNormal: j['enEspanolNormal'] as String,
    aQuienAfecta: j['aQuienAfecta'] as String,
    votacion: j['votacion'] == null
        ? null
        : Votacion.fromJson(j['votacion'] as Map<String, dynamic>),
    posturas: ((j['posturas'] as List?) ?? const [])
        .map((e) => Postura.fromJson(e as Map<String, dynamic>))
        .toList(),
    fuentes: _fuentes(j['fuentes']),
  );
}

class Leyes {
  final String vacio;
  final List<Ley> leyes;

  Leyes({required this.vacio, required this.leyes});

  factory Leyes.fromJson(Map<String, dynamic> j) => Leyes(
    vacio: j['vacio'] as String,
    leyes: ((j['leyes'] as List?) ?? const [])
        .map((e) => Ley.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class Promesa {
  final String id;
  final String titulo;
  final String textoPrograma;
  final String estado; // gris | amarillo | verde
  final String situacion;
  final String queSupone;
  final List<Fuente> fuentes;

  Promesa({
    required this.id,
    required this.titulo,
    required this.textoPrograma,
    required this.estado,
    required this.situacion,
    required this.queSupone,
    required this.fuentes,
  });

  factory Promesa.fromJson(Map<String, dynamic> j) => Promesa(
    id: j['id'] as String,
    titulo: j['titulo'] as String,
    textoPrograma: j['textoPrograma'] as String,
    estado: j['estado'] as String,
    situacion: j['situacion'] as String,
    queSupone: j['queSupone'] as String,
    fuentes: _fuentes(j['fuentes']),
  );
}

/// Lo justo del programa electoral para la lista de Rumbo. El programa
/// entero está en `data/programas/ID.json`.
class ResumenPrograma {
  final String titulo;
  final int medidas;
  final int verde;
  final int amarillo;

  ResumenPrograma({
    required this.titulo,
    required this.medidas,
    required this.verde,
    required this.amarillo,
  });

  int get gris => medidas - verde - amarillo;

  factory ResumenPrograma.fromJson(Map<String, dynamic> j) => ResumenPrograma(
    titulo: j['titulo'] as String,
    medidas: j['medidas'] as int,
    verde: (j['verde'] as int?) ?? 0,
    amarillo: (j['amarillo'] as int?) ?? 0,
  );
}

class PromesasPartido {
  final String partido;
  final List<Promesa> promesas;
  final ResumenPrograma? programa;
  final String nota;

  PromesasPartido({
    required this.partido,
    required this.promesas,
    this.programa,
    this.nota = '',
  });

  factory PromesasPartido.fromJson(Map<String, dynamic> j) => PromesasPartido(
    partido: j['id'] as String,
    promesas: ((j['promesas'] as List?) ?? const [])
        .map((e) => Promesa.fromJson(e as Map<String, dynamic>))
        .toList(),
    nota: (j['nota'] as String?) ?? '',
    programa: j['programa'] == null
        ? null
        : ResumenPrograma.fromJson(j['programa'] as Map<String, dynamic>),
  );
}

class Promesas {
  final String criterio;
  final String aviso;
  final List<PromesasPartido> partidos;

  Promesas({
    required this.criterio,
    required this.aviso,
    required this.partidos,
  });

  factory Promesas.fromJson(Map<String, dynamic> j) => Promesas(
    criterio: j['criterio'] as String,
    aviso: j['aviso'] as String,
    partidos: (j['partidos'] as List)
        .map((e) => PromesasPartido.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class Tema {
  final String id;
  final String nombre;
  final List<String> sinonimos;
  final List<Tema> subtemas;

  Tema({
    required this.id,
    required this.nombre,
    required this.sinonimos,
    this.subtemas = const [],
  });

  factory Tema.fromJson(Map<String, dynamic> j) => Tema(
    id: j['id'] as String,
    nombre: j['nombre'] as String,
    sinonimos: ((j['sinonimos'] as List?) ?? const []).cast<String>(),
    subtemas: ((j['subtemas'] as List?) ?? const [])
        .map((e) => Tema.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class Periodo {
  final String id;
  final String nombre;
  final String presidente;
  final DateTime desde;
  final DateTime? hasta;
  final List<String> alias;

  Periodo({
    required this.id,
    required this.nombre,
    required this.presidente,
    required this.desde,
    required this.hasta,
    required this.alias,
  });

  factory Periodo.fromJson(Map<String, dynamic> j) => Periodo(
    id: j['id'] as String,
    nombre: j['nombre'] as String,
    presidente: j['presidente'] as String,
    desde: DateTime.parse(j['desde'] as String),
    hasta: j['hasta'] == null ? null : DateTime.parse(j['hasta'] as String),
    alias: ((j['alias'] as List?) ?? const []).cast<String>(),
  );
}

class Temas {
  final List<Tema> temas;
  final List<Periodo> periodos;

  Temas({required this.temas, required this.periodos});

  static final vacio = Temas(temas: const [], periodos: const []);

  Tema? tema(String id) {
    for (final t in temas) {
      if (t.id == id) return t;
      for (final s in t.subtemas) {
        if (s.id == id) return s;
      }
    }
    return null;
  }

  factory Temas.fromJson(Map<String, dynamic> j) => Temas(
    temas: ((j['temas'] as List?) ?? const [])
        .map((e) => Tema.fromJson(e as Map<String, dynamic>))
        .toList(),
    periodos: ((j['periodos'] as List?) ?? const [])
        .map((e) => Periodo.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class ResultadoPartido {
  final String partido; // id de congreso.json
  final String nombre; // por si el partido no está en congreso.json
  final int votos;
  final double voto; // % sobre votos válidos
  final int escanos;

  ResultadoPartido({
    required this.partido,
    required this.nombre,
    required this.votos,
    required this.voto,
    required this.escanos,
  });

  factory ResultadoPartido.fromJson(Map<String, dynamic> j) => ResultadoPartido(
    partido: j['partido'] as String,
    nombre: (j['nombre'] as String?) ?? j['partido'] as String,
    votos: j['votos'] as int,
    voto: (j['voto'] as num).toDouble(),
    escanos: j['escanos'] as int,
  );
}

class ResultadoProvincia {
  final String id; // id de territorios.dart
  final int escanos;
  final double? escrutado;
  final double? participacion;
  final int? votosValidos;
  final List<ResultadoPartido> resultados;

  ResultadoProvincia({
    required this.id,
    required this.escanos,
    required this.escrutado,
    required this.participacion,
    required this.votosValidos,
    required this.resultados,
  });

  factory ResultadoProvincia.fromJson(Map<String, dynamic> j) =>
      ResultadoProvincia(
        id: j['id'] as String,
        escanos: j['escanos'] as int,
        escrutado: (j['escrutado'] as num?)?.toDouble(),
        participacion: (j['participacion'] as num?)?.toDouble(),
        votosValidos: j['votosValidos'] as int?,
        resultados:
            ((j['resultados'] as List?) ?? const [])
                .map(
                  (e) => ResultadoPartido.fromJson(e as Map<String, dynamic>),
                )
                .toList()
              ..sort((a, b) => b.votos.compareTo(a.votos)),
      );
}

class Eleccion {
  final String id;
  final String titulo;
  final String fecha;
  final String tipo; // generales | autonomicas
  final String estado; // provisional | definitivo
  final String nota;
  final List<ResultadoProvincia> provincias;
  final List<Fuente> fuentes;

  bool get provisional => estado != 'definitivo';
  ResultadoProvincia? provincia(String id) =>
      provincias.where((p) => p.id == id).firstOrNull;

  Eleccion({
    required this.id,
    required this.titulo,
    required this.fecha,
    required this.tipo,
    required this.estado,
    required this.nota,
    required this.provincias,
    required this.fuentes,
  });

  factory Eleccion.fromJson(Map<String, dynamic> j) => Eleccion(
    id: j['id'] as String,
    titulo: j['titulo'] as String,
    fecha: j['fecha'] as String,
    tipo: j['tipo'] as String,
    estado: j['estado'] as String,
    nota: (j['nota'] as String?) ?? '',
    provincias: ((j['provincias'] as List?) ?? const [])
        .map((e) => ResultadoProvincia.fromJson(e as Map<String, dynamic>))
        .toList(),
    fuentes: _fuentes(j['fuentes']),
  );
}

/// Lista de una candidatura al Congreso en una provincia, en su orden.
class Candidatura {
  final String nombre; // tal como sale en el BOE
  final String? partido; // id de congreso.json
  final List<String> titulares;
  final List<String> suplentes;

  Candidatura({
    required this.nombre,
    required this.partido,
    required this.titulares,
    required this.suplentes,
  });

  factory Candidatura.fromJson(Map<String, dynamic> j) => Candidatura(
    nombre: j['candidatura'] as String,
    partido: j['partido'] as String?,
    titulares: ((j['titulares'] as List?) ?? const []).cast<String>(),
    suplentes: ((j['suplentes'] as List?) ?? const []).cast<String>(),
  );
}

/// Alguien de una lista que deja su escaño (con su fuente oficial).
class Renuncia {
  final String provincia;
  final String nombre;
  final String nota;
  Renuncia({required this.provincia, required this.nombre, required this.nota});

  factory Renuncia.fromJson(Map<String, dynamic> j) => Renuncia(
    provincia: j['provincia'] as String,
    nombre: j['nombre'] as String,
    nota: (j['nota'] as String?) ?? '',
  );
}

/// Un escaño: quién lo ocupa y, si alguien renunció antes, a quién sustituye.
class Electo {
  final String nombre;
  final int puesto; // 1, 2, 3… en su lista
  final bool suplente;
  const Electo(this.nombre, this.puesto, {this.suplente = false});
}

/// Listas al Congreso publicadas en el BOE para unas elecciones.
class Candidaturas {
  final String eleccion;
  final String nota;
  final List<Fuente> fuentes;
  final Map<String, List<Candidatura>> porProvincia;
  final List<Renuncia> renuncias;

  Candidaturas({
    required this.eleccion,
    required this.nota,
    required this.fuentes,
    required this.porProvincia,
    required this.renuncias,
  });

  factory Candidaturas.fromJson(Map<String, dynamic> j) => Candidaturas(
    eleccion: j['eleccion'] as String,
    nota: (j['nota'] as String?) ?? '',
    fuentes: _fuentes(j['fuentes']),
    porProvincia: {
      for (final e in ((j['provincias'] as Map?) ?? const {}).entries)
        e.key as String: [
          for (final c in e.value as List)
            Candidatura.fromJson(c as Map<String, dynamic>),
        ],
    },
    renuncias: [
      for (final r in (j['renuncias'] as List?) ?? const [])
        Renuncia.fromJson(r as Map<String, dynamic>),
    ],
  );

  Candidatura? de(String provincia, String partido) =>
      porProvincia[provincia]?.where((c) => c.partido == partido).firstOrNull;

  List<Renuncia> renunciasDe(String provincia, Candidatura c) => [
    for (final r in renuncias)
      if (r.provincia == provincia &&
          (c.titulares.contains(r.nombre) || c.suplentes.contains(r.nombre)))
        r,
  ];

  /// Quién ocupa los [escanos] de un partido: los primeros de su lista, en
  /// orden, saltando a quien haya renunciado (y, si se acaban los titulares,
  /// los suplentes).
  List<Electo> electos(String provincia, String partido, int escanos) {
    final c = de(provincia, partido);
    if (c == null) return const [];
    final fuera = {for (final r in renunciasDe(provincia, c)) r.nombre};
    final r = <Electo>[];
    for (var i = 0; i < c.titulares.length && r.length < escanos; i++) {
      if (!fuera.contains(c.titulares[i])) r.add(Electo(c.titulares[i], i + 1));
    }
    for (var i = 0; i < c.suplentes.length && r.length < escanos; i++) {
      if (!fuera.contains(c.suplentes[i])) {
        r.add(Electo(c.suplentes[i], i + 1, suplente: true));
      }
    }
    return r;
  }
}

class Datos {
  final List<Eleccion> elecciones;
  final Candidaturas? candidaturas;
  final Temas temas;
  final Gobierno gobierno;
  final Congreso congreso;
  final List<Entrada> entradas;
  final Leyes leyes;
  final Promesas promesas;

  Datos({
    this.elecciones = const [],
    this.candidaturas,
    required this.temas,
    required this.gobierno,
    required this.congreso,
    required this.entradas,
    required this.leyes,
    required this.promesas,
  });
}
