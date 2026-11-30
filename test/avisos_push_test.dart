import 'package:bitacora/avisos_push.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sin zona: tema de todo el país', () {
    expect(temasPara(avisos: {'ley'}, territorios: {}, partidos: {}), {
      't_ley',
      'z_todo',
    });
  });

  test('sin avisos elegidos no se apunta a nada', () {
    expect(
      temasPara(avisos: {}, territorios: {'sevilla'}, partidos: {'pp'}),
      isEmpty,
    );
  });

  test('provincia: ella y su comunidad; partidos seguidos', () {
    final t = temasPara(
      avisos: {'gobierno'},
      territorios: {'estado', 'sevilla'},
      partidos: {'psoe'},
    );
    expect(
      t,
      containsAll([
        't_gobierno',
        't_elecciones',
        't_partidos',
        'z_estado',
        'z_sevilla',
        'z_andalucia',
        'p_psoe',
      ]),
    );
    expect(t, isNot(contains('z_todo')));
  });
}
