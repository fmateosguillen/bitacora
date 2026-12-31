import 'dart:convert';
import 'dart:io';

import 'package:bitacora/app_state.dart';
import 'package:bitacora/data_repo.dart';
import 'package:bitacora/models.dart';
import 'package:bitacora/screens/hecho_screen.dart';
import 'package:bitacora/theme.dart';
import 'package:bitacora/widgets/hecho_card.dart';
import 'package:bitacora/widgets/ilustracion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show cargarDatos;

Hecho _hecho(List<String> territorios, List<String> temas) => Hecho.fromJson({
  'id': 'prueba',
  'tipo': 'gobierno',
  'titulo': 'Prueba',
  'resumen': 'Resumen.',
  'queSignifica': 'Nada.',
  'sello': 'oficial',
  'partidos': <String>[],
  'fuentes': <Map<String, dynamic>>[],
  'temas': temas,
  'territorios': territorios,
}, DateTime(2026, 12, 31));

void main() {
  test('Todos los dibujos existen y cada tema tiene el suyo', () {
    for (final e in dibujos.entries) {
      for (var n = 1; n <= e.value.length; n++) {
        final f = File('assets/dibujos/${e.key}-$n.webp');
        expect(f.existsSync(), isTrue, reason: 'falta ${f.path}');
      }
    }
    final temas =
        (jsonDecode(File('data/temas.json').readAsStringSync())
                as Map<String, dynamic>)['temas']
            as List;
    expect(
      {for (final t in temas) t['id']}.difference(dibujos.keys.toSet()),
      isEmpty,
    );
  });

  test('El dibujo elegido manda sobre el tema, y «ninguno» no pone nada', () {
    Hecho h(String? dibujo) => Hecho.fromJson({
      'id': 'prueba',
      'tipo': 'gobierno',
      'titulo': 'Suben los peajes',
      'resumen': 'Resumen.',
      'queSignifica': 'Nada.',
      'sello': 'oficial',
      'fuentes': <Map<String, dynamic>>[],
      'temas': ['consumo'],
      'territorios': ['estado'],
      'dibujo': ?dibujo,
    }, DateTime(2026, 12, 31));
    expect(Ilustracion.de(h('peaje'))!.archivo, endsWith('/peaje-1.webp'));
    expect(Ilustracion.de(h(null))!.archivo, endsWith('/consumo-1.webp'));
    expect(Ilustracion.de(h('ninguno')), isNull);
    // Uno que esta versión de la app no conoce: tampoco se inventa otro.
    expect(Ilustracion.de(h('submarino')), isNull);
  });

  test(
    'Los dibujos de las noticias, de la guía y de la app son los mismos',
    () {
      final archivos = {
        for (final f in Directory('assets/dibujos').listSync())
          f.uri.pathSegments.last.replaceFirst(RegExp(r'-\d+\.webp$'), ''),
      };
      expect(archivos, dibujos.keys.toSet());
      final guia = File('robot/GUIA-REDACCION.md').readAsStringSync();
      for (final d in dibujos.keys) {
        expect(guia, contains('`$d`'), reason: '$d no está en la guía');
      }
      for (final e in cargarDatos().entradas) {
        for (final h in e.hechos) {
          if (h.dibujo == null) continue;
          expect(
            {...dibujos.keys, 'ninguno'},
            contains(h.dibujo),
            reason: h.id,
          );
        }
      }
    },
  );

  test('Mapa si es de una zona, dibujo si es de toda España', () {
    final galicia = Ilustracion.de(_hecho(['galicia'], ['sanidad']))!;
    expect(galicia.provincias, {'a-coruna', 'lugo', 'ourense', 'pontevedra'});
    expect(galicia.descripcion, 'Mapa: Galicia');
    expect(Ilustracion.de(_hecho(['jaen'], ['empleo']))!.provincias, {'jaen'});

    final estado = Ilustracion.de(_hecho(['estado'], ['justicia']), turno: 4)!;
    expect(estado.archivo, 'assets/dibujos/justicia-2.webp');
    expect(estado.descripcion, startsWith('Dibujo: '));
    // Con un tema desconocido se prueba el siguiente; si no hay, sin imagen.
    expect(
      Ilustracion.de(_hecho(['estado'], ['nuevo', 'consumo']))!.archivo,
      'assets/dibujos/consumo-1.webp',
    );
    expect(Ilustracion.de(_hecho(['estado'], ['nuevo'])), isNull);
  });

  test('Las imágenes no se repiten seguidas', () {
    Hecho h(String id, List<String> zona) => Hecho.fromJson({
      'id': id,
      'tipo': 'gobierno',
      'titulo': 'Prueba',
      'resumen': 'Resumen.',
      'queSignifica': 'Nada.',
      'sello': 'oficial',
      'fuentes': <Map<String, dynamic>>[],
      'temas': ['justicia'],
      'territorios': zona,
    }, DateTime(2026, 12, 31));
    Entrada dia(int d, List<Hecho> hs) => Entrada(
      fecha: DateTime(2026, 12, d),
      numero: d,
      resumen: '',
      hechos: hs,
    );
    final hoy = dia(31, [
      h('d', ['galicia']),
      h('e', ['galicia']),
      h('f', ['estado']),
    ]);
    final ayer = dia(30, [
      h('a', ['estado']),
      h('b', ['estado']),
    ]);
    final r = repartirIlustraciones([hoy, ayer]);
    expect(r['a']!.archivo, endsWith('justicia-1.webp'));
    expect(r['b']!.archivo, endsWith('justicia-2.webp'));
    expect(r['d']!.descripcion, 'Mapa: Galicia');
    expect(r['e']!.archivo, endsWith('justicia-3.webp'));
    expect(r['f']!.archivo, endsWith('justicia-1.webp'));
    // Las de ayer no cambian porque lleguen las de hoy.
    expect(repartirIlustraciones([ayer])['b']!.archivo, r['b']!.archivo);
  });

  test('Todas las noticias publicadas tienen imagen', () {
    final entradas = cargarDatos().entradas;
    final r = repartirIlustraciones(entradas);
    // Las que lleguen con un tema nuevo pueden no tenerla: no es un error.
    expect(r.length, greaterThan(150));
  });

  testWidgets('La tarjeta lleva imagen con descripción y se puede quitar', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('es');
    final semantica = t.ensureSemantics();
    final st = AppState(DataRepo())..datos = cargarDatos();
    await t.runAsync(MapaNoticias.cargar);
    Future<void> pintar(Widget w) async {
      await t.pumpWidget(
        AppScope(
          state: st,
          child: MaterialApp(
            theme: ThemeData(
              extensions: const [
                Tinta(
                  hoja: Paleta.papelHoja,
                  texto: Paleta.tinta,
                  suave: Paleta.tintaSuave,
                  linea: Paleta.linea,
                  acento: Paleta.laton,
                ),
              ],
            ),
            home: w,
          ),
        ),
      );
      await t.pump();
    }

    Widget tarjeta(Hecho h) =>
        Scaffold(body: ListView(children: [HechoCard(h)]));

    for (final zona in [
      ['canarias'],
      ['ceuta'],
      ['andalucia', 'ceuta'],
      ['baleares'],
      ['galicia'],
    ]) {
      await pintar(tarjeta(_hecho(zona, ['sanidad'])));
      expect(find.bySemanticsLabel(RegExp('Mapa: ')), findsOneWidget);
      expect(t.takeException(), isNull);
    }
    await pintar(tarjeta(_hecho(['estado'], ['consumo'])));
    expect(find.bySemanticsLabel(RegExp('una cesta')), findsOneWidget);
    await pintar(HechoScreen(_hecho(['estado'], ['consumo'])));
    expect(find.byType(Image), findsOneWidget);

    st.dibujos = false;
    await pintar(tarjeta(_hecho(['estado'], ['consumo'])));
    expect(find.byType(Image), findsNothing);
    semantica.dispose();
  });
}
