import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Carga los datos de Bitácora.
///
/// 1. Los JSON que van dentro de la app (carpeta data/), para que funcione sin
///    conexión desde el primer día.
/// 2. La última copia descargada, si existe.
/// 3. La versión publicada en GitHub, que se actualiza sin reinstalar la app.
class DataRepo {
  static const remoteBase =
      'https://raw.githubusercontent.com/fmateosguillen/bitacora/main/data/';
  static const archivos = [
    'gobierno',
    'congreso',
    'bitacora',
    'leyes',
    'promesas',
    'temas',
    'elecciones',
    'candidaturas',
  ];

  /// Ficheros que una versión antigua de los datos puede no tener todavía.
  static const opcionales = {'temas', 'elecciones', 'candidaturas'};

  final http.Client _client;
  DataRepo({http.Client? client}) : _client = client ?? http.Client();

  Future<Datos> cargarLocal() async {
    final mapas = <String, Map<String, dynamic>>{};
    for (final a in archivos) {
      final m = await _local(a);
      if (m != null) mapas[a] = m;
    }
    return _construir(mapas);
  }

  /// La última copia descargada o, si no hay, la que va dentro de la app.
  Future<Map<String, dynamic>?> _local(String a) async {
    final prefs = await SharedPreferences.getInstance();
    final cache = prefs.getString('cache_$a');
    if (cache != null) {
      try {
        return jsonDecode(cache) as Map<String, dynamic>;
      } catch (_) {}
    }
    try {
      return jsonDecode(await rootBundle.loadString('data/$a.json'))
          as Map<String, dynamic>;
    } catch (_) {
      if (!opcionales.contains(a)) rethrow;
      return null;
    }
  }

  /// Descarga la última versión. Devuelve null si no hay conexión o si algún
  /// fichero no es válido (en ese caso no se cambia nada).
  Future<Datos?> actualizar() async {
    final mapas = <String, Map<String, dynamic>>{};
    final textos = <String, String>{};
    try {
      for (final a in archivos) {
        final r = await _client
            .get(Uri.parse('$remoteBase$a.json'))
            .timeout(const Duration(seconds: 8));
        if (r.statusCode != 200) {
          if (!opcionales.contains(a)) return null;
          // Aún no publicado: se queda la copia que ya hay.
          final local = await _local(a);
          if (local != null) mapas[a] = local;
          continue;
        }
        final texto = utf8.decode(r.bodyBytes);
        mapas[a] = jsonDecode(texto) as Map<String, dynamic>;
        textos[a] = texto;
      }
      final datos = _construir(mapas); // valida antes de guardar
      final prefs = await SharedPreferences.getInstance();
      for (final e in textos.entries) {
        await prefs.setString('cache_${e.key}', e.value);
      }
      return datos;
    } catch (_) {
      return null;
    }
  }

  Datos _construir(Map<String, Map<String, dynamic>> m) {
    final entradas =
        (m['bitacora']!['entradas'] as List)
            .map((e) => Entrada.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.fecha.compareTo(a.fecha));
    return Datos(
      elecciones: m['elecciones'] == null
          ? const []
          : (m['elecciones']!['elecciones'] as List)
                .map((e) => Eleccion.fromJson(e as Map<String, dynamic>))
                .toList(),
      candidaturas: m['candidaturas'] == null
          ? null
          : Candidaturas.fromJson(m['candidaturas']!),
      temas: m['temas'] == null ? Temas.vacio : Temas.fromJson(m['temas']!),
      gobierno: Gobierno.fromJson(m['gobierno']!),
      congreso: Congreso.fromJson(m['congreso']!),
      entradas: entradas,
      leyes: Leyes.fromJson(m['leyes']!),
      promesas: Promesas.fromJson(m['promesas']!),
    );
  }
}
