"""Monta data/constitucion.json, el fichero que lee la app.

Uso: python robot/montar_constitucion.py

Junta dos cosas:
- robot/constitucion/texto.json: el texto oficial del BOE con todas sus
  versiones (lo descarga recoger_constitucion.py, sin tocarlo a mano).
- robot/constitucion/explicaciones.json: las explicaciones en lenguaje llano,
  los nombres sencillos de cada parte y cómo fue cada reforma.

Las fechas y el texto salen siempre del BOE. Si un artículo cambia en el BOE
y su explicación se escribió para el texto anterior, se marca «pendiente» y
la app avisa de que la explicación se está revisando, en vez de mostrar una
explicación que ya no corresponde.
"""

import hashlib
import json
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
DIR = RAIZ / "robot" / "constitucion"
ID = "BOE-A-1978-31229"
URL_TEXTO = f"https://www.boe.es/buscar/act.php?id={ID}"


def cuerpo(version):
    return [
        p["texto"]
        for p in version["parrafos"]
        if p["clase"] not in ("blockquote", "articulo")
    ]


def nota(version):
    return " ".join(
        p["texto"] for p in version["parrafos"] if p["clase"] == "blockquote"
    )


def huella(version):
    t = " ".join(
        p["texto"] for p in version["parrafos"] if p["clase"] != "blockquote"
    )
    return hashlib.sha1(t.encode()).hexdigest()[:12]


def nombre_reforma(norma, versiones):
    """«Reforma de 15 de febrero de 2024», sacado de la nota del BOE."""
    for v in versiones:
        m = re.search(r"Reforma de (\d+ de \w+ de \d{4})", nota(v))
        if m and norma in nota(v):
            return f"Reforma de {m.group(1)}"
    return "Reforma"


def main():
    texto = json.loads((DIR / "texto.json").read_text(encoding="utf-8"))
    exp = json.loads((DIR / "explicaciones.json").read_text(encoding="utf-8"))
    nombres = exp["partes"]

    partes, articulos, reformas = [], [], {}
    parte = capitulo = seccion = None
    pendientes = []

    def nueva_parte(pid, oficial):
        corto, resumen = nombres.get(pid, [oficial, ""])
        p = {
            "id": pid,
            "nombre": corto,
            "oficial": oficial,
            "resumen": resumen,
            "articulos": [],
        }
        partes.append(p)
        return p

    for b in texto["bloques"]:
        vs = b["versiones"]
        if not vs:
            continue
        ultima = vs[-1]
        if b["tipo"] == "preambulo":
            parte = nueva_parte("preambulo", "Preámbulo")
        elif b["tipo"] == "encabezado":
            textos = [p["texto"] for p in ultima["parrafos"]]
            if b["titulo"].startswith("TÍTULO"):
                oficial = " · ".join(textos).replace("TÍTULO", "Título")
                oficial = oficial.replace("PRELIMINAR", "preliminar")
                parte = nueva_parte(b["id"], oficial)
                capitulo = seccion = None
            elif b["titulo"].startswith("CAPÍTULO"):
                capitulo = textos[-1]
                seccion = None
            elif b["titulo"].startswith("SECCIÓN"):
                seccion = textos[-1]
            continue
        elif b["tipo"] == "precepto" and not b["id"].startswith("a"):
            if parte is None or parte["id"] != "disposiciones":
                parte = nueva_parte(
                    "disposiciones",
                    "Disposiciones adicionales, transitorias, derogatoria y final",
                )
                capitulo = seccion = None
        elif b["tipo"] != "precepto":
            continue

        e = exp["bloques"].get(b["id"])
        if e is None:
            sys.exit(f"Falta la explicación de {b['id']}: añádela en explicaciones.json")
        pendiente = e["explica"] != huella(ultima)
        if pendiente:
            pendientes.append(b["id"])

        historia = []
        for v in vs[1:]:
            n = v["norma"]
            reformas.setdefault(
                n,
                {
                    "norma": n,
                    "nombre": nombre_reforma(n, vs),
                    "publicada": v["publicada"],
                    "url": f"https://www.boe.es/buscar/doc.php?id={n}",
                    "articulos": [],
                    **exp["reformas"].get(n, {}),
                },
            )["articulos"].append(b["id"])
        for i, v in enumerate(vs):
            historia.append(
                {
                    "norma": v["norma"],
                    "fecha": v["publicada"],
                    "texto": cuerpo(v),
                }
            )

        titulo = b["titulo"] or "Preámbulo"
        art = {
            "id": b["id"],
            "titulo": titulo,
            "parte": parte["id"],
            "ruta": [x for x in (capitulo, seccion) if x],
            "resumen": e["resumen"],
            "explicacion": e["explicacion"],
            "palabras": e["palabras"],
            "texto": cuerpo(ultima),
            "nota": nota(ultima) if len(vs) > 1 else "",
            "versiones": historia if len(vs) > 1 else [],
            "pendiente": pendiente,
            "url": f"{URL_TEXTO}#{b['id']}",
        }
        articulos.append(art)
        parte["articulos"].append(b["id"])

    datos = {
        "fuente": {"nombre": "BOE, texto consolidado de la Constitución", "url": URL_TEXTO},
        "partes": partes,
        "reformas": sorted(reformas.values(), key=lambda r: r["publicada"]),
        "articulos": articulos,
    }
    (RAIZ / "data" / "constitucion.json").write_text(
        json.dumps(datos, ensure_ascii=False, indent=1) + "\n", encoding="utf-8"
    )
    print(
        f"{len(articulos)} artículos, {len(partes)} partes, "
        f"{len(reformas)} reformas. Pendientes de revisar: {pendientes or 'ninguno'}"
    )


if __name__ == "__main__":
    main()
