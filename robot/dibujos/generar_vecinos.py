"""Genera assets/mapa/vecinos.json: la tierra que rodea a España.

Sirve para que los mapas de las noticias pinten olas solo en el mar, y no en
Portugal, Francia o Marruecos. Fuente: Natural Earth (dominio público), en el
paquete world-atlas:

    curl -sO https://registry.npmjs.org/world-atlas/-/world-atlas-2.0.2.tgz
    tar xzf world-atlas-2.0.2.tgz
    python robot/dibujos/generar_vecinos.py package/countries-10m.json
"""

import json
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(RAIZ / "robot"))
from generar_mapa import proyectar  # noqa: E402

PAISES = {"620", "250", "020", "504", "012", "292"}  # PT, FR, AD, MA, DZ, GI
CAJA = (-14.0, 32.0, 9.0, 47.5)  # lon mín., lat mín., lon máx., lat máx.


def recortar(pts):
    x0, y0, x1, y1 = CAJA
    for eje, lim, mayor in ((0, x0, True), (0, x1, False), (1, y0, True), (1, y1, False)):
        out = []
        for i, p in enumerate(pts):
            q = pts[i - 1]
            dentro = lambda v: v[eje] >= lim if mayor else v[eje] <= lim  # noqa: E731
            if dentro(p) != dentro(q):
                f = (lim - q[eje]) / (p[eje] - q[eje])
                out.append((q[0] + f * (p[0] - q[0]), q[1] + f * (p[1] - q[1])))
            if dentro(p):
                out.append(p)
        pts = out
        if not pts:
            break
    return pts


def main():
    topo = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    sc, tl = topo["transform"]["scale"], topo["transform"]["translate"]
    arcos = []
    for a in topo["arcs"]:
        x = y = 0
        pts = []
        for dx, dy in a:
            x, y = x + dx, y + dy
            pts.append((x * sc[0] + tl[0], y * sc[1] + tl[1]))
        arcos.append(pts)
    anillos = []
    for g in topo["objects"]["countries"]["geometries"]:
        if g.get("id") not in PAISES:
            continue
        for pol in (g["arcs"] if g["type"] == "MultiPolygon" else [g["arcs"]]):
            pts = []
            for i in pol[0]:
                p = arcos[i] if i >= 0 else arcos[~i][::-1]
                pts.extend(p if not pts else p[1:])
            r = []
            for p in recortar(pts):
                q = proyectar(*p)
                if not r or abs(q[0] - r[-1][0]) + abs(q[1] - r[-1][1]) >= 25:
                    r.append(q)
            if len(r) >= 3:
                anillos.append([c for p in r for c in p])
    (RAIZ / "assets" / "mapa" / "vecinos.json").write_text(
        json.dumps({"fuente": "Natural Earth (dominio público)", "anillos": anillos},
                   ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    print(len(anillos), "contornos")


if __name__ == "__main__":
    main()
