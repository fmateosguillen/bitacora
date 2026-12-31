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
     notas de los ministerios, boletines y gobiernos y parlamentos
     autonómicos; se renueva también a las 14:25 y 20:25). Repasa **todas**
     las notas de ministerios y consejerías con la guía, sección 6 ter: es la
     forma gratis de no perder lo que el Gobierno anuncia fuera del BOE. Cada elemento trae ya su
     `territorio`. Abre el enlace antes de usarlo.

   - `robot/bruto/DIA-prensa.json` (lo deja el mismo paso de GitHub, y se
     renueva a las 14:25 y 20:25): titulares de unos 20 medios españoles de
     líneas distintas de las últimas 30 horas. En `temas` vienen ya
     agrupados los que hablan de lo mismo, con cuántos grupos de medios lo
     cuentan (`grupos`) y de qué líneas. **Repasa siempre todos los temas
     con 3 grupos o más**: son lo que ha pasado hoy. Son solo pistas: abre
     las noticias y aplica la regla de oro antes de publicar. Echa también
     un vistazo rápido a `titulares` por si algo importante solo sale en un
     medio y merece una búsqueda. Si el archivo
     no está o es viejo, pídelo con el mismo dispatch que el BOE pero con
     `-f 'inputs[paso]=prensa'`.

   - `robot/registro/fechas-clave.md` (gratis): fechas en que empieza a
     aplicarse algo de una ley ya publicada (guía, sección 2 quater). Si hoy
     es el día de una de ellas, o el de su aviso, prepara el hecho con la ley
     (camino A) y márcalo como hecho en esa tabla. Añade a la tabla cada
     fecha nueva que encuentres al leer el BOE o las noticias (con el enlace
     a la ley y el artículo). Se sube a `main` igual que el registro del día.

   Después busca en la web, con unas **14 búsquedas como mucho** en total.
   Cómo buscar (comprobado el 3-dic: la búsqueda normal devuelve casi siempre
   noticias de meses atrás o de otros países, aunque pongas la fecha):
   - **Barrido del día** (2 búsquedas, siempre las primeras, en modo
     **ampliado**: `mode: "extended"` de WebSearch). Por ejemplo «última hora
     política España hoy» con la fecha completa, y «temas del día EFE» o «las
     noticias más importantes del» con la fecha. Saca de ahí la lista de lo
     que ha pasado y compárala con los `temas` de la prensa.
   - **Confirmar** cada candidato con búsquedas concretas (nombre de la
     persona o institución, lugar y una palabra clave). Usa el modo normal; si
     devuelve sobre todo cosas antiguas, repítela una vez en modo ampliado.
     No gastes más de 5 búsquedas ampliadas en la pasada de la mañana.
   - **Estado** (unas 5): votaciones y leyes del Congreso y el Senado,
     Consejo de Ministros, cambios de cargos, decisiones de los partidos, y
     una búsqueda de tribunales y Fiscalía (Supremo, Audiencia Nacional,
     Anticorrupción, informes de la UCO o la UDEF) sobre cargos públicos o
     partidos (guía, sección 2 bis). Mira también la **Casa Real y las altas
     instituciones** (discursos y actos del Rey, presidentes del Congreso, el
     Senado, el Tribunal Constitucional o el CGPJ, Defensor del Pueblo) y lo
     que haga España fuera (Bruselas, cumbres, relaciones con otros países)
     cuando sea sobre España (guía, sección 2 ter). Muchas de estas búsquedas
     ya se ahorran con el barrido y la prensa.
   - **Fechas que llegan** (1, solo los lunes, en modo ampliado): qué
     cambia esta semana o este mes por leyes ya aprobadas, por ejemplo
     «entra en vigor» o «a partir del» con las fechas de la semana. Lo que
     salga se comprueba en el BOE y se apunta en `robot/registro/fechas-clave.md`.
     Cuenta dentro de las 14 y de las 5 ampliadas. Es la única búsqueda
     que mira hacia delante: no descartes lo que salga por no ser de hoy.
   - **Ministerios y consejerías** (2, guía sección 6 ter): 1 en modo
     **ampliado** sobre lo que han lanzado, anunciado o presentado los
     ministerios del Gobierno en los últimos 3 días (campañas, programas,
     ayudas, contratos, aplicaciones), por ejemplo «ministerio lanza» o
     «ministerio presenta» con las fechas; y 1 en modo normal sobre las
     consejerías de las comunidades («consejería anuncia», «la Junta lanza»,
     con las fechas). Cuentan dentro de las 14.
   - Pon siempre la fecha completa en la búsqueda («3 de diciembre de 2026»).
   - **Hasta 3 días atrás**: entra lo ocurrido hoy, ayer y los dos días
     anteriores (a veces la prensa tarda en contarlo), siempre que no esté
     ya en `data/bitacora.json` ni descartado en el registro de esos días.
     Va en la entrada de hoy y el hecho dice qué día pasó («El miércoles 2
     de diciembre, el Ministerio…»). Lo de antes, fuera.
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
   - Ayuntamientos: no se buscan a propósito. Solo si la noticia es grande,
     sale en varios periódicos y cumple la regla de oro (guía, 6 ter).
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
   Antes de cerrar, vuelve a los `temas` de la prensa con 3 grupos o más:
   cada uno tiene que estar en la entrada o en el registro con el motivo del
   descarte.
6. Escribe la entrada nueva al principio de `entradas` en `data/bitacora.json`
   (número = el mayor + 1, `fecha` = `DIA`), con el formato de las entradas que
   ya hay y todos los campos de la guía, incluidos
   `territorios` y `dibujo` (el que encaje con lo que cuenta, o `ninguno`). Si algo cambia
   la cabecera (gobierno, fases) o los escaños, actualiza también
   `data/gobierno.json` o `data/congreso.json`. Si el BOE publica los
   resultados oficiales de las generales (Junta Electoral Central), ponlo en
   el PR con el enlace: `data/elecciones.json` se rehace desde el PC de Javi
   con `robot/convertir_resultados.py`. Si no hay nada relevante, no
   crees entrada.
6 bis. **Seguimiento del documento oficial esperado.** Repasa los hechos de
   los últimos 30 días de `data/bitacora.json` que tienen `documentoEsperado`
   (la app le dice a la gente que los buscamos cada mañana, así que hay que
   hacerlo de verdad). Para cada uno:
   - Búscalo primero en lo gratis: `robot/bruto/DIA.json` (BOE, también su
     sección I de comunidades) y `robot/bruto/DIA-oficial.json` (boletines y
     gobiernos autonómicos). Como mucho **1 búsqueda en modo normal** en total
     para todos los pendientes, y solo si hay alguno de más de 2 días.
   - Si ha salido y dice lo mismo que el hecho: pon el enlace (abierto y leído)
     el **primero** en `fuentes`, con `tipo: oficial` y un nombre claro, deja
     las demás fuentes igual, cambia `sello` a `oficial` y quita
     `documentoEsperado`. No toques nada más del hecho (título, textos…): la
     comprobación automática lo rechazaría. Si el documento cambia algo
     importante del hecho, no lo toques y anótalo en el registro para Javi.
   - Si tiene más de 30 días y no ha salido: quita `documentoEsperado` (la app
     deja de prometer el enlace) y anótalo en el registro.
   - Estos cambios van en el mismo PR del día (`robot/DIA`). Si hoy no hay
     entrada, abre igualmente `robot/DIA` solo con el seguimiento, titulado
     «Bitácora del DIA: documentos oficiales». Se publican solos si pasan las
     comprobaciones.
7. Si hay entrada (o seguimiento del paso 6 bis): ejecuta `flutter test` (Flutter está en /opt/flutter/bin; si
   no está, valida al menos que el JSON se lee) y la comprobación automática:
   `git show origin/main:data/bitacora.json > /tmp/base.json && python3 robot/validar_entrada.py DIA /tmp/base.json data/bitacora.json --sin-enlaces`.
   Corrige lo que diga hasta que salga «Todo correcto». Después crea la rama
   `robot/DIA`, haz commit (solo `data/bitacora.json`) y abre un PR a `main`
   titulado «Bitácora del DIA» con un resumen de cada hecho y sus fuentes.
   **Se publica solo**: el workflow «Aprobar solas las entradas del robot»
   repite las comprobaciones (también que los enlaces existen) y, si todo
   pasa, lo fusiona sin esperar a Javi. Si falla, se queda abierto y a Javi
   le llega un aviso. Por eso los cambios en `data/congreso.json` u otros
   archivos van en un PR aparte, que sí revisa Javi.
   **La cabecera del Gobierno (`data/gobierno.json`) también se publica
   sola**, en cualquiera de las tres pasadas, pero en su propio PR: rama
   `robot/DIA-cabecera`, solo con ese archivo, titulado «Cabecera: …».
   Actualízala en cuanto cambie algo de sus fases (fecha de la investidura,
   resultado de la votación, nuevo Gobierno). Pon en `actualizado` la fecha de
   hoy, conserva las fuentes que hay y añade las nuevas: una oficial o tres
   medios distintos. Si cambian el presidente o la situación del Gobierno,
   tiene que ser una oficial. Compruébala antes con
   `git show origin/main:data/gobierno.json > /tmp/gob.json && python3 robot/validar_cabecera.py DIA /tmp/gob.json data/gobierno.json --sin-enlaces`.
   Si la rama ya existe y su PR está cerrado, créala de nuevo desde `main`.
8. Siempre, haya entrada o no, completa `robot/registro/DIA.md` en `main` con
   qué fuentes has revisado, qué has incluido y qué has descartado y por qué.
   Anota también cuántas búsquedas has hecho por nivel (barrido, estado,
   comunidades, provincias), cuántas en modo ampliado, y qué canales de
   `DIA-oficial.json` y `DIA-prensa.json` han fallado.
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
   desde la hora de la última pasada (mira `robot/registro/DIA.md`).
   Empieza por `robot/bruto/DIA-prensa.json` (gratis, se renueva a las 14:25
   y a las 20:25; mira su campo `generado`): repasa los `temas` con 3 grupos
   o más que no estén ya en la entrada de hoy ni descartados en el registro,
   y las notas nuevas de ministerios y consejerías de
   `robot/bruto/DIA-oficial.json` (también se renueva a las 14:25 y 20:25).
   Si el archivo es de antes de las 14:00 (tarde) o de las 20:00 (noche),
   pídelo con el dispatch `-f 'inputs[paso]=prensa'`, espera 2 minutos y haz
   `git pull`; si sigue sin llegar, sigue sin él.
2. Haz pocas búsquedas (unas 5): 1 barrido del día en modo **ampliado**
   (`mode: "extended"`, «última hora política España» con la fecha), y el
   resto en modo normal para confirmar lo que salga del barrido o de la
   prensa, más una de tribunales y una de comunidades si no ha salido nada.
   Como mucho 2 búsquedas ampliadas por pasada. Ten en cuenta también
   Casa Real y altas instituciones (guía, sección 2 ter) y lo que anuncien
   ministerios y consejerías (guía, sección 6 ter); vale lo de hasta 3 días
   atrás de la pasada de la mañana. Lee solo lo
   necesario para confirmar. Repasa también lo descartado por la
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
     Si esa rama ya existe en GitHub y su PR está fusionado o cerrado (por
     ejemplo, por un hecho añadido a mano), créala de nuevo desde `main` y
     súbela con `git push --force-with-lease`; luego abre un PR nuevo.
   - Pasa antes `robot/validar_entrada.py` igual que en el paso 7. Estos PR
     también se publican solos si pasan las comprobaciones.
   - Anota en el registro qué has añadido.
   - Si la novedad cambia la cabecera del Gobierno, actualízala también en su
     propio PR `robot/DIA-cabecera` (paso 7).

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
