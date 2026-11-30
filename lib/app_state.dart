import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data_repo.dart';
import 'models.dart';

/// Tipos de aviso que puede elegir la persona.
const tiposAviso = <String, String>{
  'ley': 'Leyes aprobadas',
  'votacion': 'Votaciones en el Congreso',
  'gobierno': 'Cambios en el Gobierno',
  'boe': 'Normas importantes del BOE',
  'promesa': 'Cambios en las promesas',
};

class AppState extends ChangeNotifier {
  final DataRepo repo;
  AppState(this.repo);

  late SharedPreferences _prefs;
  Datos? datos;
  bool actualizando = false;
  DateTime? ultimaActualizacion;

  bool bienvenidaVista = false;
  double escalaTexto = 1.0;
  ThemeMode modo = ThemeMode.system;
  Set<String> partidosSeguidos = {};
  Set<String> avisos = {'ley', 'gobierno'};

  Future<void> iniciar() async {
    _prefs = await SharedPreferences.getInstance();
    bienvenidaVista = _prefs.getBool('bienvenida') ?? false;
    escalaTexto = _prefs.getDouble('escala') ?? 1.0;
    modo = ThemeMode.values[_prefs.getInt('modo') ?? ThemeMode.system.index];
    partidosSeguidos = (_prefs.getStringList('partidos') ?? []).toSet();
    avisos = (_prefs.getStringList('avisos') ?? ['ley', 'gobierno']).toSet();
    datos = await repo.cargarLocal();
    notifyListeners();
    actualizar();
  }

  Future<bool> actualizar() async {
    if (actualizando) return false;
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
  }

  void alternarAviso(String id) {
    avisos.contains(id) ? avisos.remove(id) : avisos.add(id);
    _prefs.setStringList('avisos', avisos.toList());
    notifyListeners();
  }
}

/// Acceso al estado desde cualquier pantalla.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
