"""Genera los mapas de la app a partir de los límites oficiales del IGN.

Fuente: paquete es-atlas (licencia MIT), que convierte a TopoJSON los límites
municipales, provinciales y autonómicos del Instituto Geográfico Nacional,
con los códigos del INE. Se descarga una vez:

    curl -sO https://registry.npmjs.org/es-atlas/-/es-atlas-0.6.0.tgz
    tar xzf es-atlas-0.6.0.tgz
    python robot/generar_mapa.py package/es/municipalities.json

Deja en assets/mapa/:
  espana.json            provincias (con su id de la app) y bordes de comunidades
  municipios.json        [código INE, nombre] de cada municipio, para el buscador
  provincias/<id>.json   los municipios de cada provincia

Coordenadas: proyección sencilla (longitud × cos 40°), con Canarias movida
a un recuadro abajo a la izquierda, en enteros (España mide 10 000 de ancho).
Los límites no cambian con las elecciones: solo hay que repetirlo si el IGN
publica municipios nuevos.
"""

import json
import math
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "robot"))
from convertir_resultados import INE  # noqa: E402

K = 10000 / (13.9 * math.cos(math.radians(40)))  # unidades por grado


def proyectar(lon, lat):
    if lat < 30:  # Canarias, en su recuadro
        lon += 9.2
        lat += 6.6
    return (round((lon + 9.5) * math.cos(math.radians(40)) * K),
            round((44.2 - lat) * K))


# Recuadros de Ceuta y Melilla (x0, y0, x1, y1), en el mar al sur de Almería.
RECUADROS = {"ceuta": (4300, 8100, 6000, 9400), "melilla": (6300, 8100, 8000, 9400)}
ETIQUETAS = {"ceuta": ("Ceuta", RECUADROS["ceuta"]),
             "melilla": ("Melilla", RECUADROS["melilla"])}


SIN_LIMITES = {"48916": "Ziortza-Bolibar"}


def ampliar(anillos, caja):
    """Encaja la forma en la parte de abajo de su recuadro (arriba va el nombre)."""
    xs = [c for a in anillos for c in a[0::2]]
    ys = [c for a in anillos for c in a[1::2]]
    x0, y0, x1, y1 = caja
    y0 += 350  # sitio para el nombre
    f = min((x1 - x0 - 200) / (max(xs) - min(xs)), (y1 - y0 - 150) / (max(ys) - min(ys)))
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    out = []
    for a in anillos:
        r = []
        for i in range(0, len(a), 2):
            r += [round(mx + (a[i] - cx) * f), round(my + (a[i + 1] - cy) * f)]
        out.append(r)
    return out


def main():
    topo = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    sc, tl = topo["transform"]["scale"], topo["transform"]["translate"]
    arcos = []
    for a in topo["arcs"]:
        x = y = 0
        pts = []
        for dx, dy in a:
            x += dx
            y += dy
            pts.append((x * sc[0] + tl[0], y * sc[1] + tl[1]))
        arcos.append(pts)

    def arco(i):
        return arcos[i] if i >= 0 else arcos[~i][::-1]

    def anillos(g, minimo):
        partes = g["arcs"] if g["type"] == "MultiPolygon" else (
            [g["arcs"]] if g["type"] == "Polygon" else [])
        out = []
        for pol in partes:
            for r in pol:
                pts = []
                for i in r:
                    p = arco(i)
                    pts.extend(p if not pts else p[1:])
                q = [proyectar(*p) for p in pts]
                s = [q[0]]
                for p in q[1:]:
                    if abs(p[0] - s[-1][0]) + abs(p[1] - s[-1][1]) >= minimo:
                        s.append(p)
                if len(s) >= 3:
                    out.append([c for p in s for c in p])
        return out

    destino = RAIZ / "assets" / "mapa"
    (destino / "provincias").mkdir(parents=True, exist_ok=True)
    obj = topo["objects"]
    provincias = []
    for g in obj["provinces"]["geometries"]:
        if g["id"] not in INE:  # Gibraltar
            continue
        pid = INE[g["id"]]
        if pid in RECUADROS:  # Ceuta y Melilla: ampliadas en su recuadro
            provincias.append({"id": pid, "nombre": g["properties"]["name"],
                               "anillos": ampliar(anillos(g, 2), RECUADROS[pid])})
        else:
            provincias.append({"id": pid, "nombre": g["properties"]["name"],
                               "anillos": anillos(g, 25)})
    comunidades = [{"ine": g["id"], "anillos": anillos(g, 25)}
                   for g in obj["autonomous_regions"]["geometries"]
                   if g["id"] not in ("18", "19")]  # Ceuta y Melilla, aparte
    escribir(destino / "espana.json", {
        "fuente": "IGN (vía es-atlas, MIT)",
        "ancho": 10000,
        "provincias": provincias,
        "comunidades": comunidades,
        "recuadroCanarias": [0, 7450, 3500, 7450, 3880, 7830, 3880, 9450],
        # Ceuta y Melilla son tan pequeñas que no se verían: van ampliadas en
        # un recuadro cada una, y todo el recuadro se puede tocar.
        "recuadros": [{"id": pid, "etiqueta": nombre, "caja": list(caja)}
                      for pid, (nombre, caja) in ETIQUETAS.items()],
    })
    indice = []
    porprov = {}
    for g in obj["municipalities"]["geometries"]:
        ine = str(g["id"]).zfill(5)
        prov = INE.get(ine[:2])
        if prov is None:
            continue
        nombre = g["properties"]["name"]
        indice.append([ine, nombre])
        porprov.setdefault(prov, []).append(
            {"ine": ine, "nombre": nombre, "anillos": anillos(g, 6)})
    # Municipios que existen en los resultados pero no tienen límites propios en
    # es-atlas (se crearon después): van al buscador aunque no salgan pintados.
    for ine, nombre in SIN_LIMITES.items():
        if ine not in {m[0] for m in indice}:
            indice.append([ine, nombre])
    indice.sort()
    escribir(destino / "municipios.json", {"fuente": "IGN (vía es-atlas, MIT)",
                                           "municipios": indice})
    for prov, ms in porprov.items():
        ms.sort(key=lambda m: m["ine"])
        escribir(destino / "provincias" / f"{prov}.json", {"id": prov, "municipios": ms})
    print(f"{len(provincias)} provincias, {len(indice)} municipios")


def escribir(ruta, datos):
    ruta.write_text(json.dumps(datos, ensure_ascii=False, separators=(",", ":")) + "\n",
                    encoding="utf-8")


if __name__ == "__main__":
    main()
