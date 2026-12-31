import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data_repo.dart';
import 'avisos_push.dart';
import 'models.dart';
import 'territorios.dart';
import 'version_nueva.dart';

/// Tipos de aviso que puede elegir la persona.
const tiposAviso = <String, String>{
  'ley': 'Leyes aprobadas',
  'votacion': 'Votaciones en el Congreso',
  'gobierno': 'Cambios en el Gobierno',
  'boe': 'Normas importantes del BOE',
  'promesa': 'Cambios en las promesas',
};

enum ModoZona { todo, espanaYZona, soloZona }

class AppState extends ChangeNotifier {
  final DataRepo repo;
  AppState(this.repo);

  late SharedPreferences _prefs;
  Datos? datos;
  bool actualizando = false;

  /// Modo daltonismo: colores que se distinguen y separaciones en las barras.
  bool daltonismo = false;

  /// Dibujos y mapas encima de cada noticia.
  bool dibujos = true;

  /// APK más nueva en GitHub (null si no hay o si se ha descartado el aviso).
  VersionNueva? versionNueva;
  DateTime? ultimaActualizacion;

  bool bienvenidaVista = false;
  double escalaTexto = 1.0;
  ThemeMode modo = ThemeMode.system;
  Set<String> partidosSeguidos = {};

  /// Provincias o comunidades que sigue. Vacío = todo el país.
  /// Qué noticias se ven: todo, España más tus zonas, o solo tus zonas.
  ModoZona modoZona = ModoZona.todo;

  /// Provincias y comunidades elegidas (sin «todo el país»).
  Set<String> zonas = {};

  /// Lo que filtra las noticias: vacío = todo; con «todo el país» = además lo
  /// que afecta a toda España.
  Set<String> get territoriosSeguidos => switch (modoZona) {
    ModoZona.todo => const {},
    ModoZona.espanaYZona => {todoElPais, ...zonas},
    ModoZona.soloZona => zonas,
  };
  Set<String> avisos = {'ley', 'gobierno'};

  Future<void> iniciar() async {
    _prefs = await SharedPreferences.getInstance();
    bienvenidaVista = _prefs.getBool('bienvenida') ?? false;
    escalaTexto = _prefs.getDouble('escala') ?? 1.0;
    daltonismo = _prefs.getBool('daltonismo') ?? false;
    dibujos = _prefs.getBool('dibujos') ?? true;
    modo = ThemeMode.values[_prefs.getInt('modo') ?? ThemeMode.system.index];
    partidosSeguidos = (_prefs.getStringList('partidos') ?? []).toSet();
    final guardadas = (_prefs.getStringList('territorios') ?? []).toSet();
    zonas = guardadas.difference({todoElPais});
    final modoGuardado = _prefs.getString('zona_modo');
    modoZona =
        ModoZona.values.where((m) => m.name == modoGuardado).firstOrNull ??
        (guardadas.isEmpty
            ? ModoZona.todo
            : guardadas.contains(todoElPais)
            ? ModoZona.espanaYZona
            : ModoZona.soloZona);
    avisos = (_prefs.getStringList('avisos') ?? ['ley', 'gobierno']).toSet();
    datos = await repo.cargarLocal();
    notifyListeners();
    actualizar();
    _mirarVersion();
    AvisosPush.iniciar(
      alLlegar: actualizar,
      buscar: _buscarHecho,
    ).then((_) => _push());
    WidgetsBinding.instance.addObserver(_AlVolver(this));
  }

  Hecho? _buscarHecho(String id) {
    for (final e in datos?.entradas ?? const <Entrada>[]) {
      for (final h in e.hechos) {
        if (h.id == id) return h;
      }
    }
    return null;
  }

  Future<bool>? _enCurso;

  /// Descarga los datos nuevos. Si ya hay una descarga en marcha, espera a
  /// esa en vez de volver al momento: así, al abrir la app desde un aviso, la
  /// noticia nueva se busca cuando los datos ya han llegado.
  Future<bool> actualizar() => _enCurso ??= _descargar().whenComplete(() {
    _enCurso = null;
  });

  Future<bool> _descargar() async {
    actualizando = true;
    notifyListeners();
    final nuevos = await repo.actualizar();
    actualizando = false;
    if (nuevos != null) {
      datos = nuevos;
      ultimaActualizacion = DateTime.now();
    }
    notifyListeners();
    return nuevos != null;
  }

  void terminarBienvenida() {
    bienvenidaVista = true;
    _prefs.setBool('bienvenida', true);
    notifyListeners();
  }

  Future<void> _mirarVersion() async {
    final v = await buscarVersionNueva();
    if (v == null || _prefs.getInt('aviso_descartado') == v.compilacion) return;
    versionNueva = v;
    notifyListeners();
  }

  void descartarVersion() {
    if (versionNueva != null) {
      _prefs.setInt('aviso_descartado', versionNueva!.compilacion);
    }
    versionNueva = null;
    notifyListeners();
  }

  void setDaltonismo(bool v) {
    daltonismo = v;
    _prefs.setBool('daltonismo', v);
    notifyListeners();
  }

  void setDibujos(bool v) {
    dibujos = v;
    _prefs.setBool('dibujos', v);
    notifyListeners();
  }

  void setEscala(double v) {
    escalaTexto = v;
    _prefs.setDouble('escala', v);
    notifyListeners();
  }

  void setModo(ThemeMode m) {
    modo = m;
    _prefs.setInt('modo', m.index);
    notifyListeners();
  }

  void alternarPartido(String id) {
    partidosSeguidos.contains(id)
        ? partidosSeguidos.remove(id)
        : partidosSeguidos.add(id);
    _prefs.setStringList('partidos', partidosSeguidos.toList());
    notifyListeners();
    _push();
  }

  /// Marca o desmarca una provincia o una comunidad entera. Al marcar una
  /// comunidad se quitan sus provincias sueltas, porque ya van incluidas.
  void alternarTerritorio(String id) {
    if (zonas.contains(id)) {
      zonas.remove(id);
    } else {
      final c = comunidadDe(id);
      if (c != null && c.id == id) {
        zonas.removeAll(c.provincias.map((p) => p.id));
      }
      zonas.add(id);
    }
    _prefs.setStringList('territorios', zonas.toList());
    notifyListeners();
    _push();
  }

  /// «Todas las noticias», «Toda España y Sevilla», «Solo Sevilla».
  String get resumenZona {
    final z = zonas.map(nombreTerritorio).join(', ');
    return switch (modoZona) {
      ModoZona.todo => 'Todo',
      ModoZona.espanaYZona =>
        z.isEmpty ? 'Solo lo de toda España' : 'España y $z',
      ModoZona.soloZona =>
        z.isEmpty ? 'Todo (aún no has elegido zona)' : 'Solo $z',
    };
  }

  void setModoZona(ModoZona m) {
    modoZona = m;
    _prefs.setString('zona_modo', m.name);
    notifyListeners();
    _push();
  }

  /// Sigue a todos estos partidos o, si ya los sigue a todos, a ninguno.
  void alternarTodos(Iterable<String> ids) {
    if (ids.every(partidosSeguidos.contains)) {
      partidosSeguidos.removeAll(ids);
    } else {
      partidosSeguidos.addAll(ids);
    }
    _prefs.setStringList('partidos', partidosSeguidos.toList());
    notifyListeners();
    _push();
  }

  void seguirTodoElPais() => setModoZona(ModoZona.todo);

  /// Ajusta los temas de Firebase a lo elegido (avisos, zona y partidos).
  void _push() => AvisosPush.sincronizar(
    avisos: avisos,
    territorios: territoriosSeguidos,
    partidos: partidosSeguidos,
  );

  void alternarAviso(String id) {
    avisos.contains(id) ? avisos.remove(id) : avisos.add(id);
    _prefs.setStringList('avisos', avisos.toList());
    notifyListeners();
    _push();
  }
}

/// Acceso al estado desde cualquier pantalla.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

/// Al volver a la app (estaba en segundo plano) se buscan datos nuevos, como
/// mucho cada 10 minutos, para que no haga falta cerrarla del todo.
class _AlVolver with WidgetsBindingObserver {
  final AppState st;
  DateTime _ultima = DateTime.now();
  _AlVolver(this.st);

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado != AppLifecycleState.resumed) return;
    if (DateTime.now().difference(_ultima) < const Duration(minutes: 10)) {
      return;
    }
    _ultima = DateTime.now();
    st.actualizar();
  }
}
