"""Descarga el sumario del BOE de un día y guarda lo importante, sin IA.

Uso: python robot/recoger_boe.py [AAAA-MM-DD]

Deja robot/bruto/AAAA-MM-DD.json con las disposiciones generales (sección I),
las del Tribunal Constitucional y los nombramientos y ceses de ministros y
altos cargos del Gobierno, con el comienzo de su texto. Es gratis: lo ejecuta
GitHub Actions y no usa ningún servicio de pago.
"""

import datetime as dt
import json
import re
import sys
import urllib.request
from html import unescape
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
API = "https://www.boe.es/datosabiertos/api/boe/sumario/{}"
MAX_ITEMS = 40
MAX_TEXTO = 8000
CARGOS = re.compile(
    r"\b(Ministr[oa]|Vicepresident[ea]|President[ea] del Gobierno|"
    r"Secretari[oa] de Estado)\b"
)


def descargar(url: str, json_: bool = False) -> bytes:
    req = urllib.request.Request(
        url,
        headers={
            "Accept": "application/json" if json_ else "application/xml",
            "User-Agent": "Bitacora-robot/1.0",
        },
    )
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()


def lista(x):
    if x is None:
        return []
    return x if isinstance(x, list) else [x]


def texto_url(x) -> str:
    if isinstance(x, dict):
        return x.get("texto", "")
    return x or ""


def items(sumario: dict):
    """Recorre el sumario y devuelve cada disposición con su contexto."""
    for diario in lista(sumario.get("diario")):
        for sec in lista(diario.get("seccion")):
            for dep in lista(sec.get("departamento")):
                grupos = lista(dep.get("epigrafe")) + [dep]
                for grupo in grupos:
                    for it in lista(grupo.get("item")):
                        yield {
                            "id": it.get("identificador", ""),
                            "seccion": sec.get("codigo", ""),
                            "nombreSeccion": sec.get("nombre", ""),
                            "departamento": dep.get("nombre", ""),
                            "epigrafe": grupo.get("nombre", "")
                            if grupo is not dep
                            else "",
                            "titulo": it.get("titulo", ""),
                            "url": texto_url(it.get("url_html")),
                            "pdf": texto_url(it.get("url_pdf")),
                            "xml": texto_url(it.get("url_xml")),
                        }


def interesa(it: dict) -> bool:
    if it["seccion"] in ("1", "T"):
        return True
    if it["seccion"].startswith("2"):
        return bool(CARGOS.search(it["titulo"]))
    return False


def limpiar(xml: bytes) -> str:
    s = xml.decode("utf-8", "replace")
    m = re.search(r"<texto>(.*)</texto>", s, re.S)
    s = m.group(1) if m else s
    s = re.sub(r"<[^>]+>", " ", s)
    return re.sub(r"\s+", " ", unescape(s)).strip()[:MAX_TEXTO]


def main():
    dia = dt.date.fromisoformat(sys.argv[1]) if len(sys.argv) > 1 else dt.date.today()
    destino = RAIZ / "robot" / "bruto" / f"{dia.isoformat()}.json"
    try:
        datos = json.loads(descargar(API.format(dia.strftime("%Y%m%d")), True))
    except Exception as e:  # Domingos y festivos no hay BOE.
        print(f"Sin sumario del BOE para {dia}: {e}")
        return
    sumario = datos.get("data", {}).get("sumario", {})
    elegidos = [it for it in items(sumario) if it["id"] and interesa(it)]
    for it in elegidos[:MAX_ITEMS]:
        if it["xml"]:
            try:
                it["texto"] = limpiar(descargar(it["xml"]))
            except Exception as e:
                it["texto"] = ""
                print(f"No se pudo leer {it['id']}: {e}")
    destino.parent.mkdir(parents=True, exist_ok=True)
    destino.write_text(
        json.dumps(
            {"fecha": dia.isoformat(), "fuente": "BOE", "items": elegidos[:MAX_ITEMS]},
            ensure_ascii=False,
            indent=1,
        )
        + "\n",
        encoding="utf-8",
    )
    print(f"{len(elegidos)} disposiciones guardadas en {destino.relative_to(RAIZ)}")


if __name__ == "__main__":
    main()
