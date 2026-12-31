# Ficha de Google Play (español de España)

Copia y pega cada bloque en Play Console → **Crecer → Presencia en la tienda →
Ficha principal**. Los límites de caracteres ya están comprobados.

## Nombre de la app (máx. 30)

```
Bitácora: Diario político
```

## Descripción breve (máx. 80)

```
Lo que pasa en el Congreso y en el BOE, contado para que se entienda.
```

## Descripción completa (máx. 4000)

```
Bitácora es el diario de a bordo de la política española. Cada día te cuenta, en lenguaje sencillo, qué ha pasado y por qué importa: las leyes que se votan, quién votó qué, lo que publica el BOE y lo que prometió cada partido.

QUÉ ENCUENTRAS
• Hoy: lo más importante del día, explicado en pocas líneas y con el contexto que hace falta para entenderlo.
• Cada noticia lleva un dibujo a tinta o un mapa de la zona, al estilo de un cuaderno de a bordo.
• Leyes y votaciones: qué se vota en el Congreso y el Senado, cómo votó cada grupo y qué argumentos dio cada uno.
• El BOE en lenguaje llano: lo que se publica en el Boletín Oficial del Estado, traducido a palabras de todos los días.
• Gobierno: quién gobierna, quién forma parte del Gobierno y en qué situación está.
• Elecciones: resultados por provincia y por municipio, con un mapa y un buscador por pueblo.
• Promesas: los programas electorales reales, punto por punto, con su estado (pendiente, en marcha o cumplida) y un buscador sencillo.
• Constitución: el texto completo, artículo por artículo, explicado.
• Bitácora: el histórico de todo lo que ha pasado, con buscador y filtros.
• Avisos: elige qué te interesa (leyes, BOE, tu provincia, los partidos que sigues) y te avisamos solo de eso.

CÓMO TRABAJAMOS
• Fuentes oficiales primero: BOE, Congreso, Senado, La Moncloa y otras instituciones. Cada hecho enlaza a su documento original.
• Si algo no tiene aún documento oficial, solo entra si lo confirman varios medios de líneas editoriales distintas, y lo marcamos como «Contrastado».
• Sin rumores, sin fuentes anónimas, sin encuestas y sin titulares sensacionalistas.
• Todos los partidos tienen el mismo espacio y la misma plantilla. No opinamos: explicamos qué dice cada uno con sus propias palabras.
• Si nos equivocamos, lo corregimos y dejamos anotado el cambio.

PENSADA PARA TODO EL MUNDO
• Textos claros y letra grande ajustable.
• Modo claro y oscuro, buen contraste y compatible con lectores de pantalla.
• Sin cuenta, sin publicidad y sin rastreo. Lo que eliges se guarda solo en tu móvil.
• Código abierto: cualquiera puede revisar cómo funciona en github.com/fmateosguillen/bitacora

AVISO IMPORTANTE
Bitácora es un proyecto independiente. No es una app oficial y no representa al Gobierno de España, a las Cortes Generales ni a ninguna otra institución o partido político. La información oficial procede de fuentes públicas, principalmente:
• Boletín Oficial del Estado: https://www.boe.es
• Congreso de los Diputados: https://www.congreso.es
• Senado: https://www.senado.es
• La Moncloa: https://www.lamoncloa.gob.es
• Ministerio del Interior (resultados electorales): https://www.interior.gob.es
```

## Categoría y datos de contacto

- **Tipo de app:** Aplicación
- **Categoría:** Noticias y revistas
- **Etiquetas** (hasta 5, Play las propone): Noticias, Política, Educación
- **Correo de contacto:** obligatorio y público. Usa uno que no te importe
  mostrar (puede ser una dirección nueva solo para la app).
- **Sitio web:** `https://github.com/fmateosguillen/bitacora`
- **Política de privacidad:** `https://github.com/fmateosguillen/bitacora/blob/main/docs/privacidad.md`

## Gráficos

Todos están en `play/graficos/`:

| Qué | Archivo | Requisito de Play |
|---|---|---|
| Icono de la app | `icono-512.png` | 512 × 512 PNG |
| Gráfico destacado | `grafico-destacado-1024x500.png` | 1024 × 500 PNG/JPG |
| Capturas de teléfono | `capturas/*.png` (8, en orden; se montan con `python3 play/montar_capturas.py` a partir de `pantallas/` y `play/titulares.json`) | de 2 a 8; 1080 × 1920 |

## Notas de la versión (primera subida)

```
<es-ES>
Primera versión de Bitácora en Google Play.
</es-ES>
```
