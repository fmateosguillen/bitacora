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
    # Ministerios (9-dic-2026: «Kill Democracy» solo salió en la web del
    # ministerio; el canal de La Moncloa trae solo 4 notas destacadas).
    "ministerios": [
        "https://www.exteriores.gob.es/", "https://www.mjusticia.gob.es/",
        "https://www.defensa.gob.es/", "https://www.hacienda.gob.es/",
        "https://www.interior.gob.es/", "https://www.transportes.gob.es/",
        "https://www.educacionfpydeportes.gob.es/", "https://www.mites.gob.es/",
        "https://www.mintur.gob.es/", "https://www.mapa.gob.es/",
        "https://mpt.gob.es/", "https://www.miteco.gob.es/",
        "https://www.cultura.gob.es/", "https://economia.gob.es/",
        "https://www.sanidad.gob.es/", "https://www.dsca.gob.es/",
        "https://www.ciencia.gob.es/", "https://www.igualdad.gob.es/",
        "https://www.inclusion.gob.es/", "https://www.mivau.gob.es/",
        "https://digital.gob.es/", "https://www.juventudeinfancia.gob.es/",
        "https://espanaenlibertad.gob.es/",
        "https://www.lamoncloa.gob.es/serviciosdeprensa/notasprensa/Paginas/index.aspx",
    ],
    # Salas de prensa de los gobiernos autonómicos (consejerías).
    "consejerias": [
        "https://www.juntadeandalucia.es/presidencia/portavoz/",
        "https://www.juntadeandalucia.es/organismos/sobrejunta/actualidad.html",
        "https://www.aragon.es/-/noticias", "https://www.asturias.es/actualidad",
        "https://www.caib.es/govern/rss.do?lang=es",
        "https://www.gobiernodecanarias.org/noticias/",
        "https://www.cantabria.es/noticias",
        "https://www.castillalamancha.es/actualidad/noticias-rss",
        "https://comunicacion.jcyl.es/web/es/noticias.html",
        "https://govern.cat/salapremsa/", "https://www.gva.es/es/inicio/area_de_prensa",
        "https://www.juntaex.es/w/noticias", "https://www.comunidad.madrid/noticias",
        "https://www.carm.es/web/pagina?IDCONTENIDO=10&IDTIPO=180",
        "https://www.navarra.es/es/noticias", "https://www.irekia.euskadi.eus/es/news",
        "https://www.larioja.org/actualidad", "https://www.ceuta.es/ceuta/noticias",
        "https://www.melilla.es/melillaportal/contenedor.jsp?seccion=s_lnot_d4_v1.jsp",
    ],
}

# Canales que se prueban tal cual. (9-dic-2026: todos los «tipo» de 1 a 60 de
# La Moncloa traen solo 4 elementos; no hay un canal con todas las notas.)
CANALES: list[str] = []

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


def probar_canal(url: str) -> None:
    try:
        _, _, txt = leer(url)
    except Exception as e:
        print(f"[canal] {url} -> ERROR {type(e).__name__}")
        return
    items = re.findall(r"<(?:item|entry)\b", txt, re.I)
    if not items:
        return
    t = re.search(r"<title[^>]*>(.*?)</title>", txt, re.S | re.I)
    fechas = re.findall(r"<(?:pubDate|updated|dc:date)[^>]*>([^<]+)<", txt, re.I)
    print(f"[canal] {url} -> {len(items)} elementos · {(t.group(1).strip() if t else '')[:80]}"
          f" · primero {fechas[0].strip()[:30] if fechas else 'sin fecha'}")


def main():
    for url in CANALES:
        probar_canal(url)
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
            if terr in ("ministerios", "consejerias"):
                for href, _ in vistos[:15]:
                    if href.startswith("http") and not re.search(r"twitter|facebook|linkedin|\.css", href):
                        probar_canal(href)


if __name__ == "__main__":
    main()
