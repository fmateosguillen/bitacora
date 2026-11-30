/// Comunidades autónomas, ciudades autónomas y provincias de España.
///
/// Cada hecho lleva en `territorios` a quién afecta: `estado` (todo el país),
/// el id de una comunidad o el de una provincia. En las comunidades de una
/// sola provincia (Madrid, Asturias…) la provincia y la comunidad comparten id.
library;

import 'busqueda.dart';

const todoElPais = 'estado';

class Territorio {
  final String id;
  final String nombre;
  final List<String> alias; // otras formas de escribirlo, para el buscador
  const Territorio(this.id, this.nombre, [this.alias = const []]);
}

class Comunidad extends Territorio {
  final List<Territorio> provincias;
  const Comunidad(
    super.id,
    super.nombre,
    this.provincias, [
    super.alias = const [],
  ]);

  bool get uniprovincial => provincias.length == 1;
}

const comunidades = <Comunidad>[
  Comunidad('andalucia', 'Andalucía', [
    Territorio('almeria', 'Almería'),
    Territorio('cadiz', 'Cádiz'),
    Territorio('cordoba', 'Córdoba'),
    Territorio('granada', 'Granada'),
    Territorio('huelva', 'Huelva'),
    Territorio('jaen', 'Jaén'),
    Territorio('malaga', 'Málaga'),
    Territorio('sevilla', 'Sevilla'),
  ]),
  Comunidad('aragon', 'Aragón', [
    Territorio('huesca', 'Huesca'),
    Territorio('teruel', 'Teruel'),
    Territorio('zaragoza', 'Zaragoza'),
  ]),
  Comunidad('asturias', 'Asturias', [
    Territorio('asturias', 'Asturias', ['Principado de Asturias']),
  ]),
  Comunidad('baleares', 'Islas Baleares', [
    Territorio('baleares', 'Islas Baleares', [
      'Illes Balears',
      'Baleares',
      'Mallorca',
      'Menorca',
      'Ibiza',
      'Formentera',
    ]),
  ]),
  Comunidad(
    'canarias',
    'Canarias',
    [
      Territorio('las-palmas', 'Las Palmas', [
        'Gran Canaria',
        'Lanzarote',
        'Fuerteventura',
      ]),
      Territorio('santa-cruz-de-tenerife', 'Santa Cruz de Tenerife', [
        'Tenerife',
        'La Palma',
        'La Gomera',
        'El Hierro',
      ]),
    ],
    ['Islas Canarias'],
  ),
  Comunidad('cantabria', 'Cantabria', [Territorio('cantabria', 'Cantabria')]),
  Comunidad(
    'castilla-la-mancha',
    'Castilla-La Mancha',
    [
      Territorio('albacete', 'Albacete'),
      Territorio('ciudad-real', 'Ciudad Real'),
      Territorio('cuenca', 'Cuenca'),
      Territorio('guadalajara', 'Guadalajara'),
      Territorio('toledo', 'Toledo'),
    ],
    ['Castilla La Mancha'],
  ),
  Comunidad('castilla-y-leon', 'Castilla y León', [
    Territorio('avila', 'Ávila'),
    Territorio('burgos', 'Burgos'),
    Territorio('leon', 'León'),
    Territorio('palencia', 'Palencia'),
    Territorio('salamanca', 'Salamanca'),
    Territorio('segovia', 'Segovia'),
    Territorio('soria', 'Soria'),
    Territorio('valladolid', 'Valladolid'),
    Territorio('zamora', 'Zamora'),
  ]),
  Comunidad(
    'cataluna',
    'Cataluña',
    [
      Territorio('barcelona', 'Barcelona'),
      Territorio('girona', 'Girona', ['Gerona']),
      Territorio('lleida', 'Lleida', ['Lérida']),
      Territorio('tarragona', 'Tarragona'),
    ],
    ['Catalunya'],
  ),
  Comunidad(
    'comunidad-valenciana',
    'Comunidad Valenciana',
    [
      Territorio('alicante', 'Alicante', ['Alacant']),
      Territorio('castellon', 'Castellón', ['Castelló']),
      Territorio('valencia', 'Valencia', ['València']),
    ],
    ['Comunitat Valenciana'],
  ),
  Comunidad('extremadura', 'Extremadura', [
    Territorio('badajoz', 'Badajoz'),
    Territorio('caceres', 'Cáceres'),
  ]),
  Comunidad('galicia', 'Galicia', [
    Territorio('a-coruna', 'A Coruña', ['La Coruña', 'Coruña']),
    Territorio('lugo', 'Lugo'),
    Territorio('ourense', 'Ourense', ['Orense']),
    Territorio('pontevedra', 'Pontevedra', ['Vigo']),
  ]),
  Comunidad('madrid', 'Comunidad de Madrid', [Territorio('madrid', 'Madrid')]),
  Comunidad('murcia', 'Región de Murcia', [Territorio('murcia', 'Murcia')]),
  Comunidad('navarra', 'Navarra', [
    Territorio('navarra', 'Navarra', ['Nafarroa']),
  ]),
  Comunidad(
    'pais-vasco',
    'País Vasco',
    [
      Territorio('alava', 'Álava', ['Araba']),
      Territorio('bizkaia', 'Bizkaia', ['Vizcaya', 'Bilbao']),
      Territorio('gipuzkoa', 'Gipuzkoa', ['Guipúzcoa', 'San Sebastián']),
    ],
    ['Euskadi'],
  ),
  Comunidad('la-rioja', 'La Rioja', [Territorio('la-rioja', 'La Rioja')]),
  Comunidad('ceuta', 'Ceuta', [Territorio('ceuta', 'Ceuta')]),
  Comunidad('melilla', 'Melilla', [Territorio('melilla', 'Melilla')]),
];

/// Comunidad a la que pertenece una provincia (o la propia comunidad).
Comunidad? comunidadDe(String id) {
  for (final c in comunidades) {
    if (c.id == id || c.provincias.any((p) => p.id == id)) return c;
  }
  return null;
}

String nombreTerritorio(String id) {
  if (id == todoElPais) return 'Noticias de todo el país';
  for (final c in comunidades) {
    if (c.id == id) return c.nombre;
    for (final p in c.provincias) {
      if (p.id == id) return p.nombre;
    }
  }
  return id;
}

/// Todos los ids que «tocan» un territorio: él mismo, su comunidad y,
/// si es una comunidad, todas sus provincias.
Set<String> _alcance(String id) {
  final c = comunidadDe(id);
  if (c == null) return {id};
  if (c.id == id) return {id, for (final p in c.provincias) p.id};
  return {id, c.id};
}

/// ¿Un hecho con estos territorios afecta en concreto a alguno de los
/// elegidos? (Lo que afecta a todo el país no cuenta aquí.)
bool afectaEnConcreto(List<String> delHecho, Set<String> elegidos) {
  if (elegidos.isEmpty) return true;
  final zona = {for (final e in elegidos) ..._alcance(e)};
  return delHecho.any(zona.contains);
}

/// ¿Hay que mostrar el hecho a quien sigue estos territorios? Sin elegir
/// nada se ve todo. Si se elige, solo se ve lo de esas zonas; lo que afecta
/// a todo el país sale solo si se marca «Noticias de todo el país».
bool interesa(List<String> delHecho, Set<String> elegidos) =>
    elegidos.isEmpty ||
    afectaEnConcreto(
      delHecho.isEmpty ? const [todoElPais] : delHecho,
      elegidos,
    );

/// Nombres y alias normalizados, del más largo al más corto, para el buscador.
List<(String, String)> candidatosTerritorio() {
  final r = <(String, String)>[];
  for (final c in comunidades) {
    for (final n in [c.nombre, ...c.alias]) {
      r.add((normalizar(n), c.id));
    }
    for (final p in c.provincias) {
      for (final n in [p.nombre, ...p.alias]) {
        r.add((normalizar(n), p.id));
      }
    }
  }
  r.sort((a, b) => b.$1.length.compareTo(a.$1.length));
  return r;
}
