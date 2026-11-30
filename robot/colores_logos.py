"""Saca el color mayoritario del logo de cada partido (criterio de Javi).

Lee robot/logos.json: {"id": ["wiki:es:Título", "web:https://…"], …}
Para «wiki» usa la imagen principal del artículo (suele ser el logo); para
«web», la imagen og:image de la página. Ignora blancos, negros, grises y
transparencias, y devuelve el color más frecuente. No escribe en data/:
imprime una tabla para revisarla a mano antes de aplicarla.
"""

import io
import json
import re
import sys
import urllib.parse
import urllib.request
from collections import Counter
from pathlib import Path

from PIL import Image

UA = {"User-Agent": "Bitacora/1.0 (https://github.com/fmateosguillen/bitacora)"}


def get(url: str) -> bytes:
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=40) as r:
        return r.read()


def imagen_wiki(lang: str, titulo: str) -> str | None:
    q = urllib.parse.urlencode(
        {
            "action": "query",
            "titles": titulo,
            "prop": "pageimages",
            "piprop": "thumbnail",
            "pithumbsize": 400,
            "redirects": 1,
            "format": "json",
        }
    )
    d = json.loads(get(f"https://{lang}.wikipedia.org/w/api.php?{q}"))
    for p in d["query"]["pages"].values():
        t = p.get("thumbnail", {}).get("source")
        if t:
            return t
    return None


def imagen_web(url: str) -> str | None:
    html = get(url).decode("utf-8", "replace")
    m = re.search(
        r'<meta[^>]+property=["\']og:image["\'][^>]+content=["\']([^"\']+)', html
    ) or re.search(r'<meta[^>]+content=["\']([^"\']+)["\'][^>]+property=["\']og:image', html)
    return urllib.parse.urljoin(url, m.group(1)) if m else None


def dominante(datos: bytes) -> str | None:
    im = Image.open(io.BytesIO(datos)).convert("RGBA")
    im.thumbnail((200, 200))
    c = Counter()
    for r, g, b, a in im.getdata():
        if a < 200:
            continue
        mx, mn = max(r, g, b), min(r, g, b)
        if mx - mn < 30:  # blancos, negros y grises
            continue
        c[(r // 12 * 12, g // 12 * 12, b // 12 * 12)] += 1
    if not c:
        return None
    (r, g, b), _ = c.most_common(1)[0]
    return f"#{r:02X}{g:02X}{b:02X}"


def main():
    fuentes = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    for pid, lista in fuentes.items():
        for f in lista:
            try:
                tipo, _, resto = f.partition(":")
                if tipo == "wiki":
                    lang, _, titulo = resto.partition(":")
                    img = imagen_wiki(lang, titulo)
                else:
                    img = imagen_web(resto)
                if not img:
                    print(f"{pid}\t-\t{f}\tsin imagen")
                    continue
                print(f"{pid}\t{dominante(get(img))}\t{f}\t{img}")
                break
            except Exception as e:
                print(f"{pid}\t-\t{f}\terror: {e}")


if __name__ == "__main__":
    main()
