import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'busqueda.dart';
import 'data_repo.dart';
import 'models.dart';

/// Una medida del programa electoral, copiada tal cual del documento.
class Medida {
  final String id;
  final String apartado;
  final String titulo;
  final String texto;

  /// Lo mismo en palabras sencillas, sin añadir ni quitar nada.
  final String resumen;

  /// Palabras difíciles del texto con su explicación: [palabra, explicación].
  final List<(String, String)> claves;
  final int? pagina;
  final String estado; // gris | amarillo | verde
  final String situacion;
  final List<Fuente> fuentes;
  final List<String> _palabras;

  Medida({
    required this.id,
    required this.apartado,
    required this.titulo,
    required this.texto,
    this.resumen = '',
    this.claves = const [],
    required this.pagina,
    required this.estado,
    required this.situacion,
    required this.fuentes,
  }) : _palabras = palabrasBusqueda('$apartado $titulo $texto');

  factory Medida.fromJson(Map<String, dynamic> j) => Medida(
    id: j['id'] as String,
    apartado: (j['apartado'] as String?) ?? '',
    titulo: (j['titulo'] as String?) ?? '',
    texto: j['texto'] as String,
    resumen: (j['resumen'] as String?) ?? '',
    claves: ((j['claves'] as List?) ?? const [])
        .map((e) => ((e as List)[0] as String, e[1] as String))
        .toList(),
    pagina: j['pagina'] as int?,
    estado: (j['estado'] as String?) ?? 'gris',
    situacion: (j['situacion'] as String?) ?? '',
    fuentes: ((j['fuentes'] as List?) ?? const [])
        .map((e) => Fuente.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  /// Busca palabra a palabra, sin mayúsculas ni tildes: tienen que
  /// aparecer todas las palabras escritas, al principio de una palabra
  /// del texto («vivienda» encuentra «viviendas»; «ibi» no encuentra
  /// «recibir»).
  bool coincide(List<String> palabras) =>
      palabras.every((q) => _palabras.any((w) => w.startsWith(q)));
}

class Programa {
  final String partido;
  final String titulo;
  final String url;
  final String fuente;
  final List<Medida> medidas;

  Programa({
    required this.partido,
    required this.titulo,
    required this.url,
    required this.fuente,
    required this.medidas,
  });

  factory Programa.fromJson(Map<String, dynamic> j) => Programa(
    partido: j['partido'] as String,
    titulo: j['titulo'] as String,
    url: j['url'] as String,
    fuente: j['fuente'] as String,
    medidas: (j['medidas'] as List)
        .map((e) => Medida.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

List<String> palabrasBusqueda(String q) =>
    normalizar(q)
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.isNotEmpty)
        .toList();

/// Los programas pesan mucho, así que se cargan uno a uno al abrirlos:
/// primero la copia guardada o la que va en la app, y luego la de GitHub.
class ProgramasRepo {
  static final _memoria = <String, Programa>{};

  static Future<Programa?> local(String id) async {
    if (_memoria[id] != null) return _memoria[id];
    final prefs = await SharedPreferences.getInstance();
    String? texto = prefs.getString('programa_$id');
    if (texto == null) {
      try {
        texto = await rootBundle.loadString('data/programas/$id.json');
      } catch (_) {
        return null;
      }
    }
    try {
      return _memoria[id] = Programa.fromJson(
        jsonDecode(texto) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<Programa?> remoto(String id) async {
    try {
      final r = await http
          .get(Uri.parse('${DataRepo.remoteBase}programas/$id.json'))
          .timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) return null;
      final texto = utf8.decode(r.bodyBytes);
      final p = Programa.fromJson(jsonDecode(texto) as Map<String, dynamic>);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('programa_$id', texto);
      return _memoria[id] = p;
    } catch (_) {
      return null;
    }
  }
}
