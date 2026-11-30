import 'dart:convert';

import 'package:http/http.dart' as http;

import 'widgets/comunes.dart' show numeroCompilacion;

/// La app instalada desde Google Play se actualiza sola: allí no se avisa.
const deGooglePlay = bool.fromEnvironment('PLAY');

/// Una APK más nueva publicada en GitHub Releases.
class VersionNueva {
  final int compilacion;
  final String url;
  const VersionNueva(this.compilacion, this.url);
}

/// Mira en GitHub si hay una APK con número de compilación mayor que el de
/// esta. Devuelve null si no la hay, si no hay conexión o en Google Play.
Future<VersionNueva?> buscarVersionNueva({http.Client? client}) async {
  final actual = int.tryParse(numeroCompilacion);
  if (deGooglePlay || actual == null) return null;
  try {
    final r = await (client ?? http.Client())
        .get(
          Uri.parse(
            'https://api.github.com/repos/fmateosguillen/bitacora/releases/latest',
          ),
          headers: {'Accept': 'application/vnd.github+json'},
        )
        .timeout(const Duration(seconds: 8));
    if (r.statusCode != 200) return null;
    return versionDe(jsonDecode(utf8.decode(r.bodyBytes)), actual);
  } catch (_) {
    return null;
  }
}

/// Lee la respuesta de GitHub («v0.1.0-27» y su .apk).
VersionNueva? versionDe(dynamic j, int actual) {
  final tag = (j['tag_name'] as String?) ?? '';
  final n = int.tryParse(tag.split('-').last);
  final apk = ((j['assets'] as List?) ?? const [])
      .map((a) => a['browser_download_url'] as String?)
      .firstWhere((u) => u != null && u.endsWith('.apk'), orElse: () => null);
  if (n == null || n <= actual || apk == null) return null;
  return VersionNueva(n, apk);
}
