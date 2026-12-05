import 'package:bitacora/models.dart';
import 'package:bitacora/screens/hecho_screen.dart';
import 'package:flutter_test/flutter_test.dart';

Hecho _hecho(String sello, List<String> tipos, {String? doc}) => Hecho(
  id: 'x',
  tipo: 'gobierno',
  partidos: const [],
  titulo: 't',
  resumen: 'r',
  queSignifica: 'q',
  sello: sello,
  fuentes: [
    for (final t in tipos) Fuente(nombre: 'n', url: 'https://a.es', tipo: t),
  ],
  fecha: DateTime(2026, 12, 5),
  documentoEsperado: doc,
);

void main() {
  test('Oficial: dice que el primer enlace es el documento', () {
    expect(
      notaFuentes(_hecho('oficial', ['oficial'])),
      contains('documento oficial'),
    );
  });

  test('Contrastado sin documento esperado: no promete enlazar nada', () {
    final n = notaFuentes(_hecho('contrastado', ['prensa', 'prensa', 'prensa']));
    expect(n, contains('varios medios'));
    expect(n, isNot(contains('enlazaremos')));
  });

  test('Contrastado con protagonista: lo dice', () {
    expect(
      notaFuentes(_hecho('contrastado', ['protagonista', 'prensa'])),
      contains('propio protagonista'),
    );
  });

  test('Contrastado con documento esperado: dice cuál y que se busca', () {
    final n = notaFuentes(
      _hecho('contrastado', ['prensa'], doc: 'el decreto en el DOE'),
    );
    expect(n, contains('Falta que se publique el decreto en el DOE.'));
    expect(n, contains('enlazaremos'));
  });

  test('documentoEsperado se lee del JSON', () {
    final h = Hecho.fromJson({
      'id': 'x',
      'tipo': 'gobierno',
      'titulo': 't',
      'resumen': 'r',
      'queSignifica': 'q',
      'sello': 'contrastado',
      'fuentes': const [],
      'documentoEsperado': 'la ley en el BOE',
    }, DateTime(2026, 12, 5));
    expect(h.documentoEsperado, 'la ley en el BOE');
  });
}
