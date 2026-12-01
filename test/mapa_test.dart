import 'dart:convert';
import 'dart:io';

import 'package:bitacora/app_state.dart';
import 'package:bitacora/data_repo.dart';
import 'package:bitacora/mapa.dart';
import 'package:bitacora/models.dart';
import 'package:bitacora/screens/elecciones_screen.dart';
import 'package:bitacora/territorios.dart';
import 'package:bitacora/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show cargarDatos;

void main() {
  test(
    'Hay mapa de cada provincia y todos los municipios tienen provincia',
    () {
      final espana = jsonDecode(
        File('assets/mapa/espana.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final ids = {for (final p in espana['provincias'] as List) p['id']};
      final provincias = {
        for (final c in comunidades)
          for (final p in c.provincias) p.id,
      };
      expect(ids, provincias);
      // Ceuta y Melilla van en su recuadro, que se puede tocar.
      expect(
        {for (final r in espana['recuadros'] as List) r['id']},
        {'ceuta', 'melilla'},
      );
      expect(provinciaPorIne.values.toSet(), provincias);
      for (final id in provincias) {
        expect(
          File('assets/mapa/provincias/$id.json').existsSync(),
          isTrue,
          reason: 'falta el mapa de $id',
        );
      }
      final ms =
          (jsonDecode(File('assets/mapa/municipios.json').readAsStringSync())
                  as Map<String, dynamic>)['municipios']
              as List;
      expect(ms.length, greaterThan(8000));
      // Todo municipio con votos se puede encontrar en el buscador.
      final enIndice = {for (final m in ms) m[0]};
      for (final f in Directory('data/municipios/2026-generales').listSync()) {
        final d =
            jsonDecode(File(f.path).readAsStringSync()) as Map<String, dynamic>;
        for (final m in d['municipios'] as List) {
          expect(
            enIndice,
            contains(m['ine']),
            reason: '${m['ine']} sin nombre',
          );
        }
      }
      for (final m in ms) {
        expect(provinciaPorIne[(m[0] as String).substring(0, 2)], isNotNull);
      }
    },
  );

  test('Electos previstos: en orden y saltando a quien renuncia', () {
    final c = Candidaturas.fromJson({
      'eleccion': 'x',
      'provincias': {
        'soria': [
          {
            'candidatura': 'PARTIDO (P)',
            'partido': 'p',
            'titulares': ['Ana', 'Bea'],
            'suplentes': ['Carla'],
          },
        ],
      },
      'renuncias': [
        {'provincia': 'soria', 'nombre': 'Ana', 'nota': 'Prueba.'},
      ],
    });
    final e = c.electos('soria', 'p', 2);
    expect(e.map((x) => x.nombre), ['Bea', 'Carla']);
    expect(e.last.suplente, isTrue);
    expect(c.electos('soria', 'otro', 1), isEmpty);
  });

  testWidgets('Resultados: mapa, lista, buscador y ficha de un pueblo', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    // Pantalla muy alta, para que se construya toda la lista.
    t.view.physicalSize = const Size(420, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final st = AppState(DataRepo())..datos = cargarDatos();
    final e = st.datos!.elecciones.first;
    final tema = ThemeData(
      extensions: const [
        Tinta(
          hoja: Paleta.papelHoja,
          texto: Paleta.tinta,
          suave: Paleta.tintaSuave,
          linea: Paleta.linea,
          acento: Paleta.laton,
        ),
      ],
    );
    // Los mapas se cargan antes: leerlos dentro del reloj falso de la prueba
    // no termina nunca.
    await t.runAsync(() async {
      await Mapas.espana();
      await Mapas.municipios();
      await Mapas.provincia('sevilla');
    });
    await t.pumpWidget(
      AppScope(
        state: st,
        child: MaterialApp(theme: tema, home: ProvinciasScreen(e)),
      ),
    );
    await _esperar(t);
    expect(find.text('Partido más votado en cada provincia'), findsOneWidget);

    // Buscar un pueblo, sin tildes ni mayúsculas.
    await t.enterText(find.byType(TextField), 'dos herm');
    await _esperar(t);
    expect(find.text('Dos Hermanas'), findsOneWidget);

    // Buscar una comunidad.
    await t.enterText(find.byType(TextField), 'andalucia');
    await _esperar(t);
    expect(find.text('Andalucía'), findsOneWidget);

    // Ficha de Sevilla: diputados y pueblos.
    await t.pumpWidget(
      AppScope(
        state: st,
        child: MaterialApp(theme: tema, home: ProvinciaScreen(e, 'sevilla')),
      ),
    );
    await _esperar(t);
    expect(find.text('SUS 12 DIPUTADOS'), findsOneWidget);
    expect(find.text('Partido Popular (PP) · 4 escaños'), findsOneWidget);
    expect(find.text('1. Juan Bravo Baena'), findsOneWidget);

    // Ficha de un pueblo, aunque aún no haya votos por municipio.
    await t.pumpWidget(
      AppScope(
        state: st,
        child: MaterialApp(
          theme: tema,
          home: MunicipioScreen(
            e,
            Municipio('41038', 'Dos Hermanas', 'sevilla'),
          ),
        ),
      ),
    );
    await _esperar(t);
    expect(find.text('¿Qué diputados salen de aquí?'), findsOneWidget);
  });
}

/// Deja terminar las cargas (que leen ficheros de verdad) y repinta.
Future<void> _esperar(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump(const Duration(milliseconds: 100));
  }
}
