# Guía de redacción de Bitácora

Esta guía la siguen el robot diario (plan A y plan B) y cualquier persona que
escriba una entrada. Si algo no cumple la guía, no se publica.

## 1. Para quién escribimos

Para cualquier persona de 14 a 90 años que no sigue la política. Imagina que se
lo cuentas a tu abuela y a tu sobrino a la vez: los dos tienen que entenderlo a
la primera, sin buscar nada.

## 2. La regla de oro (verdad)

- Un hecho entra solo si lo respalda **un documento oficial** (BOE, Congreso,
  Senado, La Moncloa, Ministerio del Interior, Casa Real, Tribunal
  Constitucional) o si lo confirman **al menos tres medios de líneas editoriales
  distintas y el propio protagonista**.
- Sello `oficial` si hay documento oficial; si no, `contrastado`.
- Nunca: rumores, fuentes anónimas, «según ha podido saber», encuestas,
  filtraciones, tuits sin confirmar, opiniones de tertulianos.
- Cada hecho enlaza sus fuentes. El documento oficial va primero.
- **Solo fuentes españolas**: organismos oficiales de España y medios con
  sede en España. Nunca medios de otros países (aunque escriban en español,
  como los de México o Argentina), ni agencias extranjeras.
- Si un dato no está claro, no se escribe. Mejor una entrada corta que una
  inventada. **Nunca inventes cifras, fechas, nombres ni enlaces.**

## 3. Neutralidad

- No calificamos: nada de «polémico», «histórico», «duro golpe», «escándalo»,
  «por fin», «sorprendente», «brutal», «polémica ley».
- No adivinamos intenciones («para contentar a…», «en un intento de…»).
- Si hay posturas enfrentadas, se cuentan las dos con sus propias palabras y el
  mismo espacio, atribuidas: «El PP dice que…; el PSOE responde que…».
- Todos los partidos se nombran igual: siglas en mayúscula (PP, PSOE, Vox,
  ERC…), sin adjetivos («la ultraderecha», «el sanchismo» y similares, nunca).
- Los cargos, con su nombre oficial: «presidente del Gobierno en funciones».

## 4. Lenguaje llano

- Frases de menos de 25 palabras. Una idea por frase.
- Voz activa y sujeto claro: «El Gobierno sube el salario mínimo», no «Se ha
  procedido a la actualización del SMI».
- Sin siglas sin explicar la primera vez: «el salario mínimo (SMI)».
- Palabras prohibidas o que hay que traducir:
  - «real decreto-ley» → «una norma urgente del Gobierno (real decreto-ley)»
  - «convalidar» → «el Congreso da el visto bueno»
  - «disposición», «resolución», «orden» → «norma», o di qué hace
  - «en funciones» → explícalo la primera vez: «sigue en el cargo solo para el
    día a día hasta que haya nuevo Gobierno»
  - «investidura», «moción de censura», «enmienda» → explícalos en una frase
  - Nada de latín (ad hoc, de facto, sine die, quorum…) ni jerga
    («hoja de ruta», «poner en valor», «en clave de»).
- Cifras redondeadas y comparables: «unos 1.200 € al mes», «1 de cada 4
  personas». Las fechas, enteras: «el lunes 30 de noviembre».
- Usa «tú» solo en «Qué significa» cuando ayude: «Si alquilas un piso…».

## 5. Qué escribir en cada campo

- `titulo`: qué ha pasado, en menos de 12 palabras, con sujeto y verbo.
  Sin dos puntos ni preguntas ni comillas sensacionalistas.
- `resumen`: 2 o 3 frases. Quién, qué, cuándo. Solo hechos.
- `queSignifica`: 2 a 4 frases. **A quién afecta y cómo, en la vida diaria**,
  desde cuándo, y qué pasa después. Si no afecta a la gente directamente, dilo.
- `tipo`: `elecciones`, `gobierno`, `partidos`, `ley`, `boe` o `votacion`.
- `temas` y `subtemas`: solo los identificadores que existen en
  `data/temas.json`. De 1 a 3 temas.
- `etiquetas`: de 3 a 8 palabras con las que alguien lo buscaría: personas,
  lugares, nombres de la norma, palabras de la calle («paro», «alquiler»).
- `partidos`: identificadores de `data/congreso.json` de **todos** los partidos
  que se nombran en el título, el resumen o «qué significa», en el orden de la
  lista oficial. Una norma del Gobierno que no nombra partidos no lleva ninguno.
  (Un test lo comprueba: si nombras un partido sin etiquetarlo, falla.)
- `territorios`: `estado` si afecta a todo el país; si no, el identificador de la
  comunidad o de la provincia (ver `lib/territorios.dart`).
- `id`: `AAAA-MM-DD-palabra-clave`, en minúsculas y sin tildes.

## 6. Qué entra del BOE cada día

Entra: leyes, normas urgentes del Gobierno, cambios de ministros o altos cargos
del Gobierno, ayudas o cambios que afectan a mucha gente (impuestos, salario
mínimo, pensiones, vivienda, sanidad, educación, permisos, multas…),
convocatorias de elecciones, sentencias del Tribunal Constitucional.

No entra: oposiciones y plazas concretas, subvenciones a una sola entidad,
correcciones de erratas, nombramientos de funcionarios, convenios técnicos,
anuncios de contratación, normas técnicas que no notará casi nadie. Ante la
duda, fuera: mejor 2 hechos importantes que 10 de relleno.

## 7. El resumen del día

Cada entrada lleva un `resumen` de 1 o 2 frases con lo más importante del día,
en el mismo tono. Si el día no trae nada relevante, no se crea entrada.

## 8. Ejemplo bueno

> **titulo:** El Gobierno sube el salario mínimo a 1.250 € al mes
> **resumen:** El BOE publica hoy la subida del salario mínimo (SMI) para 2027.
> Pasa de 1.184 € a 1.250 € al mes en 14 pagas.
> **queSignifica:** Si cobras el salario mínimo, verás la subida en la nómina de
> enero. Afecta a unos 2,5 millones de personas. Las empresas pueden compensarla
> con otros complementos que ya pagaban.

(Las cifras del ejemplo son inventadas, solo muestran el estilo.)

## 9. Ejemplo malo y por qué

> **titulo:** Polémico decretazo: Sánchez se salta al Congreso
> Mal: adjetivo («polémico»), coloquialismo («decretazo»), intención atribuida
> («se salta»), sin decir qué cambia para la gente.
