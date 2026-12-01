"""Descarga del BOE las listas de candidatos de las generales y los electos.

Uso: python robot/recoger_candidaturas.py [DESDE [HASTA]]   (AAAA-MM-DD)

Busca en los sumarios del BOE, día a día, las disposiciones sobre
candidaturas proclamadas (y sus correcciones) y sobre diputados y senadores
electos, y guarda cada una tal cual en robot/bruto/candidaturas/<id>.xml, con
un índice en robot/bruto/candidaturas/indice.json. No usa IA ni nada de pago:
lo ejecuta GitHub Actions, porque boe.es no se ve desde la nube de Claude.
Sin fechas, mira solo el BOE de hoy (para la pasada diaria).
"""

import datetime as dt
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from recoger_boe import API, RAIZ, descargar, items  # noqa: E402

DESTINO = RAIZ / "robot" / "bruto" / "candidaturas"
BUSCA = re.compile(
    r"candidatur\w* proclamad|proclamaci[oó]n de (diputad|senador|electos|candidat)"
    r"|diputados y senadores electos|diputados electos|senadores electos",
    re.I,
)


def main():
    hoy = dt.datetime.now(dt.timezone(dt.timedelta(hours=1))).date()
    desde = dt.date.fromisoformat(sys.argv[1]) if len(sys.argv) > 1 else hoy
    hasta = dt.date.fromisoformat(sys.argv[2]) if len(sys.argv) > 2 else hoy
    DESTINO.mkdir(parents=True, exist_ok=True)
    indice_f = DESTINO / "indice.json"
    indice = json.loads(indice_f.read_text(encoding="utf-8")) if indice_f.exists() else []
    vistos = {x["id"] for x in indice}
    dia = desde
    while dia <= hasta:
        try:
            datos = json.loads(descargar(API.format(dia.strftime("%Y%m%d")), True))
        except Exception as e:  # Domingos y festivos no hay BOE.
            print(f"{dia}: sin sumario ({e})")
            dia += dt.timedelta(days=1)
            continue
        sumario = datos.get("data", {}).get("sumario", {})
        for it in items(sumario):
            if not it["id"] or it["id"] in vistos or not BUSCA.search(it["titulo"]):
                continue
            try:
                (DESTINO / f"{it['id']}.xml").write_bytes(descargar(it["xml"]))
            except Exception as e:
                print(f"No se pudo descargar {it['id']}: {e}")
                continue
            indice.append({"id": it["id"], "fecha": dia.isoformat(), "titulo": it["titulo"],
                           "departamento": it["departamento"], "url": it["url"], "pdf": it["pdf"]})
            vistos.add(it["id"])
            print(f"{dia}: {it['id']} {it['titulo'][:120]}")
        dia += dt.timedelta(days=1)
    indice.sort(key=lambda x: (x["fecha"], x["id"]))
    indice_f.write_text(json.dumps(indice, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"{len(indice)} disposiciones en el índice")


if __name__ == "__main__":
    main()
