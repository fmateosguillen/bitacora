import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'busqueda.dart';
import 'data_repo.dart';
import 'programas.dart' show palabrasBusqueda;

/// Una versión de un artículo: la original de 1978 o la de una reforma.
class VersionArticulo {
  final String norma;
  final DateTime fecha;
  final List<String> texto;
  const VersionArticulo(this.norma, this.fecha, this.texto);

  factory VersionArticulo.fromJson(Map<String, dynamic> j) => VersionArticulo(
    j['norma'] as String,
    DateTime.parse(j['fecha'] as String),
    (j['texto'] as List).cast<String>(),
  );
}

class Articulo {
  final String id;
  final String titulo;
  final String parte;
  final List<String> ruta;
  final String resumen;
  final String explicacion;
  final List<String> texto;
  final String nota;
  final List<VersionArticulo> versiones;
  final bool pendiente;
  final String url;
  final List<String> _palabras;
  final List<String> _palabrasTitulo;

  Articulo({
    required this.id,
    required this.titulo,
    required this.parte,
    required this.ruta,
    required this.resumen,
    required this.explicacion,
    required this.texto,
    required this.nota,
    required this.versiones,
    required this.pendiente,
    required this.url,
    required String palabras,
  }) : _palabras = palabrasBusqueda(
         '$titulo $resumen $explicacion $palabras ${texto.join(' ')}',
       ),
       _palabrasTitulo = palabrasBusqueda('$titulo $resumen $palabras');

  factory Articulo.fromJson(Map<String, dynamic> j) => Articulo(
    id: j['id'] as String,
    titulo: j['titulo'] as String,
    parte: j['parte'] as String,
    ruta: ((j['ruta'] as List?) ?? const []).cast<String>(),
    resumen: j['resumen'] as String,
    explicacion: j['explicacion'] as String,
    texto: (j['texto'] as List).cast<String>(),
    nota: (j['nota'] as String?) ?? '',
    versiones: ((j['versiones'] as List?) ?? const [])
        .map((e) => VersionArticulo.fromJson(e as Map<String, dynamic>))
        .toList(),
    pendiente: (j['pendiente'] as bool?) ?? false,
    url: (j['url'] as String?) ?? '',
    palabras: (j['palabras'] as String?) ?? '',
  );

  bool get reformado => versiones.length > 1;

  /// Número del artículo («49»), o null en preámbulo y disposiciones.
  String? get numero =>
      RegExp(r'^Artículo (\d+)$').firstMatch(titulo)?.group(1);

  /// Todas las palabras buscadas aparecen (por el principio de alguna).
  bool coincide(List<String> q) =>
      q.every((p) => _palabras.any((w) => w.startsWith(p)));

  /// Para ordenar: primero lo que coincide en el título, resumen o temas.
  int puntos(List<String> q) =>
      q.where((p) => _palabrasTitulo.any((w) => w.startsWith(p))).length;
}

class ParteConstitucion {
  final String id;
  final String nombre;
  final String oficial;
  final String resumen;
  final List<String> articulos;
  const ParteConstitucion({
    required this.id,
    required this.nombre,
    required this.oficial,
    required this.resumen,
    required this.articulos,
  });

  factory ParteConstitucion.fromJson(Map<String, dynamic> j) =>
      ParteConstitucion(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        oficial: j['oficial'] as String,
        resumen: (j['resumen'] as String?) ?? '',
        articulos: (j['articulos'] as List).cast<String>(),
      );

  /// «Artículos 10 a 55», o cuántos hay si no son artículos numerados.
  String rango(Constitucion c) {
    final nums = [for (final id in articulos) ?c.articulo(id)?.numero];
    if (nums.isEmpty) {
      return articulos.length == 1 ? '1 texto' : '${articulos.length} textos';
    }
    if (nums.length == 1) return 'Artículo ${nums.first}';
    return 'Artículos ${nums.first} a ${nums.last}';
  }
}

class Reforma {
  final String norma;
  final String nombre;
  final DateTime fecha;
  final String url;
  final List<String> articulos;
  final String cambio;
  final String como;
  final List<(String, String)> fuentes;
  const Reforma({
    required this.norma,
    required this.nombre,
    required this.fecha,
    required this.url,
    required this.articulos,
    required this.cambio,
    required this.como,
    required this.fuentes,
  });

  factory Reforma.fromJson(Map<String, dynamic> j) => Reforma(
    norma: j['norma'] as String,
    nombre: j['nombre'] as String,
    fecha: DateTime.parse(j['publicada'] as String),
    url: j['url'] as String,
    articulos: (j['articulos'] as List).cast<String>(),
    cambio: (j['cambio'] as String?) ?? '',
    como: (j['como'] as String?) ?? '',
    fuentes: [
      for (final f in (j['fuentes'] as List?) ?? const [])
        ((f as List)[0] as String, f[1] as String),
    ],
  );
}

class Constitucion {
  final String fuente;
  final String url;
  final List<ParteConstitucion> partes;
  final List<Reforma> reformas;
  final List<Articulo> articulos;
  final Map<String, Articulo> _porId;

  Constitucion({
    required this.fuente,
    required this.url,
    required this.partes,
    required this.reformas,
    required this.articulos,
  }) : _porId = {for (final a in articulos) a.id: a};

  factory Constitucion.fromJson(Map<String, dynamic> j) => Constitucion(
    fuente: (j['fuente'] as Map)['nombre'] as String,
    url: (j['fuente'] as Map)['url'] as String,
    partes: (j['partes'] as List)
        .map((e) => ParteConstitucion.fromJson(e as Map<String, dynamic>))
        .toList(),
    reformas: (j['reformas'] as List)
        .map((e) => Reforma.fromJson(e as Map<String, dynamic>))
        .toList(),
    articulos: (j['articulos'] as List)
        .map((e) => Articulo.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  Articulo? articulo(String id) => _porId[id];

  ParteConstitucion? parte(String id) =>
      partes.where((p) => p.id == id).firstOrNull;

  /// La reforma que dejó el artículo como está ahora (la última).
  Reforma? ultimaReforma(Articulo a) {
    if (!a.reformado) return null;
    final norma = a.versiones.last.norma;
    return reformas.where((r) => r.norma == norma).firstOrNull;
  }

  int reformadosEn(ParteConstitucion p) =>
      p.articulos.where((id) => articulo(id)?.reformado ?? false).length;

  /// Busca sin importar mayúsculas ni tildes. «49», «art 49» o «artículo 49»
  /// llevan directo a ese artículo.
  List<Articulo> buscar(String frase) {
    final q = palabrasBusqueda(frase);
    if (q.isEmpty) return const [];
    final nums = q.where((w) => RegExp(r'^\d+$').hasMatch(w)).toList();
    final resto = q
        .where(
          (w) =>
              !RegExp(r'^\d+$').hasMatch(w) &&
              !{'art', 'articulo', 'articulos'}.contains(w),
        )
        .toList();
    if (nums.length == 1 && resto.isEmpty) {
      final a = articulo('a${nums.first}');
      if (a != null) return [a];
    }
    final palabras = resto.where((w) => !esVacia(w)).toList();
    if (palabras.isEmpty) return const [];
    final r = articulos.where((a) => a.coincide(palabras)).toList();
    r.sort((a, b) => b.puntos(palabras).compareTo(a.puntos(palabras)));
    return r;
  }
}

/// Se carga solo al abrir la sección: primero la copia guardada o la que va
/// dentro de la app, y luego la de GitHub, que se actualiza sola.
class ConstitucionRepo {
  static Constitucion? _memoria;
  static const _clave = 'cache_constitucion';

  static Future<Constitucion?> local() async {
    if (_memoria != null) return _memoria;
    final prefs = await SharedPreferences.getInstance();
    for (final fuente in [
      () async => prefs.getString(_clave),
      () => rootBundle.loadString('data/constitucion.json'),
    ]) {
      try {
        final texto = await fuente();
        if (texto == null) continue;
        return _memoria = Constitucion.fromJson(
          jsonDecode(texto) as Map<String, dynamic>,
        );
      } catch (_) {}
    }
    return null;
  }

  static Future<Constitucion?> remoto() async {
    try {
      final r = await http
          .get(Uri.parse('${DataRepo.remoteBase}constitucion.json'))
          .timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      final texto = utf8.decode(r.bodyBytes);
      final c = Constitucion.fromJson(
        jsonDecode(texto) as Map<String, dynamic>,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_clave, texto);
      return _memoria = c;
    } catch (_) {
      return null;
    }
  }
}
