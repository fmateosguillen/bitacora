/// Avisos al móvil con Firebase Cloud Messaging (gratis).
///
/// La app no manda nada a ningún servidor propio: solo se apunta a «temas» de
/// Firebase según lo que la persona ha elegido en Ajustes. Cuando el robot
/// publica una entrada nueva, GitHub Actions manda el aviso a la combinación
/// de temas que le toca (robot/avisar_push.py). Firebase solo se lo entrega a
/// quien está apuntado a esos temas.
///
/// Temas:
/// - `t_<tipo>`: el tipo de aviso (ley, boe, gobierno…).
/// - `z_todo` si no ha elegido zona; si no, `z_<id>` por cada provincia o
///   comunidad que le interesa (y `z_estado` si quiere lo de toda España).
/// - `p_<partido>` por cada partido que sigue (para las noticias de partidos).
///
/// Si la app se compila sin el archivo de Firebase, todo esto no hace nada.
library;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'screens/hecho_screen.dart';
import 'territorios.dart';

/// Tipo de aviso de Ajustes → tipos de entrada que lo disparan.
const _temasPorAviso = <String, List<String>>{
  'ley': ['ley'],
  'votacion': ['votacion'],
  'gobierno': ['gobierno', 'elecciones'],
  'boe': ['boe'],
  'promesa': ['promesa'],
};

/// Temas a los que tiene que estar apuntada la persona con esta elección.
Set<String> temasPara({
  required Set<String> avisos,
  required Set<String> territorios,
  required Set<String> partidos,
}) {
  final t = <String>{
    for (final a in avisos) ...?_temasPorAviso[a]?.map((x) => 't_$x'),
  };
  if (t.isEmpty) return t; // sin avisos elegidos, ningún tema
  if (partidos.isNotEmpty) t.add('t_partidos');
  if (territorios.isEmpty) {
    t.add('z_todo');
  } else {
    for (final e in territorios) {
      for (final x in alcance(e)) {
        t.add('z_$x');
      }
    }
  }
  for (final p in partidos) {
    t.add('p_${_limpio(p)}');
  }
  return t;
}

String _limpio(String s) => s.replaceAll(RegExp(r'[^a-zA-Z0-9_.~-]'), '_');

class AvisosPush {
  static bool _listo = false;
  static Future<void> Function()? _alLlegar;
  static Hecho? Function(String id)? _buscar;

  /// Para abrir la noticia al tocar el aviso (va en el MaterialApp).
  static final navegador = GlobalKey<NavigatorState>();

  /// Arranca Firebase. Si falla (app sin configurar), los avisos quedan
  /// desactivados sin molestar.
  static Future<void> iniciar({
    Future<void> Function()? alLlegar,
    Hecho? Function(String id)? buscar,
  }) async {
    _alLlegar = alLlegar;
    _buscar = buscar;
    try {
      await Firebase.initializeApp();
      _listo = true;
      // Con la app abierta Android no enseña el aviso: refrescamos los datos.
      FirebaseMessaging.onMessage.listen((_) => _alLlegar?.call());
      // Al tocar el aviso, abrimos esa noticia.
      FirebaseMessaging.onMessageOpenedApp.listen(_abrir);
      final inicial = await FirebaseMessaging.instance.getInitialMessage();
      if (inicial != null) _abrir(inicial);
    } catch (_) {
      _listo = false;
    }
  }

  static Future<void> _abrir(RemoteMessage m) async {
    final id = m.data['id'];
    if (id is! String || id.isEmpty || id == 'prueba') return;
    var h = _buscar?.call(id);
    // La noticia es nueva: bajamos los datos antes de abrirla. Si acaba de
    // publicarse, GitHub puede tardar un poco en servirla: un segundo intento.
    for (var i = 0; h == null && i < 2; i++) {
      if (i > 0) await Future<void>.delayed(const Duration(seconds: 5));
      await _alLlegar?.call();
      h = _buscar?.call(id);
    }
    if (h == null) return;
    final hecho = h;
    // Si la app se está abriendo, esperamos a que haya pantalla.
    for (var i = 0; i < 50 && navegador.currentState == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    navegador.currentState?.push(
      MaterialPageRoute(builder: (_) => HechoScreen(hecho)),
    );
  }

  static bool get disponible => _listo;

  /// Pide permiso (Android 13 o más) y ajusta los temas a la elección actual.
  static Future<void> sincronizar({
    required Set<String> avisos,
    required Set<String> territorios,
    required Set<String> partidos,
  }) async {
    if (!_listo) return;
    try {
      final fm = FirebaseMessaging.instance;
      final quiere = temasPara(
        avisos: avisos,
        territorios: territorios,
        partidos: partidos,
      );
      if (quiere.isNotEmpty) await fm.requestPermission();
      final prefs = await SharedPreferences.getInstance();
      final tenia = (prefs.getStringList('push_temas') ?? []).toSet();
      for (final x in tenia.difference(quiere)) {
        await fm.unsubscribeFromTopic(x);
      }
      for (final x in quiere.difference(tenia)) {
        await fm.subscribeToTopic(x);
      }
      await prefs.setStringList('push_temas', quiere.toList());
    } catch (_) {
      // Sin conexión: se reintenta la próxima vez que cambie algo o se abra.
    }
  }
}
