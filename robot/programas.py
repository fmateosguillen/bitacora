"""Pasa a data/programas/ID.json el texto de un programa electoral.

Copia cada medida tal cual (solo se unen las palabras cortadas a final de
línea y se quitan números de página). Uso:
  python robot/programas.py ID texto.txt "Título" URL "Fuente"
"""

import html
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
              corte=None, capitular=False):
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
        if mm and capitular and not (siguiente <= int(mm.group(1)) <= siguiente + 2):
            # Letra capitular: «22.» por «2.», «887.» por «87.»
            d = mm.group(1)
            if len(d) >= 2 and d[0] == d[1] and int(d[1:]) == siguiente:
                s = s.replace(d, d[1:], 1)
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
    s = re.sub(r"(^|[.!?] )(\w)", lambda m: m.group(1) + m.group(2).upper(), s.lower())
    for p in ["España", "Estado", "Gobierno", "Cortes", "Constitución", "Europa",
              "Unión Europea", "Administración", "AIReF", "Congreso", "Senado",
              "Nación", "Seguridad Social", "Guardia Civil", "Policía Nacional",
              "Hacienda", "Rey", "Corona", "PISA", "IRPF", "IVA", "IBI", "SMI",
              "OTAN", "ONU", "UE", "BOE", "CIS", "RTVE", "UCO", "UDEF", "Ceuta",
              "Melilla", "Canarias", "Atlántico", "Iberoamérica", "Hispanoamérica", "Tribunal Constitucional",
              "Tribunal Supremo", "Fiscalía", "Ministerio Fiscal", "Defensor del Pueblo"]:
        s = re.sub(rf"\b{re.escape(p.lower())}\b", p, s)
    return s


LIGADURAS = str.maketrans({"ﬁ": "fi", "ﬂ": "fl", "ﬀ": "ff", "ﬃ": "ffi", "ﬄ": "ffl", "\u00ad": ""})


def guardar(id_, titulo, url, fuente, medidas):
    for m in medidas:  # «ﬁ» de una sola letra no la encuentra el buscador
        for k in ("apartado", "titulo", "texto"):
            m[k] = m[k].translate(LIGADURAS)
    ruta = RAIZ / "data" / "programas" / f"{id_}.json"
    antes = {}
    if ruta.exists():  # se conservan resúmenes, palabras clave y estado
        antes = {m["id"]: m for m in json.loads(ruta.read_text(encoding="utf-8"))["medidas"]}
    datos = {
        "partido": id_, "titulo": titulo, "url": url, "fuente": fuente,
        "medidas": [
            {"id": f"{id_}-{m['n']}", "apartado": m["apartado"],
             "titulo": m["titulo"], "texto": m["texto"], "pagina": m["pagina"],
             "estado": "gris"}
            for m in medidas
        ],
    }
    for m in datos["medidas"]:
        a = antes.get(m["id"])
        if a and a["texto"] == m["texto"]:
            for k in ("resumen", "claves", "estado", "situacion", "fuentes"):
                if k in a:
                    m[k] = a[k]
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


def capitular(d: str, siguiente: int):
    """Números con letra capitular mal leída: «1515» o «1166» por 15 y 16,
    «887» por 87, «22» por 2."""
    for e in range(siguiente, siguiente + 4):
        x = str(e)
        if d in (x * 2, "".join(c * 2 for c in x), x[0] + x):
            return e
        it = iter(d)
        if len(d) <= 2 * len(x) and all(c in it for c in x) and d[0] == x[0]:
            return e  # p. ej. «11300» por 130
    return None


def titulo_apartado(t: str) -> str:
    """«4  DEFENDER A QUIENES…» → «Defender a quienes…»."""
    return capitalizar(re.sub(r"^\d{1,2}\s+", "", t.strip()).rstrip(". "))


def realinear(medidas):
    """Algunos bloques del PDF ponen los números en una columna aparte y
    quedan una línea por encima del texto: la medida empieza en minúscula.
    Se juntan esas medidas con la anterior y se reparten otra vez por
    párrafos (línea que acaba en punto y la siguiente en mayúscula)."""
    i = 1
    while i < len(medidas):
        if not medidas[i]["lineas"][0][:1].islower():
            i += 1
            continue
        fin = i
        def minus(k):
            return k < len(medidas) and medidas[k]["lineas"][0][:1].islower()
        while minus(fin + 1) or minus(fin + 2):
            fin += 1
        grupo = medidas[i - 1:fin + 1]
        lineas = [l for m in grupo for l in m["lineas"]]
        trozos = [[lineas[0]]]
        for ant, l in zip(lineas, lineas[1:]):
            if ant.endswith(".") and re.match(r"[A-ZÁÉÍÓÚÑ¿«]", l):
                trozos.append([l])
            else:
                trozos[-1].append(l)
        if len(trozos) == len(grupo):
            for m, t in zip(grupo, trozos):
                m["lineas"] = t
        i = fin + 1


def por_bloques(texto, patron_medida=r"^(\d{1,6}) ?\.\s+(\S.*)$", sangria=3,
                marca_lista=r"^(Compromisos|Propuestas|Medidas)\s*:?$", ignorar=None,
                patron_titular=None):
    """Programas con prosa y, debajo de cada apartado, una lista numerada
    con sangría (PSOE, Podemos…). El apartado es el último titular sin punto
    final que aparece antes de la lista. Una línea sin sangría cierra la
    medida (empieza otra vez prosa)."""
    medidas, actual, siguiente = [], None, 1
    titular, apartado, bloque = "", "", []
    sigue_titular = False
    for pag, linea in paginas(texto):
        linea = re.sub(r"^(\s*)(\d) \2\.(\s)", r"\1\2.\3", linea)
        s = linea.strip()
        ind = len(linea) - len(linea.lstrip(" "))
        if not s:
            if not patron_titular and bloque and len(bloque) <= 3 and not bloque[-1].endswith((".", ":", ";", ",")) \
                    and len(" ".join(bloque)) < 160:
                titular = " ".join(bloque)
            bloque = []
            continue
        if re.fullmatch(r"\d{1,3}", s) or (ignorar and re.search(ignorar, s)):
            continue
        if patron_titular and ind < sangria and re.match(patron_titular, s):
            if actual:
                medidas.append(actual)
                actual = None
            titular, sigue_titular = s.rstrip(". "), True
            bloque = []
            continue
        if sigue_titular and s.isupper() and len(titular) + len(s) < 120:
            titular += " " + s.rstrip(". ")  # titular en dos líneas
            continue
        sigue_titular = False
        if re.match(marca_lista, s):
            apartado, titular = titulo_apartado(titular) or apartado, ""
            continue
        mm = re.match(patron_medida, s)
        if mm:
            d = mm.group(1)
            n = int(d)
            if not (siguiente <= n <= siguiente + 3):
                n = capitular(d, siguiente) or n
            if siguiente <= n <= siguiente + 3:
                if actual:
                    medidas.append(actual)
                elif titular:
                    apartado, titular = titulo_apartado(titular), ""  # lista sin «Compromisos»
                actual = {"n": n, "apartado": apartado, "pagina": pag, "lineas": [mm.group(2)]}
                siguiente = n + 1
                bloque = []
                continue
        if actual and ind >= sangria:
            actual["lineas"].append(s)
            continue
        if actual and ind < sangria:
            medidas.append(actual)
            actual = None
        if ind < sangria:
            bloque.append(s)
    if actual:
        medidas.append(actual)
    realinear(medidas)
    return fichas(medidas)


def fichas(medidas):
    """De líneas sueltas a {n, apartado, titulo, texto, pagina}. Si la medida
    empieza con una frase corta, esa frase es el título."""
    salida = []
    for m in medidas:
        t = limpiar("\n".join(m["lineas"]))
        mt = re.match(r"^(.{10,200}?[.:])\s+(?=[A-ZÁÉÍÓÚÑ¿«“\"•])(.*)$", t, re.S)
        titulo, cuerpo = (mt.group(1).rstrip(".:"), mt.group(2)) if mt else ("", t)
        salida.append({"n": m["n"], "apartado": m["apartado"], "titulo": titulo,
                       "texto": cuerpo, "pagina": m["pagina"]})
    return salida


def bloques(bbox_html, mitad=300):
    """Párrafos del PDF (pdftotext -bbox-layout) en orden de lectura de una
    maqueta a dos columnas: (página, x, y, texto)."""
    salida = []
    for pg, pagina in enumerate(re.findall(r"<page.*?</page>", bbox_html, re.S), 1):
        for b in re.finditer(r'<block xMin="([\d.]+)" yMin="([\d.]+)"[^>]*>(.*?)</block>',
                             pagina, re.S):
            lineas = [html.unescape(" ".join(re.findall(r"<word[^>]*>(.*?)</word>", l)))
                      for l in re.findall(r"<line.*?</line>", b.group(3), re.S)]
            salida.append((pg, float(b.group(1)), float(b.group(2)), "\n".join(lineas)))
    salida.sort(key=lambda b: (b[0], b[1] >= mitad, b[2]))
    return salida


def junts(bbox_html):
    """Junts: cada capítulo acaba en «4. Punts de programa», con objectius y
    punts 1.1, 1.2… Un párrafo que empieza en mayúscula después de un punto
    acabado en punto ya es prosa del capítulo siguiente."""
    medidas, actual, apartado, dentro = [], None, "", False

    def cerrar():
        nonlocal actual
        if actual:
            medidas.append(actual)
        actual = None

    trozos = [(pg, t) for pg, x, y, b in bloques(bbox_html)
              for t in re.split(r"\n(?=\d{1,2}\.\d{1,2}\.?(?:\s|$))", b)]
    for pg, t in trozos:
        t = t.strip()
        una = " ".join(t.split())
        if re.fullmatch(r"\d{1,3}|PROGRAMA ELECTORAL 29-N|Junts per Catalunya", una):
            continue
        if una == "4. Punts de programa":
            cerrar()
            dentro = True
            continue
        if not dentro:
            continue
        m = re.match(r"^(\d{1,2}\.\d{1,2})\.?(?:\s+(.*))?$", t, re.S)
        if m:
            cerrar()
            actual = {"n": len(medidas) + 1, "apartado": apartado, "pagina": pg,
                      "lineas": [m.group(2)] if m.group(2) else []}
            continue
        mo = re.match(r"^Objectiu \d+: (.*)$", una)
        if mo:
            cerrar()
            apartado = mo.group(1).rstrip(".")
            continue
        if re.match(r"^(Bloc \d+\.|\d\. [A-Z])", una):
            cerrar()
            continue
        if actual and actual["lineas"] and actual["lineas"][-1].rstrip().endswith(".") \
                and re.match(r"[A-ZÀ-Ú]", t):
            cerrar()  # prosa, ya no es el punto
            continue
        if actual:
            actual["lineas"].append(t)
    cerrar()
    return fichas(medidas)


def por_vinetas(texto, marca=r"^[•●-]\s+(.*)$", sub=None, patron_apartado=None,
                ignorar=None, desde=None):
    """Programas en listas de viñetas (o números de dos cifras): cada viñeta
    es una medida. Siguen siendo de esa medida las líneas con más sangría que
    la viñeta; una línea con menos sangría la cierra y, si encaja con
    patron_apartado, abre otro apartado."""
    off = 0
    if desde:
        i = texto.index(desde)
        off, texto = texto[:i].count("\f"), texto[i:]
    medidas, actual, apartado, ind_marca = [], None, "", 0
    for pag, linea in paginas(texto):
        s = linea.strip()
        if not s:
            continue
        ind = len(linea) - len(linea.lstrip(" "))
        if re.fullmatch(r"\d{1,3}", s) or (ignorar and re.search(ignorar, s)):
            continue
        m = re.match(marca, s)
        if m:
            if actual:
                medidas.append(actual)
            actual = {"n": len(medidas) + 1, "apartado": apartado, "pagina": pag + off,
                      "lineas": [m.group(1)]}
            ind_marca = ind
            continue
        ms = re.match(sub, s) if sub else None
        if ms and actual:
            actual["lineas"].append("• " + ms.group(1))
            continue
        if actual and ind > ind_marca:
            actual["lineas"].append(s)
            continue
        if actual:
            medidas.append(actual)
            actual = None
        ma = re.match(patron_apartado, s) if patron_apartado else None
        if ma:
            apartado = titulo_apartado(next((g for g in ma.groups() if g), s))
    if actual:
        medidas.append(actual)
    return fichas(medidas)


def por_sangria(texto, sangria=3, patron_apartado=None, ignorar=None, desde=None):
    """Listas cuyas viñetas no salen en el texto (BNG): las propuestas van
    con sangría y la prosa sin ella. Una propuesta nueva empieza cuando la
    línea anterior acaba en punto (o hay una línea en blanco) y esta empieza
    en mayúscula."""
    off = 0
    if desde:
        i = texto.index(desde)
        off, texto = texto[:i].count("\f"), texto[i:]
    medidas, actual, apartado, corte = [], None, "", True
    for pag, linea in paginas(texto):
        s = linea.strip()
        if not s:
            corte = True
            continue
        if re.fullmatch(r"\d{1,3}", s) or (ignorar and re.search(ignorar, s)):
            continue
        ind = len(linea) - len(linea.lstrip(" "))
        ma = re.match(patron_apartado, s) if patron_apartado else None
        if ma:
            if actual:
                medidas.append(actual)
            actual, corte = None, True
            apartado = titulo_apartado(next((g for g in ma.groups() if g), s))
            continue
        fin = actual and actual["lineas"][-1].endswith((".", ";"))
        if ind >= sangria:
            if actual and not (corte or fin) or (actual and s[:1].islower()):
                actual["lineas"].append(s)
            else:
                if actual:
                    medidas.append(actual)
                actual = {"n": len(medidas) + 1, "apartado": apartado, "pagina": pag + off,
                          "lineas": [s]}
        elif actual and not fin and s[:1].islower():
            actual["lineas"].append(s)  # sigue en la página siguiente sin sangría
        elif actual:
            medidas.append(actual)
            actual = None
        corte = False
    if actual:
        medidas.append(actual)
    return fichas(medidas)


def palabras(bbox_html, mitad=300):
    """Palabras del PDF con su tamaño de letra (alto de la caja), por página
    y columna, en orden de lectura: (página, columna, x, y, alto, palabra)."""
    salida = []
    for pg, pagina in enumerate(re.findall(r"<page.*?</page>", bbox_html, re.S), 1):
        for w in re.finditer(r'<word xMin="([\d.]+)" yMin="([\d.]+)" xMax="[\d.]+" '
                             r'yMax="([\d.]+)">(.*?)</word>', pagina):
            x, y, y2 = float(w.group(1)), float(w.group(2)), float(w.group(3))
            salida.append((pg, x >= mitad, x, y, y2 - y, html.unescape(w.group(4))))
    salida.sort(key=lambda w: (w[0], w[1], round(w[3] / 4), w[2]))
    return salida


def adelante(bbox_html, desde_pagina=34):
    """Adelante Andalucía: fichas numeradas a dos columnas. El número va en
    letra muy grande, el título en mediana y el texto en pequeña; los
    apartados («2.7 Trabajo autónomo…») en letra enorme."""
    ws = palabras(bbox_html)
    cabecera = {}
    for pg, col, x, y, alto, w in sorted(ws, key=lambda w: (w[0], round(w[3] / 8), w[2])):
        if alto >= 28 and not re.fullmatch(r"[\d.]+", w):
            cabecera[pg] = (cabecera.get(pg, "") + " " + w).strip()
    medidas, actual, apartado = [], None, ""
    ultimo_y, siguiente, pg_ant = None, 1, 0
    for pg, col, x, y, alto, w in ws:
        if pg != pg_ant:
            apartado, pg_ant = cabecera.get(pg, apartado), pg
        if pg < desde_pagina or not 20 < x < 565 or alto < 7 or alto >= 28 or (y > 780 and re.fullmatch(r"\d{1,3}", w)):
            continue  # cabeceras, números de página y títulos de apartado
        if alto >= 18 and re.fullmatch(r"\d{1,3}", w):
            n = int(w)
            if siguiente <= n <= siguiente + 2:
                if actual:
                    medidas.append(actual)
                actual = {"n": n, "apartado": apartado, "pagina": pg,
                          "titulo": [], "lineas": [[]]}
                siguiente, ultimo_y = n + 1, None
            continue
        if not actual:
            continue
        if alto >= 10 and actual["lineas"] == [[]]:
            actual["titulo"].append(w)
            continue
        if ultimo_y is not None and y - ultimo_y > 14:
            actual["lineas"].append([])  # párrafo nuevo
        if ultimo_y is None or abs(y - ultimo_y) > 3:
            ultimo_y = y
        actual["lineas"][-1].append(w)
    if actual:
        medidas.append(actual)
    salida = []
    for m in medidas:
        parrafos = [limpiar(" ".join(p)) for p in m["lineas"] if p]
        for i, p in enumerate(parrafos):
            if p.isupper() or "programa.adelanteandalucia.org" in p:
                parrafos = parrafos[:i]  # subtítulo de la página o contraportada
                break
        texto = "\n".join(parrafos).replace("- -", "-")
        texto = re.split(r"\s(?:[A-ZÁÉÍÓÚÑ] ){4,}", texto)[0]  # «S A L U D …»: subtítulo
        salida.append({"n": m["n"], "apartado": m["apartado"],
                       "titulo": limpiar(" ".join(m["titulo"])), "texto": texto,
                       "pagina": m["pagina"]})
    return salida
