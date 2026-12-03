"""Titulares de la prensa española del día, para que el robot sepa de qué se habla (sin IA, gratis).

Uso:
  python robot/recoger_prensa.py [AAAA-MM-DD]   guarda robot/bruto/AAAA-MM-DD-prensa.json
  python robot/recoger_prensa.py --probar       comprueba cada canal de robot/fuentes_prensa.json
  python robot/recoger_prensa.py --descubrir    busca canales RSS en la web de cada medio

Lee los canales RSS de robot/fuentes_prensa.json (medios españoles de líneas
distintas) y guarda los titulares de las últimas HORAS horas. Además agrupa
los titulares que hablan de lo mismo («temas») y dice cuántos medios de
grupos distintos lo cuentan. Un tema con 3 o más grupos es un buen candidato
para la Bitácora, pero solo es una pista: el robot tiene que abrir las
noticias y cumplir la regla de oro (guía, sección 2) antes de publicar nada.

Se ejecuta en GitHub Actions porque desde la nube de Claude no se pueden
abrir webs; así el robot no gasta búsquedas para saber qué ha pasado hoy.
"""

import datetime as dt
import email.utils
import json
import re
import sys
import unicodedata
import urllib.parse
import urllib.request
from pathlib import Path
from zoneinfo import ZoneInfo

sys.path.insert(0, str(Path(__file__).resolve().parent))
from recoger_oficial import descargar, entradas_regex, hijo, limpio, sin_ns  # noqa: E402

import xml.etree.ElementTree as ET  # noqa: E402

RAIZ = Path(__file__).resolve().parent.parent
FUENTES = RAIZ / "robot" / "fuentes_prensa.json"
MADRID = ZoneInfo("Europe/Madrid")
HORAS = 30
MAX_POR_CANAL = 40
MAX_TEMAS = 60

VACIAS = set(
    """
    los las del una uno que por con sus mas era son van muy mil dos tres sin han
    para como pero porque desde hasta sobre entre tras ante bajo contra segun sin
    este esta estos estas ese esa esos esas aquel aquella todo toda todos todas
    otro otra otros otras mismo misma cada cual cuando donde quien quienes cuyo
    unos unas sus suyo suya nuestro nuestra vuestro mucho mucha muchos muchas
    poco poca muy mas menos tambien solo aunque ademas ahora hoy ayer manana
    tiene tienen tener hace hacen hacer dice dicen decir puede pueden poder sera
    seran ser estar esta estan fue fueron sido habia hay han haber
    ha he hemos este anos ano dias dia semana mes meses vez veces
    antes despues durante pide piden responde asegura afirma critica exige reclama advierte
    directo ultima hora noticias noticia video fotos foto claves cosas
    espana espanol espanola gobierno presidente ministro ministra partido
    """.split()
)


def plano(s: str) -> str:
    s = unicodedata.normalize("NFD", s.lower())
    return "".join(c for c in s if unicodedata.category(c) != "Mn")


def raiz_palabra(p: str) -> str:
    """Raíz aproximada: «jueza», «juez» y «jueces» cuentan igual; «investigada» e «investigación», también."""
    for fin in ("es", "as", "os", "a", "o", "s"):
        if len(p) > 4 and p.endswith(fin):
            p = p[: -len(fin)]
            break
    return p[:7]


def palabras(titulo: str) -> set[str]:
    return {
        raiz_palabra(p) for p in re.findall(r"[a-z0-9ñ]+", plano(titulo)) if len(p) >= 3 and p not in VACIAS
    }


def momento(s: str | None) -> dt.datetime | None:
    s = (s or "").strip()
    if not s:
        return None
    try:
        d = email.utils.parsedate_to_datetime(s)
    except Exception:
        try:
            d = dt.datetime.fromisoformat(s.replace("Z", "+00:00"))
        except Exception:
            return None
    if d.tzinfo is None:
        d = d.replace(tzinfo=dt.timezone.utc)
    return d


def leer_canal(xml: bytes):
    try:
        raiz = ET.fromstring(xml)
    except ET.ParseError:
        for x in entradas_regex(xml):
            yield {"titulo": x["titulo"], "url": x["url"], "momento": None, "fecha_dia": x["fecha"]}
        return
    for el in raiz.iter():
        if sin_ns(el.tag) not in ("item", "entry"):
            continue
        t = hijo(el, "title")
        l = hijo(el, "link")
        enlace = ""
        if l is not None:
            enlace = (l.text or "").strip() or l.get("href", "")
        f = hijo(el, "pubdate", "date", "published", "updated", "issued")
        yield {
            "titulo": limpio(t.text if t is not None else ""),
            "url": enlace,
            "momento": momento(f.text if f is not None else None),
            "fecha_dia": None,
        }


def agrupar(items: list[dict]) -> list[dict]:
    """Une titulares de medios distintos que comparten palabras clave.

    Un titular entra en el primer tema donde se parece a alguno de sus
    titulares; si no se parece a ninguno, abre un tema nuevo.
    """
    claves = [palabras(x["titulo"]) for x in items]

    def parecidos(a: set, b: set) -> bool:
        comunes = len(a & b)
        return comunes >= 2 and comunes / max(1, min(len(a), len(b))) >= 0.25

    grupos: list[list[int]] = []
    for i in range(len(items)):
        for g in grupos:
            if any(parecidos(claves[j], claves[i]) for j in g):
                g.append(i)
                break
        else:
            grupos.append([i])
    temas = []
    for indices in grupos:
        medios = sorted({items[i]["medio"] for i in indices})
        empresas = {items[i]["grupo"] for i in indices}
        lineas = sorted({items[i]["linea"] for i in indices})
        if len(empresas) < 2:
            continue
        cuenta: dict[str, int] = {}
        for i in indices:
            for p in claves[i]:
                cuenta[p] = cuenta.get(p, 0) + 1
        temas.append(
            {
                "grupos": len(empresas),
                "lineas": lineas,
                "medios": medios,
                "palabras": [p for p, _ in sorted(cuenta.items(), key=lambda kv: -kv[1])[:6]],
                "titulares": [
                    {"medio": items[i]["medio"], "titulo": items[i]["titulo"], "url": items[i]["url"]}
                    for i in indices
                ][:8],
            }
        )
    temas.sort(key=lambda t: (-t["grupos"], -len(t["lineas"])))
    return temas[:MAX_TEMAS]


def descubrir(fuentes):
    alt = re.compile(r"<link[^>]+>", re.I)
    for f in fuentes:
        try:
            req = urllib.request.Request(f["web"], headers={"User-Agent": "Mozilla/5.0 (Bitacora-robot)"})
            with urllib.request.urlopen(req, timeout=25) as r:
                html = r.read(600_000).decode("utf-8", "replace")
        except Exception as e:
            print(f"ERROR  {f['nombre']} ({f['web']}): {type(e).__name__}: {e}")
            continue
        vistos = set()
        for tag in alt.findall(html):
            if re.search(r"(rss|atom)\+xml", tag, re.I):
                href = re.search(r'href=["\']([^"\']+)', tag, re.I)
                if href:
                    vistos.add(urllib.parse.urljoin(f["web"], href.group(1)))
        for m in re.finditer(r'href=["\']([^"\']*(?:/rss|rss\.|/feed|\.xml)[^"\']*)', html, re.I):
            vistos.add(urllib.parse.urljoin(f["web"], m.group(1)))
        print(f"{f['nombre']}: {len(vistos)} canales anunciados")
        for v in sorted(vistos)[:15]:
            print(f"         {v}")


def main():
    probar = "--probar" in sys.argv
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    fuentes = json.loads(FUENTES.read_text(encoding="utf-8"))["fuentes"]
    if "--descubrir" in sys.argv:
        descubrir(fuentes)
        return
    ahora = dt.datetime.now(dt.timezone.utc)
    hoy = dt.date.fromisoformat(args[0]) if args else ahora.astimezone(MADRID).date()
    corte = ahora - dt.timedelta(hours=HORAS)
    items, errores = [], []
    for f in fuentes:
        try:
            todas = [x for x in leer_canal(descargar(f["url"])) if x["titulo"] and x["url"].startswith("http")]
        except Exception as e:
            errores.append({"medio": f["nombre"], "error": f"{type(e).__name__}: {e}"[:200]})
            print(f"ERROR  {f['nombre']}: {type(e).__name__}: {e}")
            continue
        recientes = []
        for x in todas:
            if x["momento"] is not None:
                if x["momento"] >= corte:
                    recientes.append(x)
            elif x["fecha_dia"] is None or x["fecha_dia"] >= hoy - dt.timedelta(days=1):
                recientes.append(x)
        ultimo = max((x["momento"] for x in todas if x["momento"]), default=None)
        print(
            f"OK     {f['nombre']}: {len(todas)} titulares, último "
            f"{ultimo.astimezone(MADRID).strftime('%d/%m %H:%M') if ultimo else 'sin fecha'}, {len(recientes)} recientes"
        )
        if probar:
            for x in todas[:3]:
                print(f"         · {x['titulo'][:110]} <{x['url']}>")
            continue
        for x in recientes[:MAX_POR_CANAL]:
            items.append(
                {
                    "medio": f["nombre"],
                    "linea": f["linea"],
                    "grupo": f["grupo"],
                    "hora": x["momento"].astimezone(MADRID).strftime("%d/%m %H:%M") if x["momento"] else None,
                    "titulo": x["titulo"],
                    "url": x["url"],
                }
            )
    if probar:
        return
    temas = agrupar(items)
    destino = RAIZ / "robot" / "bruto" / f"{hoy.isoformat()}-prensa.json"
    destino.write_text(
        json.dumps(
            {
                "fecha": hoy.isoformat(),
                "generado": ahora.astimezone(MADRID).strftime("%Y-%m-%d %H:%M (hora peninsular)"),
                "nota": "Solo pistas. Para publicar, abre las noticias y aplica la regla de oro.",
                "temas": temas,
                "titulares": items,
                "errores": errores,
            },
            ensure_ascii=False,
            indent=1,
        )
        + "\n",
        encoding="utf-8",
    )
    print(f"{len(items)} titulares y {len(temas)} temas guardados en {destino.relative_to(RAIZ)}")


if __name__ == "__main__":
    main()
