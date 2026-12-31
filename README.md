# Bitácora

**El diario de a bordo de la política española.**

Es una app gratuita que explica cada día, en español normal, lo que pasa en la política de España desde las elecciones del 29 de noviembre de 2026. Recoge qué se vota y qué se aprueba, quién votó qué y por qué, lo que publica el BOE y qué promesas de campaña se cumplen.

## Principios

- **Solo hechos verificados.** Un hecho entra si lo respalda un documento oficial (BOE, Congreso, Senado, Moncloa, Interior, Casa Real), o si lo confirman al menos tres medios de líneas editoriales distintas y el propio protagonista. Nada de rumores, fuentes anónimas ni encuestas.
- **Neutralidad.** Todos los partidos tienen el mismo espacio y la misma plantilla. La app no da opinión propia.
- **Fuentes siempre visibles**, con enlace.
- **Accesible** para cualquier edad: letra grande, lenguaje llano y contraste alto.

## Instalar en Android

1. Desde el móvil, abre la página de [Releases](https://github.com/fmateosguillen/bitacora/releases/latest).
2. Descarga el archivo `Bitacora-….apk`.
3. Ábrelo y, si Android lo pide, permite instalar apps de esa fuente.

El contenido se actualiza solo: la app descarga los datos de la carpeta `data/` de este repositorio. Solo hace falta instalar un APK nuevo cuando cambia la propia app.

## Estructura

| Carpeta | Contenido |
| --- | --- |
| `lib/` | La app (Flutter) |
| `assets/` | Los mapas y los dibujos a tinta de las noticias (se generan con `robot/generar_mapa.py` y `robot/dibujos/`) |
| `data/` | Los datos: `gobierno.json`, `congreso.json`, `bitacora.json` (histórico), `leyes.json` y `promesas.json` |
| `.github/workflows/` | Compilación automática del APK |

## Desarrollo

Hace falta Flutter 3.50 o superior.

```
flutter pub get
flutter run
flutter test
```

Los APK de GitHub se firman con una clave de pruebas (`android/app/pruebas.keystore`). Para la Play Store se usará una clave propia, que se configura con los secretos `KEYSTORE_BASE64` y `KEYSTORE_PASSWORD`, o en local con `android/key.properties`:

```
storeFile=RUTA/AL/bitacora-release.jks
storePassword=CONTRASEÑA
```
