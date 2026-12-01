"""Lee los canales RSS/Atom oficiales de robot/fuentes_oficiales.json (sin IA, gratis).

Uso:
  python robot/recoger_oficial.py [AAAA-MM-DD]   guarda robot/bruto/AAAA-MM-DD-oficial.json
  python robot/recoger_oficial.py --probar       solo comprueba cada canal y lo imprime

Recoge lo publicado el día anterior y el propio día (hora de Madrid), con su
título, enlace, resumen corto, territorio y tipo de fuente. El robot lo lee
para no gastar búsquedas en webs oficiales. Si un canal falla, sigue con los
demás y lo anota en «errores».
"""

import datetime as dt
import email.utils
import json
import re
import sys
import urllib.request
import xml.etree.ElementTree as ET
from html import unescape
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
FUENTES = RAIZ / "robot" / "fuentes_oficiales.json"
MAX_POR_CANAL = 25
MAX_RESUMEN = 600


def descargar(url: str) -> bytes:
    req = urllib.request.Request(
        url, headers={"User-Agent": "Mozilla/5.0 (Bitacora-robot)", "Accept": "*/*"}
    )
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read(3_000_000)


def limpio(s: str | None) -> str:
    s = re.sub(r"<[^>]+>", " ", unescape(s or ""))
    return re.sub(r"\s+", " ", s).strip()


def fecha(s: str | None) -> dt.date | None:
    s = (s or "").strip()
    if not s:
        return None
    try:
        return email.utils.parsedate_to_datetime(s).date()
    except Exception:
        pass
    m = re.match(r"(\d{4})-(\d{2})-(\d{2})", s)
    if m:
        return dt.date(int(m[1]), int(m[2]), int(m[3]))
    m = re.match(r"(\d{2})/(\d{2})/(\d{4})", s)
    if m:
        return dt.date(int(m[3]), int(m[2]), int(m[1]))
    return None


def sin_ns(tag: str) -> str:
    return tag.rsplit("}", 1)[-1].lower()


def hijo(el, *nombres):
    for c in el:
        if sin_ns(c.tag) in nombres:
            return c
    return None


def entradas_regex(xml: bytes):
    """Para canales con XML mal formado: saca <item> con expresiones regulares."""
    s = xml.decode("utf-8", "replace")
    for bloque in re.findall(r"<(?:item|entry)\b.*?</(?:item|entry)>", s, re.S | re.I):
        def campo(*nombres):
            for n in nombres:
                m = re.search(rf"<{n}\b[^>]*>(.*?)</{n}>", bloque, re.S | re.I)
                if m:
                    return re.sub(r"^<!\[CDATA\[|\]\]>$", "", m.group(1).strip())
            return ""
        enlace = campo("link")
        if not enlace:
            m = re.search(r'<link[^>]+href="([^"]+)"', bloque, re.I)
            enlace = m.group(1) if m else ""
        yield {
            "titulo": limpio(campo("title")),
            "url": unescape(enlace).strip(),
            "resumen": limpio(campo("description", "summary", "content"))[:MAX_RESUMEN],
            "fecha": fecha(campo("pubDate", "dc:date", "published", "updated")),
        }


def titulo_canal(xml: bytes) -> str:
    m = re.search(rb"<title[^>]*>(.*?)</title>", xml, re.S | re.I)
    return limpio(m.group(1).decode("utf-8", "replace")) if m else ""


def entradas(xml: bytes):
    try:
        raiz = ET.fromstring(xml)
    except ET.ParseError:
        yield from entradas_regex(xml)
        return
    for el in raiz.iter():
        if sin_ns(el.tag) not in ("item", "entry"):
            continue
        t = hijo(el, "title")
        l = hijo(el, "link")
        enlace = ""
        if l is not None:
            enlace = (l.text or "").strip() or l.get("href", "")
        d = hijo(el, "description", "summary", "content")
        f = hijo(el, "pubdate", "date", "published", "updated", "issued")
        yield {
            "titulo": limpio(t.text if t is not None else ""),
            "url": enlace,
            "resumen": limpio(d.text if d is not None else "")[:MAX_RESUMEN],
            "fecha": fecha(f.text if f is not None else None),
        }


def main():
    probar = "--probar" in sys.argv
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    hoy = dt.date.fromisoformat(args[0]) if args else dt.date.today()
    desde = hoy - dt.timedelta(days=1)
    fuentes = json.loads(FUENTES.read_text(encoding="utf-8"))["fuentes"]
    items, errores = [], []
    for f in fuentes:
        try:
            crudo = descargar(f["url"])
            todas = list(entradas(crudo))
        except Exception as e:
            errores.append({"fuente": f["nombre"], "error": f"{type(e).__name__}: {e}"[:200]})
            print(f"ERROR  {f['nombre']}: {type(e).__name__}: {e}")
            continue
        recientes = [x for x in todas if x["fecha"] is None or desde <= x["fecha"] <= hoy]
        fechas = sorted({x["fecha"] for x in todas if x["fecha"]})
        ultima = fechas[-1].isoformat() if fechas else "sin fecha"
        print(f"OK     {f['nombre']}: {len(todas)} elementos, último {ultima}, {len(recientes)} recientes")
        if probar:
            print(f"         canal: {titulo_canal(crudo)[:100]}")
            for x in todas[:3]:
                print(f"         · {x['fecha']} {x['titulo'][:110]} <{x['url']}>")
        for x in recientes[:MAX_POR_CANAL]:
            if not x["url"].startswith("https://") and not x["url"].startswith("http://"):
                continue
            items.append(
                {
                    "fuente": f["nombre"],
                    "territorio": f["territorio"],
                    "tipoFuente": f["tipo"],
                    "fecha": x["fecha"].isoformat() if x["fecha"] else None,
                    "titulo": x["titulo"],
                    "url": x["url"],
                    "resumen": x["resumen"],
                }
            )
    if probar:
        return
    destino = RAIZ / "robot" / "bruto" / f"{hoy.isoformat()}-oficial.json"
    destino.write_text(
        json.dumps(
            {"fecha": hoy.isoformat(), "desde": desde.isoformat(), "items": items, "errores": errores},
            ensure_ascii=False,
            indent=1,
        )
        + "\n",
        encoding="utf-8",
    )
    print(f"{len(items)} elementos oficiales guardados en {destino.relative_to(RAIZ)}")


if __name__ == "__main__":
    main()
