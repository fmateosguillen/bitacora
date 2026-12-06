import 'dart:convert';
import 'dart:io';

import 'package:bitacora/busqueda.dart';
import 'package:bitacora/constitucion.dart';
import 'package:bitacora/territorios.dart';
import 'package:bitacora/data_repo.dart';
import 'package:bitacora/models.dart';
import 'package:bitacora/programas.dart';
import 'package:bitacora/screens/inicio_screen.dart';
import 'package:bitacora/version_nueva.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Los JSON de data/ se leen sin errores', () {
    final m = {
      for (final a in DataRepo.archivos)
        a: jsonDecode(
          File('data/$a.json').readAsStringSync(),
        ) as Map<String, dynamic>,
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
          expect(
            c.partido(p),
            isNotNull,
            reason: '${h.id}: partido $p desconocido',
          );
        }
      }
    }
  });

  test('El buscador entiende partido, tema y época', () {
    final d = cargarDatos();
    final b = Buscador(d);
    final i = b.interpretar(
      'Qué medidas feministas implementó el PP antes de Pedro Sánchez',
    );
    expect(i.filtros.partidos, {'pp'});
    expect(i.filtros.temas, {'igualdad'});
    expect(i.filtros.hasta, DateTime(2018, 6, 1));

    final s = b.interpretar('dimisión del PSOE');
    expect(s.filtros.partidos, {'psoe'});
    // No vale exigir que sea el primero: cualquier noticia más reciente
    // sobre la dirección del PSOE (gestora, primarias…) sale antes.
    expect(
      b.buscar(s.filtros, s.palabras).map((h) => h.id),
      contains('2026-11-30-sanchez'),
    );

    final senado = b.interpretar('Senado');
    expect(
      b.buscar(senado.filtros, senado.palabras).map((h) => h.id),
      contains('2026-11-29-senado'),
    );

    // Lo que antes no encontraba (revisión del buscador, 5-dic-2026).
    final b5 = Buscador(d, hoy: DateTime(2026, 12, 5));
    List<String> ids(String q) {
      final i = b5.interpretar(q);
      return b5.buscar(i.filtros, i.palabras).map((h) => h.id).toList();
    }

    // «Rey» y «Ceuta» no se quedan fuera por cómo está etiquetado el hecho.
    expect(ids('el Rey'), contains('2026-12-03-rey-ceuta-bruselas'));
    expect(ids('Ceuta'), contains('2026-12-03-rey-ceuta-bruselas'));
    // «BOE» encuentra todo lo publicado en el BOE, no solo el tipo «boe».
    expect(ids('BOE'), contains('2026-12-05-clm-ley-vivienda-suelo'));
    // «fiscal» encuentra la Fiscalía.
    expect(ids('fiscal'), contains('2026-12-04-fiscalia-caso-leire-diez'));
    // Fechas: «29 de noviembre» no es el partido «29».
    final n29 = b5.interpretar('29 de noviembre');
    expect(n29.filtros.partidos, isEmpty);
    expect(n29.filtros.desde, DateTime(2026, 11, 29));
    expect(ids('29-N'), contains('2026-11-29-senado'));
    expect(b5.interpretar('ayer').filtros.desde, DateTime(2026, 12, 4));
    expect(b5.interpretar('noviembre').filtros.hasta, DateTime(2026, 11, 30));
    // «puede» es un verbo; el partido PUEDE solo en mayúsculas.
    expect(
      b5.interpretar('qué puede hacer el Gobierno').filtros.partidos,
      isEmpty,
    );
    // «qué pasó con Sánchez» busca a Sánchez, no toda su época.
    final conS = b5.interpretar('qué pasó con Sánchez');
    expect(conS.filtros.desde, isNull);
    expect(
      ids('qué pasó con Sánchez'),
      contains('2026-12-02-informe-uco-sanchez'),
    );
    expect(b5.interpretar('vivienda con Rajoy').filtros.periodo, 'rajoy');
    // Nombres sueltos y apodos de partidos.
    expect(
      ids('Ione Belarra').first,
      '2026-12-04-belarra-deja-direccion-podemos',
    );
    expect(b5.interpretar('socialistas').filtros.partidos, {'psoe'});
    expect(b5.interpretar('Bildu').filtros.partidos, {'bildu'});
    expect(ids('Cerdán'), contains('2026-12-04-fiscalia-caso-leire-diez'));
    // Sin acentos, con guiones o sin ellos.
    expect(b5.interpretar('castilla la mancha').filtros.territorios, {
      'castilla-la-mancha',
    });
    // Lo marcado a mano en Filtros sigue siendo estricto.
    final manual = Filtros()..temas = {'justicia'};
    expect(
      b5.buscar(manual, const []).every((h) => h.temas.contains('justicia')),
      isTrue,
    );

    // Zonas: provincia, comunidad y que no se confunda con un partido.
    final sev = b.interpretar('vivienda en Sevilla');
    expect(sev.filtros.territorios, {'sevilla'});
    expect(sev.filtros.temas, {'vivienda'});
    expect(b.interpretar('Castilla y León').filtros.territorios, {
      'castilla-y-leon',
    });
    expect(afectaEnConcreto(['andalucia'], {'sevilla'}), isTrue);
    expect(afectaEnConcreto(['cadiz'], {'andalucia'}), isTrue);
    expect(afectaEnConcreto(['cadiz'], {'sevilla'}), isFalse);
    // Si eliges solo Sevilla, ves solo Sevilla.
    expect(interesa(['estado'], {'sevilla'}), isFalse);
    expect(interesa(['estado'], {'sevilla', 'estado'}), isTrue);
    expect(interesa(['andalucia'], {'sevilla'}), isTrue);
    expect(interesa(['estado'], {}), isTrue);
    expect(interesa(['lugo'], {'sevilla'}), isFalse);
    expect(comunidades.expand((c) => c.provincias).length, 52);

    // Cada partido nombrado en un hecho lleva su etiqueta.
    for (final e in d.entradas) {
      for (final h in e.hechos) {
        final txt = '${h.titulo} ${h.resumen} ${h.queSignifica}';
        for (final p in d.congreso.partidos) {
          for (final n in {p.nombre, p.nombreLargo}) {
            if (n.length < 2) continue;
            final re = RegExp(
              '(?<![\\w-])${RegExp.escape(n)}(?![\\w-])',
              unicode: true,
            );
            if (re.hasMatch(txt)) {
              expect(
                h.partidos,
                contains(p.id),
                reason: '${h.id} nombra a ${p.nombre} sin etiquetarlo',
              );
            }
          }
        }
      }
    }

    // Todos los temas usados en los hechos existen en temas.json.
    for (final e in d.entradas) {
      for (final h in e.hechos) {
        for (final t in [...h.temas, ...h.subtemas]) {
          expect(d.temas.tema(t), isNotNull, reason: '${h.id}: tema $t');
        }
        expect(h.temas, isNotEmpty, reason: '${h.id} sin temas');
      }
    }
  });

  test('Resultados por provincia: 52 circunscripciones y 350 escaños', () {
    final d = cargarDatos();
    final e = d.elecciones.first;
    expect(e.provincias.length, 52);
    final ids = {
      for (final c in comunidades)
        for (final p in c.provincias) p.id,
    };
    var total = 0;
    final porPartido = <String, int>{};
    for (final p in e.provincias) {
      expect(ids, contains(p.id));
      total += p.escanos;
      var reparto = 0;
      for (final r in p.resultados) {
        expect(d.congreso.partido(r.partido), isNotNull, reason: r.partido);
        reparto += r.escanos;
        porPartido[r.partido] = (porPartido[r.partido] ?? 0) + r.escanos;
      }
      expect(reparto, p.escanos, reason: p.id);
    }
    expect(total, 350);
    // Coincide con el total nacional de congreso.json.
    for (final p in d.congreso.partidos) {
      expect(porPartido[p.id] ?? 0, p.escanos, reason: p.id);
    }
  });

  test('Solo fuentes españolas', () {
    final extranjero = RegExp(
      r'^https?://[^/]+\.(mx|ar|co|cl|pe|ve|uy|ec|bo|py|cr|do|gt|hn|ni|pa|sv|cu|us|uk|fr|it|de|pt|be)(/|$)',
    );
    for (final a in DataRepo.archivos) {
      final texto = File('data/$a.json').readAsStringSync();
      for (final m in RegExp(r'"url":\s*"([^"]+)"').allMatches(texto)) {
        expect(extranjero.hasMatch(m.group(1)!), isFalse, reason: m.group(1));
      }
    }
  });

  test('Programas: cada medida tiene texto y el resumen cuadra', () {
    final d = cargarDatos();
    for (final pp in d.promesas.partidos.where((x) => x.programa != null)) {
      final f = File('data/programas/${pp.partido}.json');
      expect(f.existsSync(), isTrue, reason: pp.partido);
      final j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      final medidas = j['medidas'] as List;
      expect(medidas.length, pp.programa!.medidas, reason: pp.partido);
      final ids = <String>{};
      for (final m in medidas.cast<Map<String, dynamic>>()) {
        expect((m['texto'] as String).length, greaterThan(5), reason: m['id']);
        expect(ids.add(m['id'] as String), isTrue, reason: 'id repetido');
        expect(['gris', 'amarillo', 'verde'], contains(m['estado']));
      }
    }
  });

  test('Aviso de APK nueva solo si el número es mayor', () {
    final j = {
      'tag_name': 'v0.1.0-30',
      'assets': [
        {'browser_download_url': 'https://github.com/x/Bitacora-0.1.0-30.apk'},
      ],
    };
    expect(versionDe(j, 27)?.compilacion, 30);
    expect(versionDe(j, 30), isNull);
    expect(versionDe({'tag_name': 'v0.1.0-31', 'assets': []}, 27), isNull);
  });

  test('Buscar en el programa ignora mayúsculas y tildes', () {
    final m = Medida.fromJson({
      'id': 'x',
      'texto': 'Construiremos un millón de VIVIENDAS en España',
    });
    expect(m.coincide(palabrasBusqueda('vivienda espana')), isTrue);
    expect(m.coincide(palabrasBusqueda('Millón')), isTrue);
    expect(m.coincide(palabrasBusqueda('vivienda pensiones')), isFalse);
    expect(m.coincide(palabrasBusqueda('ill')), isFalse);
  });

  test('El inicio saluda según la hora', () {
    expect(InicioScreen.saludo(DateTime(2026, 12, 1, 8)), 'Buenos días');
    expect(InicioScreen.saludo(DateTime(2026, 12, 1, 16)), 'Buenas tardes');
    expect(InicioScreen.saludo(DateTime(2026, 12, 1, 23)), 'Buenas noches');
    expect(InicioScreen.saludo(DateTime(2026, 12, 1, 3)), 'Buenas noches');
  });

  test('La Constitución se lee y el buscador la entiende', () {
    final c = Constitucion.fromJson(
      jsonDecode(File('data/constitucion.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    expect(c.articulos.where((a) => a.numero != null), hasLength(169));
    expect(c.partes.map((p) => p.id), contains('tx'));
    // Cada reforma explica qué cambió y cómo, y sus artículos lo saben.
    expect(c.reformas, isNotEmpty);
    for (final r in c.reformas) {
      expect(r.cambio, isNotEmpty, reason: r.norma);
      expect(r.como, isNotEmpty, reason: r.norma);
      for (final id in r.articulos) {
        expect(c.articulo(id)!.reformado, isTrue);
      }
    }
    expect(c.ultimaReforma(c.articulo('a49')!)!.fecha.year, 2024);
    expect(c.articulo('a1')!.reformado, isFalse);
    // Todos tienen explicación y texto oficial.
    for (final a in c.articulos) {
      expect(a.explicacion, isNotEmpty, reason: a.id);
      expect(a.texto, isNotEmpty, reason: a.id);
    }
    // Sin tildes ni mayúsculas, y por número.
    expect(c.buscar('HUELGA').map((a) => a.id), contains('a28'));
    expect(c.buscar('vivienda').first.id, 'a47');
    expect(c.buscar('mocion de censura').first.id, 'a113');
    expect(c.buscar('artículo 49').single.id, 'a49');
    expect(c.buscar('135').single.id, 'a135');
    expect(c.buscar('formentera').map((a) => a.id), contains('a69'));
    expect(c.buscar('   '), isEmpty);
  });
}

Datos cargarDatos() {
  final m = {
    for (final a in DataRepo.archivos)
      a: jsonDecode(
        File('data/$a.json').readAsStringSync(),
      ) as Map<String, dynamic>,
  };
  return Datos(
    elecciones: (m['elecciones']!['elecciones'] as List)
        .map((e) => Eleccion.fromJson(e as Map<String, dynamic>))
        .toList(),
    candidaturas: Candidaturas.fromJson(m['candidaturas']!),
    temas: Temas.fromJson(m['temas']!),
    gobierno: Gobierno.fromJson(m['gobierno']!),
    congreso: Congreso.fromJson(m['congreso']!),
    entradas: (m['bitacora']!['entradas'] as List)
        .map((e) => Entrada.fromJson(e as Map<String, dynamic>))
        .toList(),
    leyes: Leyes.fromJson(m['leyes']!),
    promesas: Promesas.fromJson(m['promesas']!),
  );
}
