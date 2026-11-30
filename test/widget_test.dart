import 'dart:convert';
import 'dart:io';

import 'package:bitacora/data_repo.dart';
import 'package:bitacora/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Los JSON de data/ se leen sin errores', () {
    final m = {
      for (final a in DataRepo.archivos)
        a: jsonDecode(File('data/$a.json').readAsStringSync()) as Map<String, dynamic>,
    };
    final g = Gobierno.fromJson(m['gobierno']!);
    final c = Congreso.fromJson(m['congreso']!);
    final entradas = (m['bitacora']!['entradas'] as List)
        .map((e) => Entrada.fromJson(e as Map<String, dynamic>))
        .toList();
    Leyes.fromJson(m['leyes']!);
    Promesas.fromJson(m['promesas']!);

    expect(g.faseActual, isNotNull);
    expect(c.partidos.fold<int>(0, (s, p) => s + p.escanos), c.total);
    expect(entradas, isNotEmpty);
    for (final e in entradas) {
      for (final h in e.hechos) {
        expect(h.fuentes, isNotEmpty, reason: '${h.id} sin fuentes');
        for (final p in h.partidos) {
          expect(c.partido(p), isNotNull, reason: '${h.id}: partido $p desconocido');
        }
      }
    }
  });
}
