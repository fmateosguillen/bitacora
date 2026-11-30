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
  ];

  final http.Client _client;
  DataRepo({http.Client? client}) : _client = client ?? http.Client();

  Future<Datos> cargarLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final mapas = <String, Map<String, dynamic>>{};
    for (final a in archivos) {
      final cache = prefs.getString('cache_$a');
      Map<String, dynamic>? m;
      if (cache != null) {
        try {
          m = jsonDecode(cache) as Map<String, dynamic>;
        } catch (_) {}
      }
      m ??= jsonDecode(
        await rootBundle.loadString('data/$a.json'),
      ) as Map<String, dynamic>;
      mapas[a] = m;
    }
    return _construir(mapas);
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
        if (r.statusCode != 200) return null;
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
      temas: m['temas'] == null ? Temas.vacio : Temas.fromJson(m['temas']!),
      gobierno: Gobierno.fromJson(m['gobierno']!),
      congreso: Congreso.fromJson(m['congreso']!),
      entradas: entradas,
      leyes: Leyes.fromJson(m['leyes']!),
      promesas: Promesas.fromJson(m['promesas']!),
    );
  }
}
