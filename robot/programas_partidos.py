"""Cómo se ha pasado cada programa a data/programas/. Necesita los textos
sacados del PDF (pdftotext) en una carpeta: python robot/programas_partidos.py CARPETA

  ID.txt          pdftotext -layout -enc UTF-8 ID.pdf ID.txt
  salf.bbox.html  pdftotext -bbox-layout -enc UTF-8 salf.pdf salf.bbox.html
"""

import json
import re
import sys
from pathlib import Path

from programas import RAIZ, capitalizar, guardar, numeradas, salf

D = Path(sys.argv[1])


def leer(n):
    return (D / n).read_text(encoding="utf-8")


def pp():
    t0 = leer("pp.txt")
    i = t0.index("1.1 LA ADMINISTRACIÓN SERÁ\n")  # tras el índice
    ms = numeradas(
        t0[i:], r"^(\d\.\d{1,2} [A-ZÁÉÍÓÚÑ].*?)(?: - Pág\. \d+)?$",
        r"^(\d{1,3})\s+([A-ZÁÉÍÓÚÑ¿«\"].*)$",
        ignorar=r"^(Permanezca|atento a la|campaña para|conocer esta|nueva medida)\b",
        corte=r"^0[1-4] [A-ZÁÉÍÓÚ]")
    off = t0[:i].count("\f")
    for m in ms:
        m["pagina"] += off
        m["texto"] = re.sub(r"\s*\d+ ‘‘.*$", "", m["texto"])
        m["texto"] = re.sub(r"\s*EL CAMBIO NECESARIO EL PROGRAMA.*$", "", m["texto"])
        m["titulo"] = capitalizar(m["titulo"])
        a = re.match(r"^(\d\.\d+) (.*)$", m["apartado"])
        m["apartado"] = a.group(1) + " " + capitalizar(a.group(2))
    return guardar("pp", "Reconstrucción Nacional. El programa del cambio necesario para España",
                   "https://programaelectoralpp.com/programa-electoral.pdf",
                   "web oficial del PP", ms)


def vox():
    t0 = leer("vox.txt")
    i = t0.index("CEUTA Y MELILLA\n\n1. ")
    ms = numeradas(t0[i:], r"^([A-ZÁÉÍÓÚÑ][A-ZÁÉÍÓÚÑ ,Y]{3,60}\.?)$", r"^(\d{1,3})\.\s+(.*)$",
                   ignorar=r"^ES SENTIDO COMÚN$", titulo_mayus=False)
    off = t0[:i].count("\f")
    for m in ms:
        m["pagina"] += off
        m["apartado"] = capitalizar(m["apartado"])
        if "\n• " in m["texto"]:
            cabeza, resto = m["texto"].split("\n• ", 1)
            if len(cabeza) <= 160:
                m["titulo"], m["texto"] = cabeza, "• " + resto
    return guardar("vox", "Programa electoral. 29 de noviembre de 2026. Es sentido común",
                   "https://www.voxespana.es/wp-content/uploads/2026/11/Programa-completo-A5-1.pdf",
                   "web oficial de Vox", ms)


def salf_():
    ms = salf(leer("salf.bbox.html"))
    for m in ms:
        m["texto"] = re.sub(r"\s*SE ACABÓ LA FIESTA S E ACA.*$", "", m["texto"])
    return guardar("salf", "Contrato electoral simplificado. Generales 2026",
                   "https://www.seacabolafiesta.com/SALF_Contrato_Electoral_29N.pdf",
                   "web oficial de SALF, copia de Internet Archive del 19-11-2026", ms)


if __name__ == "__main__":
    hechos = {f.__name__.rstrip("_"): f() for f in (pp, vox, salf_)}
    ruta = RAIZ / "data" / "promesas.json"
    prom = json.loads(ruta.read_text(encoding="utf-8"))
    for pid, d in hechos.items():
        ms = d["medidas"]
        fila = next((p for p in prom["partidos"] if p["id"] == pid), None)
        if fila is None:
            fila = {"id": pid, "promesas": []}
            prom["partidos"].append(fila)
        fila["programa"] = {
            "titulo": d["titulo"], "medidas": len(ms),
            "verde": sum(m["estado"] == "verde" for m in ms),
            "amarillo": sum(m["estado"] == "amarillo" for m in ms),
        }
        print(pid, len(ms))
    ruta.write_text(json.dumps(prom, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
