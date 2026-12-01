// Comprobaciones de calidad de las entradas de la Bitácora.
//
// Las propuestas del robot se fusionan solas si pasan estas pruebas, así que
// aquí vive la regla de oro de robot/GUIA-REDACCION.md en forma de test.
// Las reglas nuevas se aplican desde [desde]: las entradas anteriores se
// escribieron con la guía antigua y no se tocan.

import 'dart:convert';
import 'dart:io';

import 'package:bitacora/territorios.dart';
import 'package:flutter_test/flutter_test.dart';

final desde = DateTime(2026, 12, 2);

const sellos = {'oficial', 'contrastado'};
const tiposFuente = {'oficial', 'protagonista', 'prensa'};

// Agencias: varios periódicos con la misma nota cuentan como un solo medio.
const agencias = ['efe', 'europa press', 'europapress', 'servimedia'];

// Medios de fuera de España con dominio .com o .es que el test de
// dominios por país no pilla.
const extranjeros = [
  'infobae.com',
  'cnnespanol.cnn.com',
  'cnn.com',
  'bbc.com',
  'bbc.co.uk',
  'rt.com',
  'actualidad.rt.com',
  'dw.com',
  'france24.com',
  'euronews.com',
  'nytimes.com',
  'eltiempo.com',
  'clarin.com',
  'lanacion.com.ar',
  'eluniversal.com.mx',
  'milenio.com',
  'excelsior.com.mx',
  'telesurtv.net',
  'univision.com',
  'telemundo.com',
  'reuters.com',
  'apnews.com',
  'afp.com',
];

// Palabras que la guía prohíbe (sección 3). Se buscan como palabra entera.
const prohibidas = [
  'polémico',
  'polémica',
  'polémicos',
  'polémicas',
  'acuerdo histórico',
  'día histórico',
  'momento histórico',
  'hito histórico',
  'resultado histórico',
  'duro golpe',
  'escándalo',
  'por fin',
  'sorprendente',
  'brutal',
  'decretazo',
  'ultraderecha',
  'extrema derecha',
  'extrema izquierda',
  'sanchismo',
  'según ha podido saber',
  'fuentes cercanas',
  'fuentes consultadas',
];

List<Map<String, dynamic>> hechosNuevos() {
  final d =
      jsonDecode(File('data/bitacora.json').readAsStringSync())
          as Map<String, dynamic>;
  final r = <Map<String, dynamic>>[];
  for (final e in (d['entradas'] as List).cast<Map<String, dynamic>>()) {
    final fecha = DateTime.parse(e['fecha'] as String);
    if (fecha.isBefore(desde)) continue;
    r.addAll((e['hechos'] as List).cast<Map<String, dynamic>>());
  }
  return r;
}

List<Map<String, dynamic>> todosLosHechos() {
  final d =
      jsonDecode(File('data/bitacora.json').readAsStringSync())
          as Map<String, dynamic>;
  return [
    for (final e in (d['entradas'] as List).cast<Map<String, dynamic>>())
      ...(e['hechos'] as List).cast<Map<String, dynamic>>(),
  ];
}

String dominio(String url) =>
    Uri.parse(url).host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');

/// Quién está detrás de una fuente de prensa: la agencia si es una nota de
/// agencia, o el dominio del medio.
String medio(Map<String, dynamic> f) {
  final nombre = (f['nombre'] as String).toLowerCase();
  for (final a in agencias) {
    if (RegExp('\\b${RegExp.escape(a)}\\b').hasMatch(nombre)) {
      return a == 'europapress' ? 'europa press' : a;
    }
  }
  final d = dominio(f['url'] as String);
  if (d.endsWith('efe.com')) return 'efe';
  if (d.endsWith('europapress.es')) return 'europa press';
  return d;
}

void main() {
  final ids = {
    todoElPais,
    for (final c in comunidades) ...[c.id, for (final p in c.provincias) p.id],
  };

  test('Cada hecho tiene sello, tipos de fuente y territorios válidos', () {
    for (final h in todosLosHechos()) {
      final id = h['id'];
      expect(sellos, contains(h['sello']), reason: '$id: sello raro');
      for (final f in (h['fuentes'] as List).cast<Map<String, dynamic>>()) {
        expect(
          tiposFuente,
          contains(f['tipo'] ?? 'prensa'),
          reason: '$id: tipo de fuente ${f['tipo']}',
        );
        expect(
          (f['url'] as String).startsWith('https://') ||
              (f['url'] as String).startsWith('http://'),
          isTrue,
          reason: '$id: enlace ${f['url']}',
        );
      }
      final t = ((h['territorios'] as List?) ?? const ['estado'])
          .cast<String>();
      expect(t, isNotEmpty, reason: '$id: sin territorios');
      for (final x in t) {
        expect(ids, contains(x), reason: '$id: territorio «$x» desconocido');
      }
      if (t.contains(todoElPais)) {
        expect(t, hasLength(1), reason: '$id: «estado» va solo');
      }
    }
  });

  test('Regla de oro: cada hecho nuevo cumple el camino A, B o C', () {
    for (final h in hechosNuevos()) {
      final id = h['id'];
      final fuentes = (h['fuentes'] as List).cast<Map<String, dynamic>>();
      String tipo(Map<String, dynamic> f) => (f['tipo'] ?? 'prensa') as String;
      final oficiales = fuentes.where((f) => tipo(f) == 'oficial').toList();
      final protagonista = fuentes.where((f) => tipo(f) == 'protagonista');
      final prensa = {
        for (final f in fuentes.where((f) => tipo(f) == 'prensa')) medio(f),
      };
      if (h['sello'] == 'oficial') {
        expect(oficiales, isNotEmpty, reason: '$id: sello oficial sin fuente oficial');
        expect(
          tipo(fuentes.first),
          'oficial',
          reason: '$id: la fuente oficial va la primera',
        );
      } else {
        final caminoB = protagonista.isNotEmpty && prensa.isNotEmpty;
        final caminoC = prensa.length >= 3;
        expect(
          caminoB || caminoC || oficiales.isNotEmpty,
          isTrue,
          reason:
              '$id: no cumple la regla de oro (medios distintos: '
              '${prensa.join(', ')})',
        );
      }
    }
  });

  test('Ninguna fuente de medios extranjeros', () {
    for (final h in todosLosHechos()) {
      for (final f in (h['fuentes'] as List).cast<Map<String, dynamic>>()) {
        final d = dominio(f['url'] as String);
        for (final x in extranjeros) {
          expect(
            d == x || d.endsWith('.$x'),
            isFalse,
            reason: '${h['id']}: $d es un medio de fuera de España',
          );
        }
      }
    }
  });

  test('Sin palabras sensacionalistas en los hechos nuevos', () {
    for (final h in hechosNuevos()) {
      final texto = [
        h['titulo'],
        h['resumen'],
        h['queSignifica'],
      ].join(' ').toLowerCase();
      for (final p in prohibidas) {
        expect(
          RegExp('(^|[^a-záéíóúüñ])${RegExp.escape(p)}(\$|[^a-záéíóúüñ])')
              .hasMatch(texto),
          isFalse,
          reason: '${h['id']}: usa «$p»',
        );
      }
    }
  });

  test('Ids de hecho únicos y con la fecha delante', () {
    final d =
        jsonDecode(File('data/bitacora.json').readAsStringSync())
            as Map<String, dynamic>;
    final vistos = <String>{};
    for (final e in (d['entradas'] as List).cast<Map<String, dynamic>>()) {
      for (final h in (e['hechos'] as List).cast<Map<String, dynamic>>()) {
        final id = h['id'] as String;
        expect(vistos.add(id), isTrue, reason: 'id repetido: $id');
        expect(id.startsWith(e['fecha'] as String), isTrue, reason: id);
      }
    }
  });
}
