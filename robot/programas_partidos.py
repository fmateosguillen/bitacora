"""Cómo se ha pasado cada programa a data/programas/. Necesita los textos
sacados del PDF (pdftotext) en una carpeta: python robot/programas_partidos.py CARPETA

  ID.txt          pdftotext -layout -enc UTF-8 ID.pdf ID.txt
  ID.bbox.html    pdftotext -bbox-layout -enc UTF-8 ID.pdf ID.bbox.html
                  (salf, junts y adelante, que van a dos columnas o en fichas)

Los PDF son los de la web oficial de cada partido (enlace en cada programa).
"""

import json
import re
import sys
from pathlib import Path

from programas import (RAIZ, adelante, capitalizar, guardar, junts, numeradas, por_bloques,
                       por_sangria, por_vinetas, salf)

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
        # Entradilla del capítulo siguiente mezclada al final (pp-106, pp-110)
        m["texto"] = re.sub(r"\s+(Reconstruiremos|Fortaleceremos) Una (sociedad|comunidad) .*$", "",
                            m["texto"])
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


def psoe():
    ms = por_bloques(leer("psoe.txt"))
    return guardar("psoe", "La fuerza de seguir avanzando. Programa elecciones generales 2026",
                   "https://www.psoe.es/media-content/2026/11/PROGRAMAPSOE29N26.pdf",
                   "web oficial del PSOE, copia de Internet Archive del 28-11-2026", ms)


def podemos():
    ms = por_bloques(leer("podemos.txt"), ignorar=r"^PROGRAMA ELECTORAL$",
                     patron_titular=r"^[A-ZÁÉÍÓÚÑ][A-ZÁÉÍÓÚÑ ,.]{8,}$")
    return guardar("podemos", "Así de básico: Paz, casa y trabajo",
                   "https://podemos.info/wp-content/uploads/2026/11/"
                   "29N-programa-Podemos.-Paz-casa-y-trabajo.pdf",
                   "web oficial de Podemos", ms)


def erc():
    ms = por_bloques(leer("erc.txt"), ignorar=r"Eleccions al Congrés 2026",
                     patron_titular=r"^[A-L]\. [A-ZÀ-Ú]")
    return guardar("erc", "Pel país. Per la gent. Pel futur. Programa electoral 2026",
                   "https://www.esquerrarepublicana.cat/documents/e2026-programa.pdf",
                   "web oficial de ERC, en catalán", ms)


def cc():
    ms = por_bloques(leer("cc.txt"), ignorar=r"^(29 DE NOVIEMBRE DE 2026|DEFIENDE CANARIAS)$",
                     patron_titular=r"^\d{1,2}\s+(DEFENDER|DECIDIR)")
    for m in ms:
        if m["apartado"].startswith("Decidir y exigir"):
            m["apartado"] = "Defender nuestra capacidad para decidir y exigir resultados"
    return guardar("cc", "Defiende Canarias. Bases del programa electoral",
                   "https://coalicioncanaria.org/wp-content/uploads/2026/11/"
                   "CCA-26-Programa_Electoral-29NOV.pdf",
                   "web oficial de Coalición Canaria", ms)


def junts_():
    ms = junts(leer("junts.bbox.html"))
    return guardar("junts", "Catalunya al centre. Programa electoral 29N",
                   "https://www.tualcentre.cat/app/uploads/2026/11/PROGRAMA-ELECTORAL.pdf",
                   "web de campaña de Junts, en catalán", ms)


def compromis():
    ms = por_vinetas(leer("compromis.txt"), marca=r"^-\s+(.*)$",
                     patron_apartado=r"^[A-ZÀ-ÚÇ][A-ZÀ-ÚÇ ,'’·-]{3,}$")
    for m in ms:
        m["apartado"] = m["apartado"].replace("Unió europea", "Unió Europea")
    return guardar("compromis", "Programa Compromís-Front Valencià",
                   "https://frontvalencia.org/programa-compromis-front-valencia.pdf",
                   "web oficial de Compromís-Front Valencià, en valenciano", ms)


def bildu():
    ms = por_vinetas(leer("bildu.txt"), marca=r"^•\s+(.*)$", sub=r"^»\s+(.*)$",
                     patron_apartado=r"^\d+(?:\.\d+)+\.?\s+(\S.*)$")
    for m in ms:
        m["apartado"] = m["apartado"].replace("Lgtbiq+", "LGTBIQ+")
    return guardar("bildu", "Programa. Garantía y derechos",
                   "https://ehbildu.eus/media/dokumentuak/posibleegin-programa-cas.pdf",
                   "web oficial de EH Bildu", ms)


def fa():
    ms = por_vinetas(leer("fa.txt"), marca=r"^●\s+(.*)$", sub=r"^▶\s+(.*)$",
                     patron_apartado=r"^\d+\.\d+\.?\s+(\S.*)$",
                     ignorar=r"^PROGRAMA ELECTORAL FRENTE AMPLIO")
    return guardar("fa", "Programa Frente Amplio",
                   "https://frenteamplio.info/pdf/ProgramaFrenteAmplio.pdf",
                   "web oficial de Frente Amplio", ms)


def pnv():
    ms = por_vinetas(leer("pnv.txt"), marca=r"^\d{2}\s+(\S.*)$", desde="QUÉ PROPONEMOS",
                     patron_apartado=r"^(?!COMPROMISO|QUÉ PROPONEMOS|PROGRAMA ELECCIONES)"
                                     r"([A-ZÁÉÍÓÚÑ][A-ZÁÉÍÓÚÑ ,Y()-]{5,})$",
                     ignorar=r"^(Defendemos Euskadi|PROGRAMA ELECCIONES GENERALES 2026)")
    for m in ms:
        m["apartado"] = m["apartado"].replace("ertzaintza", "Ertzaintza")
    return guardar("pnv", "Programa elecciones generales 2026",
                   "https://www.eaj-pnv.eus/es/adjuntos-documentos/21765/pdf/programa-electoral-29n",
                   "web oficial del PNV", ms)


def bng():
    ms = por_sangria(leer("bng.txt"), desde="\n2.1 VIVENDA\n",
                     patron_apartado=r"^\d+\.(?:\d+\.?\s*([A-ZÁÉÍÓÚÑ].*)|\s+([A-ZÁÉÍÓÚÑ ,:]{4,}))$",
                     ignorar=r"A ECONOMÍA AO SE|·\s*\d+$|^[A-ZÁÉÍÓÚÑ ,:]{8,}$"
                             r"|^[a-z]\) [A-ZÁÉÍÓÚ][^.]{0,60}$")
    for m in ms:
        m["apartado"] = re.sub(r"\b(galiza|lgbt)\b", lambda x: {"galiza": "Galiza", "lgbt": "LGBT"}[x.group(1)],
                               m["apartado"].rstrip(":"))
    return guardar("bng", "Programa electoral 29N. Xerais 2026",
                   "https://www.bng.gal/media/bnggaliza/files/2026/11/03/"
                   "26_bng_xerais_documentos_programa_electoral.pdf",
                   "web oficial del BNG, en gallego", ms)


def _cola_adelante(texto):
    """Quita restos de maquetación (cabeceras de sección, «NUEVA», trozos de
    otras fichas) que el PDF deja pegados tras la frase «Porque…». Respeta
    las líneas «También en este programa…» de las fichas provinciales."""
    primera, _, resto = texto.partition("\n")
    i = primera.rfind("Porque ")
    j = primera.find(". ", i) if i >= 0 else -1
    if j >= 0:
        cola = primera[j + 2:]
        primera = primera[:j + 1]
        k = cola.find("También en este programa")
        if k >= 0 and not resto:
            resto = cola[k:]
    if resto and not resto.startswith("También en este programa"):
        resto = ""
    return primera + ("\n" + resto if resto else "")


def adelante_():
    ms = adelante(leer("adelante.bbox.html"))
    for m in ms:
        m["texto"] = _cola_adelante(m["texto"])
    return guardar("adelante", "Un programa para frenar a las derechas. Elecciones generales 2026",
                   "https://programa.adelanteandalucia.org/programa-29n-adelante-andalucia.pdf",
                   "web oficial de Adelante Andalucía", ms)


TODOS = (pp, vox, salf_, psoe, podemos, erc, cc, junts_, compromis, bildu, fa, pnv, bng,
         adelante_)

if __name__ == "__main__":
    elegidos = sys.argv[2:]
    hechos = {f.__name__.rstrip("_"): f() for f in TODOS
              if not elegidos or f.__name__.rstrip("_") in elegidos}
    # Resúmenes en lenguaje llano y palabras clave (robot/claro/ID.json)
    for pid, d in hechos.items():
        claro = RAIZ / "robot" / "claro" / f"{pid}.json"
        if claro.exists():
            c = json.loads(claro.read_text(encoding="utf-8"))
            for m in d["medidas"]:
                m.update(c.get(m["id"], {}))
            (RAIZ / "data" / "programas" / f"{pid}.json").write_text(
                json.dumps(d, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    ruta = RAIZ / "data" / "promesas.json"
    prom = json.loads(ruta.read_text(encoding="utf-8"))
    for pid, d in hechos.items():
        ms = d["medidas"]
        fila = next((p for p in prom["partidos"] if p["id"] == pid), None)
        if fila is None:
            fila = {"id": pid, "promesas": []}
            prom["partidos"].append(fila)
        fila.pop("nota", None)
        fila["programa"] = {
            "titulo": d["titulo"], "medidas": len(ms),
            "verde": sum(m["estado"] == "verde" for m in ms),
            "amarillo": sum(m["estado"] == "amarillo" for m in ms),
        }
        print(pid, len(ms))
    ruta.write_text(json.dumps(prom, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
