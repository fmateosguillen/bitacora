#!/usr/bin/env python3
"""Comprueba una propuesta del robot antes de aprobarla sola.

Uso: python3 robot/validar_entrada.py DIA data/bitacora.json NUEVA.json

- DIA: la fecha de la rama (robot/DIA, robot/DIA-tarde, robot/DIA-noche).
- data/bitacora.json: la versión que hay ahora en main.
- NUEVA.json: la versión que propone el robot.

Solo puede cambiar la entrada del DIA (nueva o ampliada). Las demás deben
quedar igual, con una excepción: el seguimiento de un hecho contrastado que
tiene `documentoEsperado` (de los últimos 30 días). Ahí solo se permite
quitar ese campo y, si el documento ya ha salido, poner su enlace oficial
el primero en `fuentes` y cambiar el sello a «oficial». Cada hecho de ese día debe cumplir la guía de redacción en lo
que se puede comprobar con una máquina. Si algo falla, escribe los motivos
(en castellano llano) y termina con código 1: entonces la propuesta espera a
que Javi la revise.

Este archivo se ejecuta siempre desde main, nunca desde la rama del robot.
"""
import json
import re
import socket
import sys
from datetime import date
import urllib.request
from pathlib import Path
from urllib.parse import urlparse

RAIZ = Path(__file__).resolve().parent.parent

TIPOS = {"elecciones", "gobierno", "partidos", "ley", "boe", "votacion"}
SELLOS = {"oficial", "contrastado"}
TIPOS_FUENTE = {"oficial", "protagonista", "prensa"}
DIAS_SEGUIMIENTO = 30  # días que se busca el documento oficial esperado

# Organismos oficiales de España. Cualquier dominio .gob.es también vale.
OFICIALES = {
    "boe.es", "congreso.es", "senado.es", "lamoncloa.gob.es", "casareal.es",
    "tribunalconstitucional.es", "juntaelectoralcentral.es", "poderjudicial.es",
    "fiscal.es", "tcu.es",
    "infoelectoral.interior.gob.es", "interior.gob.es", "ine.es",
    "resultados.elecciones.gob.es", "elecciones.gob.es",
    # Gobiernos, boletines y parlamentos autonómicos.
    "juntadeandalucia.es", "parlamentodeandalucia.es",
    "aragon.es", "boa.aragon.es", "cortesaragon.es",
    "asturias.es", "jgpa.es",
    "caib.es", "parlamentib.es",
    "gobiernodecanarias.org", "gobcan.es", "parcan.es",
    "cantabria.es", "parlamento-cantabria.es",
    "castillalamancha.es", "jccm.es", "cortesclm.es",
    "jcyl.es", "ccyl.es",
    "gencat.cat", "govern.cat", "parlament.cat",
    "gva.es", "cortsvalencianes.es",
    "juntaex.es", "asambleaex.es",
    "xunta.gal", "parlamentodegalicia.gal",
    "comunidad.madrid", "madrid.org", "bocm.es", "asambleamadrid.es",
    "carm.es", "borm.es", "asambleamurcia.es",
    "navarra.es", "parlamentodenavarra.es",
    "euskadi.eus", "legebiltzarra.eus",
    "larioja.org", "parlamento-larioja.org",
    "ceuta.es", "melilla.es", "bomemelilla.es",
}

# Webs oficiales de partidos que no acaban en .es, .cat, .eus ni .gal.
# Sirven como fuente del protagonista (tipo «protagonista»).
PARTIDOS = {"compromis.net", "coalicioncanaria.org", "upn.org", "podemos.info"}

# Agencias: varios periódicos con la misma nota cuentan como un solo medio.
AGENCIAS = {"efe": "efe.com", "europa press": "europapress.es",
            "servimedia": "servimedia.es"}

# Medios españoles con dominio que no es .es (los .es, .cat, .eus y .gal ya
# se consideran españoles). Si el robot usa un medio que no está aquí, la
# propuesta espera a Javi; si es español, se añade a esta lista.
MEDIOS_ESPANOLES = {
    "elpais.com", "elmundo.es", "abc.es", "larazon.es", "elespanol.com",
    "elconfidencial.com", "lavanguardia.com", "20minutos.es", "europapress.es",
    "efe.com", "publico.es", "eldiario.es", "rtve.es", "cadenaser.com",
    "ondacero.es", "cope.es", "elperiodico.com", "lavozdegalicia.es",
    "theobjective.com", "vozpopuli.com", "eldebate.com", "eleconomista.es",
    "expansion.com", "cincodias.elpais.com", "infolibre.es", "newtral.es",
    "maldita.es", "elplural.com", "okdiario.com", "libertaddigital.com",
    "esdiario.com", "huffingtonpost.es", "telecinco.es", "antena3.com",
    "lasexta.com", "cuatro.com", "eitb.eus", "ccma.cat", "naiz.eus",
    "elcorreo.com", "diariovasco.com", "elnortedecastilla.es", "lasprovincias.es",
    "ideal.es", "diariosur.es", "laverdad.es", "hoy.es", "larioja.com",
    "heraldo.es", "levante-emv.com", "informacion.es", "lne.es", "farodevigo.es",
    "laopiniondemalaga.es", "diariodesevilla.es", "diariodecadiz.es",
    "eldiariomontanes.es", "elcomercio.es", "canarias7.es", "eldia.es",
    "diariodemallorca.es", "ultimahora.es", "naciodigital.cat", "ara.cat",
    "elnacional.cat", "estrelladigital.es", "politicaelectoral.com",
    "diariodeleon.es", "elfolio.es", "jerezsinfronteras.es",
    "benaventedigital.es", "lainformacion.com", "elsaltodiario.com",
    "eljueves.es", "magnet.xataka.com", "efeagro.com", "servimedia.es",
}

# Palabras que la guía prohíbe (adjetivos y coloquialismos).
PROHIBIDAS = [
    "polémic", "acuerdo histórico", "día histórico", "momento histórico",
    "hito histórico", "resultado histórico", "duro golpe", "escándalo", "por fin",
    "sorprendente", "brutal", "decretazo", "ultraderecha", "sanchismo",
    "según ha podido saber", "fuentes cercanas", "encuesta",
]

errores: list[str] = []


def dominio(url: str) -> str:
    d = (urlparse(url).hostname or "").lower()
    return d[4:] if d.startswith("www.") else d


def termina_en(d: str, conjunto: set[str]) -> bool:
    return any(d == x or d.endswith("." + x) for x in conjunto)


def es_oficial(d: str) -> bool:
    return d.endswith(".gob.es") or termina_en(d, OFICIALES)


def es_espanol(d: str) -> bool:
    if es_oficial(d) or termina_en(d, MEDIOS_ESPANOLES) or termina_en(d, PARTIDOS):
        return True
    return d.endswith((".es", ".cat", ".eus", ".gal"))


def medio(f: dict, d: str) -> str:
    """Quién firma una fuente de prensa: la agencia si es su nota, o el medio."""
    nombre = (f.get("nombre") or "").lower()
    for agencia, dom in AGENCIAS.items():
        if re.search(rf"\b{agencia}\b", nombre) or termina_en(d, {dom}):
            return dom
    return d


def enlace_vivo(url: str) -> bool:
    """Falso solo si la página claramente no existe (404/410 o dominio caído).
    Muchas webs bloquean a los robots (403, 429…): eso no cuenta como fallo."""
    for metodo in ("HEAD", "GET"):
        req = urllib.request.Request(url, method=metodo, headers={
            "User-Agent": "Mozilla/5.0 (Bitacora; comprobacion de enlaces)"})
        try:
            with urllib.request.urlopen(req, timeout=20):
                return True
        except urllib.error.HTTPError as e:
            if e.code in (404, 410):
                if metodo == "HEAD":
                    continue
                return False
            return True
        except urllib.error.URLError as e:
            # Dominio que no existe: el enlace es inventado o está mal.
            if isinstance(e.reason, socket.gaierror):
                return False
            return True
        except Exception:
            return True
    return True


def ids_territorios() -> set[str]:
    txt = (RAIZ / "lib/territorios.dart").read_text(encoding="utf-8")
    ids = set(re.findall(r"(?:Comunidad|Territorio)\(\s*'([a-z0-9-]+)'", txt))
    return ids | {"estado"}


def ids_dibujos() -> set[str]:
    """Dibujos que tiene la app (assets/dibujos/nombre-1.webp…)."""
    return {f.stem.rsplit("-", 1)[0]
            for f in (RAIZ / "assets/dibujos").glob("*.webp")} | {"ninguno"}


def comprobar_dibujo(h: dict, obligatorio: bool) -> None:
    pre = f"Hecho «{h.get('id', '(sin id)')}»: "
    if "dibujo" not in h:
        if obligatorio:
            errores.append(pre + "le falta el campo «dibujo» (guía, sección 5): "
                           "el que mejor encaje o «ninguno».")
    elif h["dibujo"] not in ids_dibujos():
        errores.append(pre + f"el dibujo «{h['dibujo']}» no existe. "
                       "Si ninguno encaja, pon «ninguno».")


def comprobar_hecho(h: dict, dia: str, temas: dict, partidos: set, terr: set,
                    comprobar_enlaces: bool) -> None:
    hid = h.get("id", "(sin id)")
    pre = f"Hecho «{hid}»: "
    for campo in ("id", "tipo", "titulo", "resumen", "queSignifica", "sello",
                  "fuentes", "temas", "subtemas", "etiquetas", "territorios",
                  "partidos"):
        if campo not in h:
            errores.append(pre + f"le falta el campo «{campo}».")
    if errores and any(e.startswith(pre) for e in errores):
        return
    if not re.fullmatch(rf"{dia}-[a-z0-9-]+", h["id"]):
        errores.append(pre + f"el id debe empezar por {dia}- y ir en minúsculas sin tildes.")
    if h["tipo"] not in TIPOS:
        errores.append(pre + f"tipo «{h['tipo']}» no válido.")
    for campo in ("titulo", "resumen", "queSignifica"):
        if not isinstance(h[campo], str) or len(h[campo].strip()) < 10:
            errores.append(pre + f"«{campo}» está vacío o es demasiado corto.")
    if len(h["titulo"].split()) > 15:
        errores.append(pre + "el título pasa de 15 palabras.")
    texto = f"{h['titulo']} {h['resumen']} {h['queSignifica']}".lower()
    for p in PROHIBIDAS:
        if p in texto:
            errores.append(pre + f"usa una expresión que la guía prohíbe: «{p}».")
    if not 1 <= len(h["temas"]) <= 3:
        errores.append(pre + "debe tener de 1 a 3 temas.")
    for t in h["temas"]:
        if t not in temas:
            errores.append(pre + f"tema «{t}» no existe en temas.json.")
    todos_sub = set().union(*temas.values()) if temas else set()
    for s in h["subtemas"]:
        if s not in todos_sub and s not in temas:
            errores.append(pre + f"subtema «{s}» no existe en temas.json.")
    if not 3 <= len(h["etiquetas"]) <= 8:
        errores.append(pre + "debe tener de 3 a 8 etiquetas.")
    if not h["territorios"]:
        errores.append(pre + "le falta el territorio.")
    for t in h["territorios"]:
        if t not in terr:
            errores.append(pre + f"territorio «{t}» no existe.")
    if "estado" in h["territorios"] and len(h["territorios"]) > 1:
        errores.append(pre + "«estado» (todo el país) va solo, sin otros territorios.")
    for p in h["partidos"]:
        if p not in partidos:
            errores.append(pre + f"partido «{p}» no existe en congreso.json.")

    # Fuentes: solo españolas, enlaces reales y la regla de oro.
    sello = h["sello"]
    if sello not in SELLOS:
        errores.append(pre + f"sello «{sello}» no válido.")
    fuentes = h["fuentes"]
    if not fuentes:
        errores.append(pre + "no tiene fuentes.")
        return
    medios = set()
    oficiales = 0
    protagonista = 0
    for f in fuentes:
        url = f.get("url", "")
        d = dominio(url)
        if not url.startswith("https://") or not d:
            errores.append(pre + f"enlace no válido: {url}")
            continue
        if not f.get("nombre"):
            errores.append(pre + f"la fuente {url} no tiene nombre.")
        if f.get("tipo") not in TIPOS_FUENTE:
            errores.append(pre + f"la fuente {url} tiene un tipo no válido.")
        if not es_espanol(d):
            errores.append(pre + f"fuente que no consta como española: {d} "
                           "(si es un medio español, añádelo a MEDIOS_ESPANOLES).")
        if f.get("tipo") == "oficial":
            if es_oficial(d):
                oficiales += 1
            else:
                errores.append(pre + f"{d} está marcada como oficial y no es un organismo oficial.")
        if f.get("tipo") == "protagonista":
            protagonista += 1
        if f.get("tipo") == "prensa":
            medios.add(medio(f, d))
        if comprobar_enlaces and not enlace_vivo(url):
            errores.append(pre + f"el enlace no existe (404 o web caída): {url}")
    if sello == "oficial" and oficiales == 0:
        errores.append(pre + "tiene sello oficial pero ninguna fuente oficial.")
    # Regla de oro (guía, sección 2): camino A (oficial), B (protagonista +
    # un medio) o C (tres medios distintos; una agencia cuenta una vez).
    if sello == "contrastado" and oficiales == 0:
        if protagonista and not medios:
            errores.append(pre + "la palabra del protagonista necesita al menos "
                           "un medio que lo cuente (camino B).")
        elif not protagonista and len(medios) < 3:
            errores.append(pre + "tiene sello contrastado pero no tres medios distintos "
                           f"(tiene {len(medios)}: {', '.join(sorted(medios))}). "
                           "La regla de oro pide tres, o la palabra del "
                           "protagonista más un medio.")
    if fuentes and fuentes[0].get("tipo") != "oficial" and oficiales:
        errores.append(pre + "el documento oficial debe ir el primero en las fuentes.")
    doc = h.get("documentoEsperado")
    if doc is not None:
        if sello != "contrastado":
            errores.append(pre + "solo un hecho contrastado puede llevar «documentoEsperado».")
        if not isinstance(doc, str) or not 10 <= len(doc.strip()) <= 120:
            errores.append(pre + "«documentoEsperado» debe decir qué documento se "
                           "espera, en 10 a 120 caracteres (p. ej. «el decreto en "
                           "el Diario Oficial de Extremadura (DOE)»).")


def comprobar_seguimiento(fecha: str, dia: str, vieja: dict, nueva: dict | None,
                          comprobar_enlaces: bool) -> None:
    """Una entrada de otro día solo puede cambiar por el seguimiento del
    documento oficial esperado (ver la cabecera)."""
    pre = f"Entrada del {fecha}: "
    if nueva is None:
        errores.append(pre + "la borra, y no es la de hoy.")
        return
    if {k: v for k, v in nueva.items() if k != "hechos"} != \
            {k: v for k, v in vieja.items() if k != "hechos"}:
        errores.append(pre + "cambia algo más que los hechos, y no es la de hoy.")
        return
    hv, hn = vieja.get("hechos", []), nueva.get("hechos", [])
    if [h.get("id") for h in hv] != [h.get("id") for h in hn]:
        errores.append(pre + "añade, quita o reordena hechos, y no es la de hoy.")
        return
    try:
        dias = (date.fromisoformat(dia) - date.fromisoformat(fecha)).days
    except ValueError:
        dias = DIAS_SEGUIMIENTO + 1
    for a, b in zip(hv, hn):
        if a == b:
            continue
        hpre = f"Hecho «{a.get('id')}» (del {fecha}): "
        if not a.get("documentoEsperado"):
            errores.append(hpre + "cambia un hecho de otro día que no esperaba "
                           "documento oficial.")
            continue
        if "documentoEsperado" in b:
            errores.append(hpre + "al hacerle seguimiento hay que quitar "
                           "«documentoEsperado».")
            continue
        resto_a = {k: v for k, v in a.items()
                   if k not in ("documentoEsperado", "sello", "fuentes")}
        resto_b = {k: v for k, v in b.items() if k not in ("sello", "fuentes")}
        if resto_a != resto_b:
            errores.append(hpre + "cambia campos que el seguimiento no puede tocar "
                           "(solo sello, fuentes y «documentoEsperado»).")
            continue
        if b.get("sello") == a.get("sello") and b.get("fuentes") == a.get("fuentes"):
            continue  # solo deja de buscarse: vale
        if dias > DIAS_SEGUIMIENTO + 1:
            errores.append(hpre + f"tiene más de {DIAS_SEGUIMIENTO} días: ya no se le "
                           "hace seguimiento (solo se puede quitar «documentoEsperado»).")
            continue
        fv, fn = a.get("fuentes", []), b.get("fuentes", [])
        if b.get("sello") != "oficial" or len(fn) != len(fv) + 1 or fn[1:] != fv:
            errores.append(hpre + "si ha salido el documento, hay que poner su "
                           "enlace el primero en las fuentes, dejar las demás "
                           "igual y cambiar el sello a «oficial».")
            continue
        f = fn[0]
        url = f.get("url", "")
        d = dominio(url)
        if (f.get("tipo") != "oficial" or not url.startswith("https://")
                or not d or not es_oficial(d) or not f.get("nombre")):
            errores.append(hpre + f"la fuente nueva no es un documento oficial "
                           f"español con nombre y enlace válido: {url}")
        elif comprobar_enlaces and not enlace_vivo(url):
            errores.append(hpre + f"el enlace no existe (404 o web caída): {url}")


def main() -> int:
    if len(sys.argv) < 4:
        print(__doc__)
        return 2
    dia, base_ruta, nueva_ruta = sys.argv[1], sys.argv[2], sys.argv[3]
    comprobar_enlaces = "--sin-enlaces" not in sys.argv
    base = json.loads(Path(base_ruta).read_text(encoding="utf-8"))
    try:
        nueva = json.loads(Path(nueva_ruta).read_text(encoding="utf-8"))
    except json.JSONDecodeError as e:
        print(f"- El archivo no es un JSON válido: {e}")
        return 1

    temas = {t["id"]: {s["id"] for s in t.get("subtemas", [])}
             for t in json.loads((RAIZ / "data/temas.json").read_text(encoding="utf-8"))["temas"]}
    partidos = {p["id"] for p in json.loads(
        (RAIZ / "data/congreso.json").read_text(encoding="utf-8"))["partidos"]}
    terr = ids_territorios()

    if set(nueva) - {"actualizado", "entradas"} != set(base) - {"actualizado", "entradas"}:
        errores.append("Cambia campos generales de bitacora.json además de las entradas.")
    for k in set(base) - {"actualizado", "entradas"}:
        if nueva.get(k) != base.get(k):
            errores.append(f"Cambia el campo general «{k}».")

    viejas = {e["fecha"]: e for e in base["entradas"]}
    nuevas = {}
    for e in nueva.get("entradas", []):
        if e.get("fecha") in nuevas:
            errores.append(f"Hay dos entradas con fecha {e.get('fecha')}.")
        nuevas[e.get("fecha")] = e

    seguimientos = False
    for f, e in viejas.items():
        if f == dia:
            continue
        if nuevas.get(f) != e:
            seguimientos = True
            comprobar_seguimiento(f, dia, e, nuevas.get(f), comprobar_enlaces)
    for f in nuevas:
        if f not in viejas and f != dia:
            errores.append(f"Añade una entrada de otro día ({f}).")

    hoy = nuevas.get(dia)
    if hoy is None:
        # Sin entrada de hoy solo vale una propuesta de seguimiento.
        if not seguimientos:
            errores.append(f"No hay entrada del {dia}.")
    else:
        fechas = [e.get("fecha") for e in nueva["entradas"]]
        if fechas != sorted(fechas, reverse=True):
            errores.append("Las entradas no están ordenadas de la más nueva a la más vieja.")
        if dia not in viejas:
            mayor = max((e["numero"] for e in base["entradas"]), default=0)
            if hoy.get("numero") != mayor + 1:
                errores.append(f"La entrada debe llevar el número {mayor + 1}.")
        elif hoy.get("numero") != viejas[dia].get("numero"):
            errores.append("Cambia el número de la entrada de hoy.")
        if not isinstance(hoy.get("resumen"), str) or len(hoy["resumen"].strip()) < 10:
            errores.append("La entrada no tiene resumen del día.")
        hechos = hoy.get("hechos") or []
        if not hechos:
            errores.append("La entrada no tiene hechos.")
        vistos = set()
        todos_ids = {h["id"] for f, e in nuevas.items() if f != dia for h in e.get("hechos", [])}
        antes = {h["id"]: h for h in (viejas.get(dia) or {}).get("hechos", [])}
        for h in hechos:
            if h.get("id") in vistos or h.get("id") in todos_ids:
                errores.append(f"El id «{h.get('id')}» está repetido.")
            vistos.add(h.get("id"))
            # Lo que ya estaba publicado y no cambia no se vuelve a revisar.
            if antes.get(h.get("id")) == h:
                continue
            comprobar_hecho(h, dia, temas, partidos, terr, comprobar_enlaces)
            comprobar_dibujo(h, obligatorio=h.get("id") not in antes)

    if errores:
        for e in errores:
            print(f"- {e}")
        return 1
    print("Todo correcto.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
