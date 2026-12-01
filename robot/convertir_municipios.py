"""Convierte los resultados del Congreso por municipio al formato de la app.

Entrada: los originales que se bajan de la web del Ministerio del Interior
desde el PC de Javi (la web solo responde a IPs españolas), en
data/elecciones/bruto-2026/municipios/:

  congreso-<prov>-<scopeId>-municipios.json
      https://resultados.29neleccionesgenerales.es/backend-difu/scope/data/
      getScopeData/<scopeId de la provincia>/1/2/1/1/90
      (la misma petición que hace la página para pintar el mapa municipal de
      una provincia: trae en "mapa" todos sus municipios con sus votos)
  getPartidosColorAgrup.json
      https://resultados.29neleccionesgenerales.es/backend-difu/nomenclator/
      getPartidosColorAgrup  (catálogo: código de candidatura -> siglas)

Salida: data/municipios/2026-generales/<id-provincia>.json (52 ficheros).
Al final compara, provincia a provincia, la suma de votos de cada partido en
sus municipios con data/elecciones.json.

Uso: python robot/convertir_municipios.py [CARPETA_ORIGINALES]
"""

import json
import sys
from collections import defaultdict
from pathlib import Path

from convertir_resultados import INE, SIGLAS

RAIZ = Path(__file__).resolve().parent.parent
ELECCION = "2026-generales"
CONVOCATORIA = "11-26"  # clave de la convocatoria en el catálogo de candidaturas
CONGRESO = 2            # código de elección del Congreso en la web


def cargar(ruta):
    return json.loads(Path(ruta).read_text(encoding="utf-8"))


def main():
    origen = Path(sys.argv[1]) if len(sys.argv) > 1 else (
        RAIZ / "data/elecciones/bruto-2026/municipios")
    catalogo = cargar(origen / "getPartidosColorAgrup.json")
    siglas_de = next(e for e in catalogo["elecciones"] if e["eleccion"] == CONGRESO)[
        "convocatoria"][CONVOCATORIA]["partidos"]
    ids = {p["id"] for p in cargar(RAIZ / "data/congreso.json")["partidos"]}

    ficheros = sorted(origen.glob("congreso-*-municipios.json"))
    if len(ficheros) != 52:
        raise SystemExit(f"Esperaba 52 ficheros de provincia y hay {len(ficheros)}")

    sin_partido = set()
    provincias = {}
    for f in ficheros:
        datos = cargar(f)
        cod_prov = f.name.split("-")[1]
        municipios = []
        for m in datos["mapa"]:
            if m["codigo"][:2] != cod_prov or len(m["codigo"]) != 5:
                raise SystemExit(f"Municipio {m['codigo']!r} fuera de su provincia en {f.name}")
            e = m["escrutinio"]
            validos = e["votosValidos"]["pro"]
            res = []
            for p in e["partidos"]:
                votos = p["votos"]["pro"]
                if p["codigo"] == "00" or not votos:
                    continue
                siglas = siglas_de[p["codigo"]]["siglas"]
                pid = SIGLAS.get(siglas)
                if pid is None or pid not in ids:
                    sin_partido.add(siglas)
                    continue
                res.append({"partido": pid, "nombre": siglas, "votos": votos,
                            "voto": round(100 * votos / validos, 2) if validos else 0.0})
            res.sort(key=lambda r: -r["votos"])
            municipios.append({
                "ine": m["codigo"], "censo": m["censoNoche"],
                "participacion": e["participacion"]["pro"],
                "votosValidos": validos, "resultados": res,
            })
        municipios.sort(key=lambda x: x["ine"])
        provincias[INE[cod_prov]] = municipios

    if sin_partido:
        raise SystemExit("Siglas sin partido en SIGLAS (añádelas en "
                         f"convertir_resultados.py): {sorted(sin_partido)}")

    destino = RAIZ / "data/municipios" / ELECCION
    destino.mkdir(parents=True, exist_ok=True)
    for prov, municipios in provincias.items():
        salida = {
            "eleccion": ELECCION, "provincia": prov, "estado": "provisional",
            "nota": ("Recuento provisional de la noche electoral (Ministerio del "
                     "Interior), por municipio. Los resultados oficiales son los "
                     "que publique la Junta Electoral."),
            "fuentes": [{"nombre": "Ministerio del Interior: resultados provisionales",
                         "url": "https://resultados.29neleccionesgenerales.es/",
                         "tipo": "oficial"}],
            "municipios": municipios,
        }
        (destino / f"{prov}.json").write_text(
            json.dumps(salida, ensure_ascii=False, separators=(",", ":")) + "\n",
            encoding="utf-8")
    total = sum(len(m) for m in provincias.values())
    print(f"data/municipios/{ELECCION}/: {len(provincias)} provincias, {total} municipios.")
    comprobar(provincias)


def comprobar(provincias):
    """Suma por partido de los municipios frente a data/elecciones.json."""
    eleccion = next(e for e in cargar(RAIZ / "data/elecciones.json")["elecciones"]
                    if e["id"] == ELECCION)
    distintas = 0
    for p in eleccion["provincias"]:
        esperado = defaultdict(int)
        for r in p["resultados"]:
            esperado[r["partido"]] += r["votos"]
        sumado = defaultdict(int)
        validos = 0
        for m in provincias[p["id"]]:
            validos += m["votosValidos"]
            for r in m["resultados"]:
                sumado[r["partido"]] += r["votos"]
        dif = {k: sumado[k] - esperado[k] for k in set(esperado) | set(sumado)
               if sumado[k] != esperado[k]}
        if dif or validos != p["votosValidos"]:
            distintas += 1
            print(f"  {p['id']}: válidos {validos - p['votosValidos']:+d}, "
                  f"partidos {dict(sorted(dif.items()))}")
    print(f"Comprobación: {52 - distintas} de 52 provincias cuadran exactas "
          "con data/elecciones.json.")


if __name__ == "__main__":
    main()
