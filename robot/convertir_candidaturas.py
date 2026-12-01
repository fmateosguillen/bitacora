"""Convierte las candidaturas del BOE al formato de la app.

Entrada: robot/bruto/candidaturas/*.xml (los descarga recoger_candidaturas.py
desde GitHub Actions). Salida: data/candidaturas.json, con las listas al
Congreso de cada provincia en su orden, ya con las correcciones de errores
publicadas después.

Uso: python robot/convertir_candidaturas.py

Sin IA: lee el texto del BOE tal cual. Si una corrección no encaja o un
partido con escaño no aparece en las listas, se para con un error en vez de
adivinar.
"""

import json
import re
import sys
import unicodedata
from html import unescape
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "robot"))
from convertir_resultados import SIGLAS  # noqa: E402

BRUTO = RAIZ / "robot" / "bruto" / "candidaturas"
CORRECCION = re.compile(r"corrección de errores", re.I)

# Nombre de la Junta Electoral → id de provincia de la app.
PROVINCIAS = {
    "alava": "alava", "araba": "alava", "araba/alava": "alava", "alava/araba": "alava",
    "albacete": "albacete", "alicante": "alicante", "alicante/alacant": "alicante",
    "alacant": "alicante", "almeria": "almeria", "avila": "avila",
    "badajoz": "badajoz", "illes balears": "baleares", "baleares": "baleares",
    "islas baleares": "baleares", "barcelona": "barcelona", "burgos": "burgos",
    "caceres": "caceres", "cadiz": "cadiz", "castellon": "castellon",
    "castello": "castellon", "castellon/castello": "castellon",
    "ciudad real": "ciudad-real", "cordoba": "cordoba", "a coruna": "a-coruna",
    "la coruna": "a-coruna", "cuenca": "cuenca", "girona": "girona",
    "granada": "granada", "guadalajara": "guadalajara", "gipuzkoa": "gipuzkoa",
    "guipuzcoa": "gipuzkoa", "huelva": "huelva", "huesca": "huesca",
    "jaen": "jaen", "leon": "leon", "lleida": "lleida", "la rioja": "la-rioja",
    "lugo": "lugo", "madrid": "madrid", "malaga": "malaga", "murcia": "murcia",
    "navarra": "navarra", "ourense": "ourense", "asturias": "asturias",
    "palencia": "palencia", "las palmas": "las-palmas",
    "pontevedra": "pontevedra", "salamanca": "salamanca",
    "santa cruz de tenerife": "santa-cruz-de-tenerife", "cantabria": "cantabria",
    "segovia": "segovia", "sevilla": "sevilla", "soria": "soria",
    "tarragona": "tarragona", "teruel": "teruel", "toledo": "toledo",
    "valencia": "valencia", "valencia/valencia": "valencia",
    "valladolid": "valladolid", "bizkaia": "bizkaia", "vizcaya": "bizkaia",
    "zamora": "zamora", "zaragoza": "zaragoza", "ceuta": "ceuta",
    "melilla": "melilla",
}


def norm(s: str) -> str:
    s = unicodedata.normalize("NFKD", s.lower())
    s = "".join(c for c in s if not unicodedata.combining(c))
    s = re.sub(r"\s+", " ", s).strip()
    return re.sub(r"\(\s+", "(", re.sub(r"\s+\)", ")", s))


def parrafos(xml: str) -> list[tuple[str, str]]:
    """(clase, texto) de cada párrafo del texto del BOE."""
    cuerpo = xml[xml.find("<texto>"):]
    out = []
    for m in re.finditer(r'<p(?: class="([^"]*)")?>(.*?)</p>', cuerpo, re.S):
        t = re.sub(r"<[^>]+>", " ", m.group(2))
        t = re.sub(r"\s+", " ", unescape(t)).strip()
        if t:
            out.append((m.group(1) or "", t))
    return out


def provincia(titulo: str) -> str:
    n = norm(re.sub(r"^JUNTA ELECTORAL (PROVINCIAL )?DE ", "", titulo, flags=re.I))
    n = n.replace(" / ", "/")
    if n not in PROVINCIAS:
        raise SystemExit(f"Junta electoral desconocida: {titulo!r}")
    return PROVINCIAS[n]


def leer_listas(xml: str) -> dict:
    """{provincia: {cabecera de candidatura: [líneas]}} solo del Congreso."""
    listas: dict = {}
    prov = camara = cand = None
    for clase, t in parrafos(xml):
        if clase == "centro_negrita" and t.upper().startswith("JUNTA ELECTORAL"):
            prov, camara, cand = provincia(t), None, None
        elif clase == "centro_cursiva":
            camara = "congreso" if "CONGRESO" in t.upper() else (
                "senado" if "SENADO" in t.upper() else camara)
            cand = None
        elif clase == "centro_redonda" and camara == "congreso" and prov:
            cand = t
            listas.setdefault(prov, {})[cand] = []
        elif camara == "congreso" and cand and clase.startswith("parrafo"):
            listas[prov][cand].append(t)
    return listas


def lineas_cita(t: str) -> list[str]:
    """Separa en líneas el texto entre comillas de una corrección."""
    t = t.strip().strip("«»").strip()
    partes = re.split(r"\s*(?=\b\d+\.\s)|\s*(?=Suplentes?:)|\s*(?=Titular:)", t)
    return [p.strip() for p in partes if p.strip()]


def corregir(listas: dict, xml: str, id_: str):
    prov = camara = cand = None
    ps = parrafos(xml)
    i = 0
    while i < len(ps):
        clase, t = ps[i]
        tu = t.upper()
        if tu.startswith("JUNTA ELECTORAL"):
            prov, camara, cand = provincia(t), None, None
        elif tu in ("CONGRESO DE LOS DIPUTADOS", "SENADO"):
            camara, cand = ("congreso" if tu.startswith("CONGRESO") else "senado"), None
        elif tu.startswith("EN LA CANDIDATURA"):
            resto = t.split(":", 1)[1].strip() if ":" in t else ""
            if not resto and not ps[i + 1][1].upper().startswith("DONDE DICE"):
                i += 1
                resto = ps[i][1]
            cand = resto or None  # sin nombre: se corrige el nombre mismo
        elif tu.startswith("DONDE DICE") and camara == "congreso":
            dice, debe = [], []
            i += 1
            while i < len(ps) and not ps[i][1].upper().startswith("DEBE DECIR"):
                dice.append(ps[i][1])
                i += 1
            i += 1
            while i < len(ps) and not re.match(
                r"(JUNTA ELECTORAL|SENADO$|CONGRESO DE LOS|EN LA CANDIDATURA|DONDE DICE|EN LA P[AÁ]GINA)",
                ps[i][1].upper(),
            ):
                debe.append(ps[i][1])
                i += 1
            aplicar(listas, prov, cand, lineas_cita(" ".join(dice)),
                    lineas_cita(" ".join(debe)), id_)
            continue
        i += 1


def clave(linea: str) -> str:
    """Línea sin las siglas del final ni el punto, para comparar."""
    return norm(re.sub(r"\s*\([^()a-z]*\)\s*\.?$|\.$", "", linea))


def aplicar(listas, prov, cand, dice, debe, id_):
    if cand is None:  # corrección del nombre de la candidatura
        viejo = next((c for c in listas.get(prov, {}) if norm(c) == norm(dice[0])), None)
        if viejo is None or len(dice) != 1 or len(debe) != 1:
            raise SystemExit(f"{id_}: no encuentro la candidatura {dice!r} en {prov}")
        listas[prov] = {(debe[0] if k == viejo else k): v for k, v in listas[prov].items()}
        return
    real = next((c for c in listas.get(prov, {}) if norm(c) == norm(cand)), None)
    if real is None:
        raise SystemExit(f"{id_}: no encuentro la candidatura {cand!r} en {prov}")
    cand = real
    ls = listas[prov][cand]
    # Si lo corregido es una línea suelta, se busca por su número.
    for k in range(len(ls) - len(dice) + 1):
        if [clave(x) for x in ls[k:k + len(dice)]] == [clave(x) for x in dice]:
            listas[prov][cand] = ls[:k] + debe + ls[k + len(dice):]
            return
    # Ya corregido por una corrección anterior del mismo texto.
    for k in range(len(ls) - len(debe) + 1):
        if [clave(x) for x in ls[k:k + len(debe)]] == [clave(x) for x in debe]:
            return
    raise SystemExit(f"{id_}: la corrección no encaja en {prov} / {cand}: {dice}")


def separar(lineas: list[str]) -> tuple[list[str], list[str]]:
    tit, sup, actual = [], [], None
    actual = tit
    for l in lineas:
        if l.lower().startswith("suplente"):
            actual = sup
            continue
        if l.lower().startswith("titular"):
            actual = tit
            continue
        m = re.match(r"(\d+)\.\s*(.+?)\.?$", l)
        if not m:
            raise SystemExit(f"Línea que no entiendo: {l!r}")
        if int(m.group(1)) != len(actual) + 1:
            raise SystemExit(f"Orden roto en la lista: {l!r}")
        actual.append(re.sub(r"\s*\([^()a-z]*\)$", "", m.group(2).strip()))
    return tit, sup


def partido_de(cabecera: str, resultados: list) -> str | None:
    """Casa la candidatura del BOE con el partido de los resultados.

    Compara las siglas (y el nombre) sin tildes, espacios ni signos, primero
    con las siglas de los resultados de esa provincia y luego con la tabla
    SIGLAS de convertir_resultados.py.
    """
    def compacto(x):
        return re.sub(r"[^a-z0-9]", "", norm(x))

    nombre = re.sub(r"^\d+\.\s*", "", cabecera)
    grupos = re.findall(r"\(([^()]+)\)", nombre)
    sin_par = re.sub(r"\s*\([^()]*\)", "", nombre).strip()
    claves = [compacto(g) for g in grupos] + [compacto(sin_par), compacto(nombre)]
    por_siglas = {compacto(r["nombre"]): r["partido"] for r in resultados}
    for c in claves:
        if c in por_siglas:
            return por_siglas[c]
    sig = {compacto(k): v for k, v in SIGLAS.items()}
    en_prov = {r["partido"] for r in resultados}
    for c in claves:
        if sig.get(c) in en_prov:
            return sig[c]
    return None


def main():
    indice = json.loads((BRUTO / "indice.json").read_text(encoding="utf-8"))
    base = [x for x in indice if not CORRECCION.search(x["titulo"])
            and "candidaturas proclamadas" in x["titulo"].lower()]
    if len(base) != 1:
        raise SystemExit(f"Esperaba una proclamación de candidaturas y hay {len(base)}")
    listas = leer_listas((BRUTO / f"{base[0]['id']}.xml").read_text(encoding="utf-8"))
    correcciones = [x for x in indice if CORRECCION.search(x["titulo"])
                    and "candidaturas" in x["titulo"].lower()]
    for c in correcciones:
        corregir(listas, (BRUTO / f"{c['id']}.xml").read_text(encoding="utf-8"), c["id"])

    elec = json.loads((RAIZ / "data/elecciones.json").read_text(encoding="utf-8"))
    gen = next(e for e in elec["elecciones"] if e["id"] == "2026-generales")
    res = {p["id"]: p for p in gen["provincias"]}
    if set(listas) != set(res):
        raise SystemExit(f"Provincias distintas: {set(res) ^ set(listas)}")
    salida = {}
    for prov in sorted(listas):
        cands = []
        for cab, lineas in listas[prov].items():
            if [clave(x) for x in lineas] == ["no proclamada"]:
                continue
            tit, sup = separar(lineas)
            pid = partido_de(cab, res[prov]["resultados"])
            cands.append({
                "candidatura": re.sub(r"^\d+\.\s*", "", cab),
                "partido": pid,
                "titulares": tit,
                "suplentes": sup,
            })
        for r in res[prov]["resultados"]:
            if r["escanos"] > 0:
                c = [x for x in cands if x["partido"] == r["partido"]]
                if len(c) != 1:
                    raise SystemExit(f"{prov}: {r['nombre']} tiene escaño y no lo encuentro "
                                     f"en las listas ({len(c)} coincidencias)")
                if len(c[0]["titulares"]) < r["escanos"]:
                    raise SystemExit(f"{prov}: {r['nombre']} tiene más escaños que candidatos")
        salida[prov] = cands

    fuentes = [{"nombre": f"BOE: {x['titulo'].rstrip('.')} ({x['fecha']})",
                "url": x["url"], "tipo": "oficial"} for x in base + correcciones]
    (RAIZ / "data/candidaturas.json").write_text(json.dumps({
        "eleccion": "2026-generales",
        "nota": "Listas al Congreso proclamadas por las Juntas Electorales "
                "Provinciales y publicadas en el BOE, con sus correcciones. "
                "Las listas son cerradas: entran los primeros de cada lista "
                "según los escaños de su partido.",
        "fuentes": fuentes,
        "provincias": salida,
    }, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    n = sum(len(v) for v in salida.values())
    print(f"{len(salida)} provincias, {n} candidaturas, "
          f"{len(correcciones)} correcciones aplicadas")


if __name__ == "__main__":
    main()
