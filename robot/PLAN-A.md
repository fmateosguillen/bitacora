# Plan A del robot diario

Lo ejecuta cada mañana (8:44) una tarea programada en la nube de Claude, con la
suscripción de Javi (no gasta API ni necesita el ordenador encendido).

## Pasos

1. Clona `fmateosguillen/bitacora` (rama `main`) y calcula `DIA` = la fecha de
   hoy en Madrid (AAAA-MM-DD).
2. Si `data/bitacora.json` ya tiene una entrada con `fecha` = `DIA`, o ya existe
   la rama `robot/DIA`, no hagas nada más que los pasos 8 y 9.
3. Antes de nada, crea en `main` el archivo `robot/registro/DIA.md` con la línea
   «En curso» y súbelo. Así el plan B sabe que hoy ya hay quien trabaja.
   Después lee `robot/GUIA-REDACCION.md` entera. Es obligatoria.
4. Reúne lo ocurrido desde la última entrada:
   - BOE: `robot/bruto/DIA.json` (lo deja el robot de GitHub a las 7:20,
     con reintentos a las 7:50 y 8:20). boe.es está bloqueado desde la nube,
     así que si no está, pide a GitHub que lo descargue:
     `gh api -X POST repos/fmateosguillen/bitacora/actions/workflows/robot.yml/dispatches -f ref=main -f 'inputs[paso]=recoger'`,
     espera unos 2 minutos y haz `git pull`. Si sigue sin estar, anótalo en
     el registro y sigue con el resto de fuentes.
   - Congreso y Senado: votaciones y leyes aprobadas (congreso.es, senado.es).
   - Gobierno: La Moncloa (referencias del Consejo de Ministros) y cambios de
     cargos.
   - Partidos y actualidad política: busca en prensa de líneas distintas (El
     País, elDiario.es, Público, El Confidencial, La Vanguardia, 20minutos, El
     Mundo, ABC, La Razón, El Español, EFE, Europa Press). Solo medios
   españoles: nunca enlaces a medios de otros países (.mx, .ar, .co…).
5. Aplica la regla de oro: solo entra lo que tenga documento oficial, o tres
   medios de líneas distintas más el propio protagonista. Nada de rumores ni
   encuestas. Ante la duda, fuera.
6. Escribe la entrada nueva al principio de `entradas` en `data/bitacora.json`
   (número = el mayor + 1, `fecha` = `DIA`), con el formato de las entradas que
   ya hay y todos los campos de la guía, incluido `territorios`. Si algo cambia
   la cabecera (gobierno, fases) o los escaños, actualiza también
   `data/gobierno.json` o `data/congreso.json`. Si el BOE publica los
   resultados oficiales de las generales (Junta Electoral Central), ponlo en
   el PR con el enlace: `data/elecciones.json` se rehace desde el PC de Javi
   con `robot/convertir_resultados.py`. Si no hay nada relevante, no
   crees entrada.
7. Si hay entrada: ejecuta `flutter test` (Flutter está en /opt/flutter/bin; si
   no está, valida al menos que el JSON se lee) y la comprobación automática:
   `git show origin/main:data/bitacora.json > /tmp/base.json && python3 robot/validar_entrada.py DIA /tmp/base.json data/bitacora.json --sin-enlaces`.
   Corrige lo que diga hasta que salga «Todo correcto». Después crea la rama
   `robot/DIA`, haz commit (solo `data/bitacora.json`) y abre un PR a `main`
   titulado «Bitácora del DIA» con un resumen de cada hecho y sus fuentes.
   **Se publica solo**: el workflow «Aprobar solas las entradas del robot»
   repite las comprobaciones (también que los enlaces existen) y, si todo
   pasa, lo fusiona sin esperar a Javi. Si falla, se queda abierto y a Javi
   le llega un aviso. Por eso los cambios en `data/gobierno.json`,
   `data/congreso.json` u otros archivos van en un PR aparte, que sí revisa
   Javi.
8. Siempre, haya entrada o no, completa `robot/registro/DIA.md` en `main` con
   qué fuentes has revisado, qué has incluido y qué has descartado y por qué.
   Ese archivo le dice al plan B que hoy no hace falta.

9. Los lunes, y siempre que la prensa hable de un partido nuevo, revisa si
   hay partidos que no están en `data/congreso.json`:
   - Fuente oficial: el Registro de Partidos Políticos del Ministerio del
     Interior (https://www.interior.gob.es, «Registro de Partidos Políticos»),
     inscripciones nuevas desde la última revisión.
   - Solo entran partidos que existan de verdad (inscritos y con actividad
     pública: web, candidaturas o anuncios propios). Nunca inventes datos.
   - Para cada uno, añádelo en una rama `robot/partidos-DIA` con sus siglas,
     nombre completo, `escanos: 0`, sus fuentes y el color mayoritario de su
     logo (búscalo tú en su web; si no lo encuentras, déjalo sin color).
     Abre un PR «Partidos nuevos (DIA)» para que Javi lo apruebe (este no se
     publica solo).
   - Anota la fecha de la revisión y lo encontrado en
     `robot/registro/partidos.md`, aunque no haya nada nuevo.

## Pasadas ligeras (15:00 y 21:00)

Son para no perder lo que pase durante el día. Deben ser rápidas y gastar poco.

1. No vuelvas a leer el BOE ni hagas el repaso completo. Busca solo novedades
   políticas desde la hora de la última pasada (mira `robot/registro/DIA.md`):
   votaciones o leyes aprobadas hoy, Consejo de Ministros, cambios de cargos,
   acuerdos o anuncios oficiales de partidos.
2. Haz pocas búsquedas (unas 5) y lee solo lo necesario para confirmar.
3. Si nada cumple la regla de oro, añade una línea a `robot/registro/DIA.md`
   («15:00: sin novedades») y termina. No escribas nada más.
4. Si hay novedades:
   - Si el PR de hoy (`robot/DIA`) sigue abierto, añade los hechos a esa misma
     rama, en la entrada de hoy.
   - Si ya está aprobado, o no hubo entrada por la mañana, crea la rama
     `robot/DIA-tarde` o `robot/DIA-noche` y abre un PR que añada los hechos a
     la entrada de hoy (o la cree si no existe).
   - Pasa antes `robot/validar_entrada.py` igual que en el paso 7. Estos PR
     también se publican solos si pasan las comprobaciones.
   - Anota en el registro qué has añadido.

## Reglas de los commits

- Autor: `Fco Javier Mateos Guillén <57353821+fmateosguillen@users.noreply.github.com>`.
- Nunca menciones a Claude: sin `Co-Authored-By`, sin enlaces de sesión, sin
  firmas de herramientas, ni en commits ni en el PR.
- No toques el código de la app ni los colores. Solo `data/` y `robot/`.
- Para GitHub usa solo `gh api` (REST). `gh pr` y `gh issue` no funcionan en la nube.
