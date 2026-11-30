"""Convierte los resultados del Ministerio del Interior al formato de la app.

Entrada: el JSON que se saca con la descarga desde el PC de Javi (la web
oficial no se ve desde fuera de España). Salida: data/elecciones.json.

Uso: python robot/convertir_resultados.py ENTRADA.json [provisional|definitivo]
"""

import json
import sys
import unicodedata
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent

# Siglas con las que se presentó cada candidatura en cada provincia → id de
# data/congreso.json.
SIGLAS = {
    "PP": "pp", "PSOE": "psoe", "PSC": "psoe", "PSE-EE (PSOE)": "psoe",
    "PSIB-PSOE": "psoe", "PSN-PSOE": "psoe", "PSdeG-PSOE": "psoe",
    "VOX": "vox", "ERC": "erc", "FA": "fa", "CHA-IU-MS-FRENTE AMPLIO": "fa",
    "COMUNS-FRONT AMPLI": "fa", "ARAMÉS-EU-MS": "fa",
    "FRENTE AMPLIO - FRONTE AMPLA": "fa", "FRENTE AMPLIO-FRONTE AMPLA": "fa",
    "FRENTE AMPLIO-FRONTE ZABALA": "fa",
    "EH BILDU": "bildu", "EH Bildu": "bildu", "JxCat": "junts",
    "ADELANTE ANDALUCÍA": "adelante", "COMPROMIS-EUPV-PODEM-ERPV": "compromis",
    "BNG": "bng", "B.N.G.": "bng", "EAJ-PNV": "pnv",
    "1.ºCAN-CCa": "cc", "CCa-1ºCAN": "cc", "UPN-PP": "upn", "SALF": "salf",
    "PODEMOS": "podemos", "PAZ,CASA Y TRABAJO": "podemos",
    "FO": "fo", "FRENTE OBRERO": "fo", "PACMA": "pacma",
    "NC-BC, PODEMOS, IU, SUMAR": "upc", "ALHORA": "alhora", "D21": "d21",
    "PCTE": "pcte", "PCTC": "pcte", "PCTG": "pcte", "ELAK/PCTE": "pcte",
    "PCTE/ELAK": "pcte", "MUNDO+JUSTO": "mundojusto",
    "ESCAÑOS EN BLANCO": "escanosenblanco", "FE de las JONS": "fe",
    "D.R.G": "drg", "TERUEL EXISTE": "teruel", "IE": "iustitia",
    "GBAI": "geroabai", "NEX": "nex", "SY": "soriaya", "PREPAL": "prepal",
    "VLC": "vlc", "PARTIDO AUTÓNOMOS": "autonomos", "PH": "humanista",
    "AGENDA VALENCIANA": "agendavalenciana", "LIB": "lib", "3e": "3e",
    "29": "29", "FIA": "fia", "F.I.A.": "fia", "PCPC": "pcpc",
    "P. ALANTRE": "alantre", "RRB": "rrb", "PANCAL-URCI": "pancal",
    "EGUZKILORE": "eguzkilore", "PUEDE": "puede", "CNV": "cnv",
    "PFAC": "pfac", "P.D.S.J.E.": "pdsje",
}

# Código INE de provincia → id de lib/territorios.dart.
INE = {
    "01": "alava", "02": "albacete", "03": "alicante", "04": "almeria",
    "05": "avila", "06": "badajoz", "07": "baleares", "08": "barcelona",
    "09": "burgos", "10": "caceres", "11": "cadiz", "12": "castellon",
    "13": "ciudad-real", "14": "cordoba", "15": "a-coruna", "16": "cuenca",
    "17": "girona", "18": "granada", "19": "guadalajara", "20": "gipuzkoa",
    "21": "huelva", "22": "huesca", "23": "jaen", "24": "leon", "25": "lleida",
    "26": "la-rioja", "27": "lugo", "28": "madrid", "29": "malaga",
    "30": "murcia", "31": "navarra", "32": "ourense", "33": "asturias",
    "34": "palencia", "35": "las-palmas", "36": "pontevedra",
    "37": "salamanca", "38": "santa-cruz-de-tenerife", "39": "cantabria",
    "40": "segovia", "41": "sevilla", "42": "soria", "43": "tarragona",
    "44": "teruel", "45": "toledo", "46": "valencia", "47": "valladolid",
    "48": "bizkaia", "49": "zamora", "50": "zaragoza", "51": "ceuta",
    "52": "melilla",
}


def main():
    entrada = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    estado = sys.argv[2] if len(sys.argv) > 2 else "provisional"
    ids = {p["id"] for p in json.loads(
        (RAIZ / "data/congreso.json").read_text(encoding="utf-8"))["partidos"]}
    provincias = []
    for p in entrada["provincias"]:
        res = []
        for r in p["resultados"]:
            pid = SIGLAS.get(r["siglas"])
            if pid is None or pid not in ids:
                raise SystemExit(f"Siglas sin partido: {r['siglas']!r} en {p['nombre']}")
            res.append({"partido": pid, "nombre": r["siglas"], "votos": r["votos"],
                        "voto": r["porcentaje"], "escanos": r["escanos"]})
        validos = p["votantes"] - p["nulos"]
        provincias.append({
            "id": INE[p["codigo"]], "escanos": p["escanos"],
            "escrutado": p["escrutado"], "participacion": p["participacion"],
            "votosValidos": validos, "resultados": res,
        })
    assert len(provincias) == 52
    assert sum(p["escanos"] for p in provincias) == 350
    for p in provincias:
        assert sum(r["escanos"] for r in p["resultados"]) == p["escanos"], p["id"]
    salida = {"elecciones": [{
        "id": "2026-generales",
        "titulo": "Elecciones generales del 29 de noviembre de 2026",
        "fecha": "2026-11-29",
        "tipo": "generales",
        "estado": estado,
        "nota": ("Recuento provisional de la noche electoral (Ministerio del "
                 "Interior). Los resultados oficiales son los que publique la "
                 "Junta Electoral Central en el BOE.") if estado == "provisional"
        else "Resultados oficiales publicados en el BOE.",
        "fuentes": [{"nombre": "Ministerio del Interior: resultados provisionales",
                     "url": "https://resultados.29neleccionesgenerales.es/",
                     "tipo": "oficial"}],
        "provincias": provincias,
    }]}
    (RAIZ / "data/elecciones.json").write_text(
        json.dumps(salida, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print("data/elecciones.json: 52 provincias, 350 escaños.")


if __name__ == "__main__":
    main()
