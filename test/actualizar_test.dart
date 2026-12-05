import 'dart:async';

import 'package:bitacora/app_state.dart';
import 'package:bitacora/data_repo.dart';
import 'package:bitacora/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repo que no baja nada hasta que el test lo suelta.
class _RepoLento extends DataRepo {
  final soltar = Completer<Datos?>();
  int llamadas = 0;

  @override
  Future<Datos?> actualizar() {
    llamadas++;
    return soltar.future;
  }
}

void main() {
  test('una segunda descarga espera a la que ya está en marcha', () async {
    // Al abrir la app desde un aviso, el arranque ya está descargando y el
    // aviso pide otra descarga para encontrar la noticia nueva: tiene que
    // esperar a esa, no volver al momento sin datos.
    final repo = _RepoLento();
    final st = AppState(repo);
    final primera = st.actualizar();
    var segundaTermino = false;
    final segunda = st.actualizar().then((r) {
      segundaTermino = true;
      return r;
    });
    await Future<void>.delayed(Duration.zero);
    expect(repo.llamadas, 1);
    expect(st.actualizando, isTrue);
    expect(segundaTermino, isFalse);

    repo.soltar.complete(null);
    expect(await primera, isFalse);
    expect(await segunda, isFalse);
    expect(st.actualizando, isFalse);

    // Terminada, la siguiente vuelve a descargar.
    st.actualizar();
    expect(repo.llamadas, 2);
  });
}
