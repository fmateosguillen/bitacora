"""Pasa a data/programas/ID.json el texto de un programa electoral.

Copia cada medida tal cual (solo se unen las palabras cortadas a final de
línea y se quitan números de página). Uso:
  python robot/programas.py ID texto.txt "Título" URL "Fuente"
"""

import json
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
MAY = "A-ZÁÉÍÓÚÑÜ"


def limpiar(t: str) -> str:
    t = t.replace("­", "").replace("‐", "-")
    t = re.sub(r"(\w)-\s*\n\s*(\w)", r"\1\2", t)  # palabras partidas
    t = re.sub(r"\s+", " ", t)
    t = re.sub(r"\s*•\s*", "\n• ", t)  # viñetas, cada una en su línea
    return t.strip()


def frase_mayus(s: str):
    """Separa el título en mayúsculas del texto: «TÍTULO. Texto»."""
    m = re.match(rf"^([{MAY}0-9«¿¡\"][{MAY}0-9 ,;:%€«»+\"'()/·.¿?¡!-]+?[.:?!])\s*(?=[{MAY}¿«\"]?[a-záéíóúñü])(.*)$", s)
    if m and sum(c.islower() for c in m.group(1)) == 0 and len(m.group(1)) > 8:
        return m.group(1).rstrip(".:"), m.group(2)
    return "", s


def paginas(texto: str):
    """Devuelve [(número de página, línea)]."""
    for n, pag in enumerate(texto.split("\f"), 1):
        for linea in pag.split("\n"):
            yield n, linea


def numeradas(texto, patron_apartado, patron_medida, ignorar=None, titulo_mayus=True,
              corte=None):
    """Medidas numeradas 1, 2, 3… seguidas, dentro de apartados."""
    medidas, apartado, actual, siguiente = [], "", None, 1
    pendiente_apartado = None
    for pag, linea in paginas(texto):
        s = linea.strip()
        if not s or re.fullmatch(r"\d{1,3}", s) or (ignorar and re.search(ignorar, s)):
            continue
        if corte and re.search(corte, s):
            # Empieza un capítulo con texto de introducción: no es medida.
            if actual:
                medidas.append(actual)
                actual = None
            continue
        if actual is None and pendiente_apartado is None and medidas and corte:
            ma0 = re.match(patron_apartado, s)
            mm0 = re.match(patron_medida, s)
            if not ma0 and not mm0:
                continue
        ma = re.match(patron_apartado, s)
        if ma:
            nuevo = ma.group(1).strip().rstrip(".")
            if pendiente_apartado is not None and actual is None:
                pendiente_apartado += " " + nuevo  # apartado en dos líneas
            else:
                pendiente_apartado = nuevo
            if actual:
                medidas.append(actual)
                actual = None
            continue
        mm = re.match(patron_medida, s)
        if (not mm and pendiente_apartado is not None and actual is None
                and s.isupper()):
            pendiente_apartado += " " + s  # título de apartado en dos líneas
            continue
        if mm and siguiente <= int(mm.group(1)) <= siguiente + 2:
            if actual:
                medidas.append(actual)
            if pendiente_apartado is not None:
                apartado, pendiente_apartado = pendiente_apartado, None
            n = int(mm.group(1))
            actual = {"n": n, "apartado": apartado, "pagina": pag, "lineas": [mm.group(2)]}
            siguiente = n + 1
            continue
        if actual:
            actual["lineas"].append(s)
    if actual:
        medidas.append(actual)
    salida = []
    for m in medidas:
        if limpiar(" ".join(m["lineas"])).startswith("Permanezca"):
            continue  # hueco: «Permanezca atento a la campaña…»
        texto_m = limpiar("\n".join(m["lineas"]))
        titulo, cuerpo = frase_mayus(texto_m) if titulo_mayus else ("", texto_m)
        salida.append({"n": m["n"], "apartado": m["apartado"], "titulo": titulo,
                       "texto": cuerpo, "pagina": m["pagina"]})
    return salida


def capitalizar(s: str) -> str:
    """«EL ESTADO DEJARÁ…» → «El Estado dejará…» (para leer mejor)."""
    if not s or not s.isupper():
        return s
    s = s.lower()
    s = s[0].upper() + s[1:]
    for p in ["España", "Estado", "Gobierno", "Cortes", "Constitución", "Europa",
              "Unión Europea", "Administración", "AIReF", "Congreso", "Senado",
              "Nación", "Seguridad Social", "Guardia Civil", "Policía Nacional",
              "Hacienda", "Rey", "Corona", "PISA", "IRPF", "IVA", "IBI", "SMI",
              "OTAN", "ONU", "UE", "BOE", "CIS", "RTVE", "UCO", "UDEF", "Ceuta",
              "Melilla", "Canarias", "Iberoamérica", "Hispanoamérica", "Tribunal Constitucional",
              "Tribunal Supremo", "Fiscalía", "Ministerio Fiscal", "Defensor del Pueblo"]:
        s = re.sub(rf"\b{re.escape(p.lower())}\b", p, s)
    return s


def guardar(id_, titulo, url, fuente, medidas):
    datos = {
        "partido": id_, "titulo": titulo, "url": url, "fuente": fuente,
        "medidas": [
            {"id": f"{id_}-{m['n']}", "apartado": m["apartado"],
             "titulo": m["titulo"], "texto": m["texto"], "pagina": m["pagina"],
             "estado": "gris"}
            for m in medidas
        ],
    }
    (RAIZ / "data" / "programas" / f"{id_}.json").write_text(
        json.dumps(datos, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    return datos


def salf(bbox_html: str):
    """SALF: diez bloques (I, II…) con medidas 1, 2, 3… en cada uno. El PDF
    va a dos columnas; se lee con «pdftotext -bbox-layout» y se descarta la
    columna de cifras de la derecha, cabeceras, pies y citas."""
    import html as _html
    medidas, apartado, actual, roman_pend = [], "", None, False
    for pag, p in enumerate(bbox_html.split("<page ")[1:], 1):
        bloques = []
        for b in re.finditer(r'<block xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" '
                             r'yMax="([\d.]+)">(.*?)</block>', p, re.S):
            x, y = float(b.group(1)), float(b.group(2))
            lineas = []
            for ln in re.findall(r"<line[^>]*>(.*?)</line>", b.group(5), re.S):
                lineas.append(" ".join(_html.unescape(w) for w in re.findall(r">([^<]*)</word>", ln)))
            txt = "\n".join(lineas)
            # El número de la medida va centrado junto al título, un poco
            # más abajo: se adelanta para que quede antes que él.
            if re.fullmatch(r"\d{1,2}", txt.strip()) and x < 75:
                y -= 15
            bloques.append((y, x, txt))
        bloques.sort()
        for y, x, t in bloques:
            s = t.strip()
            if re.fullmatch(r"[IVX]{1,4}", s) and x < 100:
                if actual:
                    medidas.append(actual)
                    actual = None
                roman_pend = True
                continue
            if roman_pend:
                apartado, roman_pend = capitalizar(s.split("\n")[0]), False
                continue
            if not apartado or y < 50 or y > 770:
                continue
            numero = re.fullmatch(r"\d{1,2}", s) and x < 75
            if not numero and not (80 <= x < 430):
                continue  # cifras de la derecha, tablas y portadillas
            if s.startswith("«") or s.startswith("SALF ·") or s.startswith("CONTRATO"):
                continue
            if numero:
                if actual:
                    medidas.append(actual)
                actual = {"apartado": apartado, "pagina": pag, "partes": []}
                continue
            if actual is not None:
                actual["partes"].append(s)
    if actual:
        medidas.append(actual)
    salida = []
    for i, m in enumerate(medidas, 1):
        if not m["partes"]:
            continue
        titulo = limpiar(m["partes"][0]).rstrip(".")
        cuerpo = limpiar("\n".join(m["partes"][1:]))
        salida.append({"n": i, "apartado": m["apartado"], "titulo": titulo,
                       "texto": cuerpo or titulo, "pagina": m["pagina"]})
    return salida
