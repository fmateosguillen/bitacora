# Plan A del robot diario

Lo ejecuta cada mañana una tarea programada en la nube de Claude, con la
suscripción de Javi (no gasta API ni necesita el ordenador encendido).

## Pasos

1. Clona `fmateosguillen/bitacora` (rama `main`) y calcula `DIA` = la fecha de
   hoy en Madrid (AAAA-MM-DD).
2. Si `data/bitacora.json` ya tiene una entrada con `fecha` = `DIA`, o ya existe
   la rama `robot/DIA`, no hagas nada más que el paso 8.
3. Antes de nada, crea en `main` el archivo `robot/registro/DIA.md` con la línea
   «En curso» y súbelo. Así el plan B sabe que hoy ya hay quien trabaja.
   Después lee `robot/GUIA-REDACCION.md` entera. Es obligatoria.
4. Reúne lo ocurrido desde la última entrada:
   - BOE: `robot/bruto/DIA.json` si existe (lo deja el robot de GitHub a las
     7:20). Si no, consulta el sumario en boe.es.
   - Congreso y Senado: votaciones y leyes aprobadas (congreso.es, senado.es).
   - Gobierno: La Moncloa (referencias del Consejo de Ministros) y cambios de
     cargos.
   - Partidos y actualidad política: busca en prensa de líneas distintas (El
     País, elDiario.es, Público, El Confidencial, La Vanguardia, 20minutos, El
     Mundo, ABC, La Razón, El Español, EFE, Europa Press).
5. Aplica la regla de oro: solo entra lo que tenga documento oficial, o tres
   medios de líneas distintas más el propio protagonista. Nada de rumores ni
   encuestas. Ante la duda, fuera.
6. Escribe la entrada nueva al principio de `entradas` en `data/bitacora.json`
   (número = el mayor + 1, `fecha` = `DIA`), con el formato de las entradas que
   ya hay y todos los campos de la guía, incluido `territorios`. Si algo cambia
   la cabecera (gobierno, fases) o los escaños, actualiza también
   `data/gobierno.json` o `data/congreso.json`. Si no hay nada relevante, no
   crees entrada.
7. Si hay entrada: ejecuta `flutter test` (Flutter está en /opt/flutter/bin; si
   no está, valida al menos que el JSON se lee), crea la rama `robot/DIA`,
   haz commit y abre un PR a `main` titulado «Bitácora del DIA» con un resumen
   de cada hecho y sus fuentes, para que Javi lo apruebe.
8. Siempre, haya entrada o no, completa `robot/registro/DIA.md` en `main` con
   qué fuentes has revisado, qué has incluido y qué has descartado y por qué.
   Ese archivo le dice al plan B que hoy no hace falta.

## Reglas de los commits

- Autor: `Fco Javier Mateos Guillén <57353821+fmateosguillen@users.noreply.github.com>`.
- Nunca menciones a Claude: sin `Co-Authored-By`, sin enlaces de sesión, sin
  firmas de herramientas, ni en commits ni en el PR.
- No toques el código de la app ni los colores. Solo `data/` y `robot/`.
