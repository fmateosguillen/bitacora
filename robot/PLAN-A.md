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
4. Reúne lo ocurrido desde la última entrada, en tres niveles. Empieza
   siempre por lo que ya está descargado (gratis, no gasta búsquedas):
   - `robot/bruto/DIA.json`: el BOE del día (lo deja el robot de GitHub a las
     7:20, con reintentos a las 7:50 y 8:20). Mira también su sección I de
     «Comunidad Autónoma de…»: son leyes autonómicas. boe.es está bloqueado
     desde la nube, así que si no está, pide a GitHub que lo descargue:
     `gh api -X POST repos/fmateosguillen/bitacora/actions/workflows/robot.yml/dispatches -f ref=main -f 'inputs[paso]=recoger'`,
     espera unos 2 minutos y haz `git pull`. Si sigue sin estar, anótalo en
     el registro y sigue con el resto de fuentes.
   - `robot/bruto/DIA-oficial.json` (lo deja el mismo paso de GitHub): lo publicado ayer y hoy en los canales
     oficiales de `robot/fuentes_oficiales.json` (Consejo de Ministros,
     boletines y gobiernos y parlamentos autonómicos). Cada elemento trae ya su
     `territorio`. Abre el enlace antes de usarlo.

   Después busca en la web, con unas **16 búsquedas como mucho** en total:
   - **Estado** (unas 6): votaciones y leyes del Congreso y el Senado,
     Consejo de Ministros, cambios de cargos, decisiones de los partidos, y
     una búsqueda de tribunales y Fiscalía (Supremo, Audiencia Nacional,
     Anticorrupción, informes de la UCO o la UDEF) sobre cargos públicos o
     partidos (guía, sección 2 bis).
   - Pon siempre la fecha completa en la búsqueda («3 de diciembre de 2026»)
     y descarta lo que no sea de ayer o de hoy. Si una búsqueda devuelve
     sobre todo noticias antiguas, repítela una vez con otras palabras
     (por ejemplo, «última hora» y el nombre de un medio de la lista).
   - **Comunidades** (unas 7): una búsqueda por cada grupo, con el nombre de
     las comunidades y «Consejo de Gobierno», «parlamento», «ley» o
     «presupuestos» y la fecha. Grupos: Andalucía y Extremadura; Cataluña,
     Baleares y Comunidad Valenciana; Madrid y Castilla-La Mancha; Castilla y
     León, Galicia y Asturias; País Vasco, Navarra, La Rioja y Cantabria;
     Aragón y Murcia; Canarias, Ceuta y Melilla. Si un día pasa poco a nivel
     nacional, dedica más a este nivel.
   - **Provincias y capitales** (unas 3): solo si alguna búsqueda anterior
     apunta a algo (presupuestos de una diputación, moción de censura en una
     capital, cambio de alcalde).

   Fuentes de prensa, siempre españolas y de líneas distintas:
   - Nacionales: El País, elDiario.es, Público, El Confidencial, La
     Vanguardia, 20minutos, El Mundo, ABC, La Razón, El Español, El
     Periódico, RTVE, Cadena SER, COPE, Onda Cero, EFE, Europa Press.
   - Regionales y locales (ejemplos, no lista cerrada): Diario de Sevilla, Sur,
     Ideal, Heraldo de Aragón, La Nueva España, Diario de Mallorca, Canarias7,
     El Diario Montañés, La Tribuna, El Norte de Castilla, Diario de León,
     Ara, El Periódico, Levante-EMV, Las Provincias, Hoy, La Voz de Galicia,
     Faro de Vigo, Telemadrid, La Verdad, Diario de Navarra, El Correo, Deia,
     Naiz, La Rioja, El Faro de Ceuta, El Faro de Melilla, y las televisiones
     autonómicas (Canal Sur, 3Cat, À Punt, TVG, EITB, Telemadrid…).
   - Nunca medios de fuera de España (.mx, .ar, .co…, ni Infobae).
5. Aplica la regla de oro de la guía (sección 2): camino A (documento oficial,
   basta uno), B (palabra del propio protagonista en su canal oficial más un
   medio, solo para lo que decide sobre sí mismo) o C (tres medios de líneas
   distintas, una agencia cuenta una vez). Nada de rumores ni encuestas. Ante
   la duda, fuera. Antes de descartar algo que solo cuenta un medio, mira si
   el protagonista lo ha publicado en su web oficial (camino B) o si hay un
   documento oficial (camino A): muchos descartes se salvan así.

   Un día normal debería dar entre 3 y 8 hechos sumando los tres niveles. Si
   salen menos, que sea porque no ha pasado más, no porque no se ha buscado.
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
   Anota también cuántas búsquedas has hecho por nivel (estado, comunidades,
   provincias) y qué canales de `DIA-oficial.json` han fallado.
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
   acuerdos o anuncios oficiales de partidos, tribunales, Fiscalía e
   investigaciones policiales que afecten a cargos públicos o partidos
   (guía, sección 2 bis), y Consejos de Gobierno o plenos autonómicos de hoy.
   Pon la fecha completa en cada búsqueda.
2. Haz pocas búsquedas (unas 5: 3 de nivel estatal, una de ellas de tribunales, y 2 de comunidades) y lee
   solo lo necesario para confirmar. Repasa también lo descartado por la
   mañana: si ya hay documento oficial o comunicado del protagonista, puede
   entrar ahora.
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

## Mantener los canales oficiales

`robot/fuentes_oficiales.json` lista los canales RSS oficiales que GitHub
descarga gratis cada mañana en `robot/bruto/DIA-oficial.json`. Para comprobar
que siguen funcionando, o buscar canales nuevos, lanza el robot de GitHub
Actions con el paso `probar-fuentes`: no guarda nada, solo lo muestra. Un canal
solo se añade si esa prueba lo lee bien. Si `DIA-oficial.json` trae un canal en
`errores` varios días seguidos, anótalo en el registro para quitarlo.
