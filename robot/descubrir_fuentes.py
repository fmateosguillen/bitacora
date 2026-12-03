"""Busca los canales RSS/Atom que anuncian las webs oficiales (sin IA, gratis).

Uso: python robot/descubrir_fuentes.py

Abre la portada de cada web oficial de PORTADAS y lista los canales que
declara con <link rel="alternate" type="application/rss+xml|atom+xml">.
Sirve para mantener robot/fuentes_oficiales.json con direcciones reales,
nunca inventadas. No guarda nada: solo imprime.
"""

import re
import urllib.parse
import urllib.request

PORTADAS = {
    "indices": [
        "https://www.caib.es/eboibfront/indexrss.do?lang=es",
        "https://www.gobiernodecanarias.org/boc/feeds/",
        "https://www.parlamentodeandalucia.es/web/guest/sindicacion-rss",
        "https://www.cantabria.es/enlaces_rss",
        "https://www.xunta.gal/diario-oficial-galicia/suscricionsRSS.do",
        "https://www.poderjudicial.es/cgpj/es/Poder-Judicial/Suscripcion-RSS",
        "https://doe.juntaex.es/rss/index.php",
        "https://www.parcan.es/noticias/canalrss",
        "https://www.parlamento-larioja.org/comunicacion/fuentes-rss",
    ],
    "estado": [
        "https://www.lamoncloa.gob.es/",
        "https://www.casareal.es/",
        "https://www.casareal.es/ES/Actividades/Paginas/actividades_discursos.aspx",
        "https://www.congreso.es/",
        "https://www.senado.es/",
        "https://www.juntaelectoralcentral.es/",
        "https://www.tribunalconstitucional.es/",
        "https://www.poderjudicial.es/",
    ],
    "andalucia": ["https://www.juntadeandalucia.es/eboja.html", "https://www.parlamentodeandalucia.es/", "https://www.juntadeandalucia.es/"],
    "aragon": ["https://www.boa.aragon.es/", "https://www.cortesaragon.es/", "https://www.aragon.es/"],
    "asturias": ["https://sede.asturias.es/bopa", "https://www.jgpa.es/", "https://www.asturias.es/"],
    "baleares": ["https://www.caib.es/eboibfront/", "https://www.parlamentib.es/", "https://www.caib.es/"],
    "canarias": ["https://www.gobiernodecanarias.org/boc/", "https://www.parcan.es/", "https://www.gobiernodecanarias.org/"],
    "cantabria": ["https://boc.cantabria.es/", "https://parlamento-cantabria.es/", "https://www.cantabria.es/"],
    "castilla-la-mancha": ["https://docm.jccm.es/", "https://www.cortesclm.es/", "https://www.castillalamancha.es/"],
    "castilla-y-leon": ["https://bocyl.jcyl.es/", "https://www.ccyl.es/", "https://comunicacion.jcyl.es/"],
    "cataluna": ["https://dogc.gencat.cat/", "https://www.parlament.cat/", "https://govern.cat/"],
    "comunidad-valenciana": ["https://dogv.gva.es/", "https://www.cortsvalencianes.es/", "https://comunica.gva.es/"],
    "extremadura": ["https://doe.juntaex.es/", "https://www.asambleaex.es/", "https://www.juntaex.es/"],
    "galicia": ["https://www.xunta.gal/diario-oficial-galicia", "https://www.parlamentodegalicia.gal/", "https://www.xunta.gal/notas-de-prensa"],
    "madrid": ["https://www.bocm.es/", "https://www.asambleamadrid.es/", "https://www.comunidad.madrid/"],
    "murcia": ["https://www.borm.es/", "https://www.asambleamurcia.es/", "https://www.carm.es/"],
    "navarra": ["https://bon.navarra.es/", "https://parlamentodenavarra.es/", "https://www.navarra.es/"],
    "pais-vasco": ["https://www.euskadi.eus/bopv/", "https://www.legebiltzarra.eus/", "https://www.irekia.euskadi.eus/"],
    "la-rioja": ["https://web.larioja.org/bor-portada", "https://www.parlamento-larioja.org/", "https://www.larioja.org/"],
    "ceuta": ["https://www.ceuta.es/ceuta/bocce", "https://www.ceuta.es/"],
    "melilla": ["https://bomemelilla.es/", "https://www.melilla.es/"],
}

ALT = re.compile(r"<link[^>]+>", re.I)


def leer(url: str) -> tuple[int, str, str]:
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (Bitacora-robot)"})
    with urllib.request.urlopen(req, timeout=25) as r:
        return r.status, r.geturl(), r.read(400_000).decode("utf-8", "replace")


def canales(base: str, html: str):
    for tag in ALT.findall(html):
        if re.search(r"(rss|atom)\+xml", tag, re.I):
            href = re.search(r'href=["\']([^"\']+)', tag, re.I)
            titulo = re.search(r'title=["\']([^"\']*)', tag, re.I)
            if href:
                yield urllib.parse.urljoin(base, href.group(1)), titulo.group(1) if titulo else ""
    # Enlaces visibles a RSS (muchas webs no usan <link rel=alternate>).
    for m in re.finditer(r'href=["\']([^"\']*(?:rss|RSS|feed|atom)[^"\']*)', html):
        yield urllib.parse.urljoin(base, m.group(1)), "(enlace)"


def main():
    for terr, urls in PORTADAS.items():
        for url in urls:
            try:
                codigo, final, html = leer(url)
            except Exception as e:
                print(f"[{terr}] {url} -> ERROR {type(e).__name__}: {e}")
                continue
            vistos = sorted(set(canales(final, html)))
            print(f"[{terr}] {url} -> {codigo} ({len(vistos)} canales)")
            for href, t in vistos[:15]:
                print(f"    {href}  {t}")


if __name__ == "__main__":
    main()
