"""Descarga del BOE el texto consolidado de la Constitución, sin IA.

Uso: python robot/recoger_constitucion.py

Deja:
- robot/bruto/constitucion.xml: la respuesta del BOE tal cual (para revisar).
- robot/constitucion/texto.json: cada bloque (preámbulo, títulos,
  capítulos, artículos, disposiciones) con todas sus versiones: la original
  de 1978 y, si se ha reformado, cada reforma con su fecha y su norma.
- robot/constitucion/reformas.json: el título oficial de cada norma que ha
  cambiado la Constitución (lo pide al BOE, no se escribe a mano).

Fuente única: la API de datos abiertos del BOE (legislación consolidada).
Es gratis: lo ejecuta GitHub Actions, porque boe.es no se ve desde la nube.
"""

import json
import re
import sys
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
ID = "BOE-A-1978-31229"
API = "https://www.boe.es/datosabiertos/api/legislacion-consolidada/id/{}/{}"
DIR = RAIZ / "robot" / "constitucion"


def descargar(url: str) -> bytes:
    req = urllib.request.Request(
        url,
        headers={"Accept": "application/xml", "User-Agent": "Bitacora-robot/1.0"},
    )
    with urllib.request.urlopen(req, timeout=90) as r:
        return r.read()


def limpio(s: str) -> str:
    return re.sub(r"\s+", " ", s or "").strip()


def fecha(s: str) -> str:
    """20240217 -> 2024-02-17."""
    s = (s or "").strip()
    return f"{s[:4]}-{s[4:6]}-{s[6:8]}" if re.fullmatch(r"\d{8}", s) else s


def parrafos(version: ET.Element):
    for el in version:
        texto = limpio("".join(el.itertext()))
        if texto:
            yield {"clase": el.get("class", el.tag), "texto": texto}


def main():
    xml = descargar(API.format(ID, "texto"))
    (RAIZ / "robot" / "bruto").mkdir(parents=True, exist_ok=True)
    (RAIZ / "robot" / "bruto" / "constitucion.xml").write_bytes(xml)
    raiz = ET.fromstring(xml)
    estado = raiz.find("status/code")
    if estado is not None and estado.text != "200":
        sys.exit(f"El BOE ha respondido {estado.text}")

    bloques = []
    normas = set()
    for b in raiz.iter("bloque"):
        versiones = []
        for v in b.findall("version"):
            norma = v.get("id_norma", "")
            if norma and norma != ID:
                normas.add(norma)
            versiones.append(
                {
                    "norma": norma,
                    "publicada": fecha(v.get("fecha_publicacion", "")),
                    "vigente": fecha(v.get("fecha_vigencia", "")),
                    "parrafos": list(parrafos(v)),
                }
            )
        bloques.append(
            {
                "id": b.get("id", ""),
                "tipo": b.get("tipo", ""),
                "titulo": limpio(b.get("titulo", "")),
                "versiones": versiones,
            }
        )
    if len(bloques) < 150:
        sys.exit(f"Solo hay {len(bloques)} bloques: algo no ha ido bien.")

    reformas = {}
    for n in sorted(normas):
        try:
            meta = ET.fromstring(descargar(API.format(n, "metadatos")))
            reformas[n] = {
                "titulo": limpio(meta.findtext(".//titulo", "")),
                "publicada": fecha(meta.findtext(".//fecha_publicacion", "")),
                "diario": limpio(meta.findtext(".//diario_numero", "")),
                "url": limpio(meta.findtext(".//url_eli", ""))
                or f"https://www.boe.es/buscar/doc.php?id={n}",
            }
        except Exception as e:  # Si falla, se queda el enlace al BOE.
            print(f"Sin metadatos de {n}: {e}")
            reformas[n] = {"url": f"https://www.boe.es/buscar/doc.php?id={n}"}

    DIR.mkdir(parents=True, exist_ok=True)

    def guardar(nombre, datos):
        (DIR / nombre).write_text(
            json.dumps(datos, ensure_ascii=False, indent=1) + "\n", encoding="utf-8"
        )

    guardar("texto.json", {"id": ID, "fuente": "BOE", "bloques": bloques})
    guardar("reformas.json", reformas)
    print(f"{len(bloques)} bloques y {len(reformas)} reformas guardados.")


if __name__ == "__main__":
    main()
