"""Plan B del robot diario: redacta la entrada del día con Claude Haiku.

Solo se usa si el plan A (la tarea diaria en la nube) no ha dejado su
propuesta. Trabaja únicamente con el BOE del día (robot/bruto/AAAA-MM-DD.json),
así que todo lo que escribe lleva sello «oficial» y enlace al BOE.

Tope de gasto, por partida doble:
1. Este script lleva la cuenta en robot/gasto.json y no hace nada si el mes ya
   ha gastado LIMITE_USD.
2. La cuenta de la API se paga con créditos de prepago sin recarga automática,
   así que nunca se puede cobrar más de lo cargado.

Uso: python robot/plan_b.py AAAA-MM-DD   (necesita ANTHROPIC_API_KEY)
Sale con código 0 y sin cambios si no hay nada que hacer.
"""

import datetime as dt
import json
import os
import re
import sys
from pathlib import Path

import anthropic

RAIZ = Path(__file__).resolve().parent.parent
MODELO = "claude-haiku-5-5"
# Precio de Haiku 5.5 (dólares por millón de tokens), con margen de seguridad
# del doble sobre la tarifa publicada (0,10 entrada / 0,50 salida).
PRECIO_ENTRADA = 0.20
PRECIO_SALIDA = 1.00
LIMITE_USD = 1.50  # al mes; por debajo de 2 € con margen
MAX_HECHOS = 5
# Códigos de salida que el workflow convierte en avisos para Javi.
SALIDA_SIN_CREDITOS = 3
SALIDA_TOPE = 4
SALIDA_CLAVE = 5
TIPOS = {"elecciones", "gobierno", "partidos", "ley", "boe", "votacion"}


def leer(ruta: str):
    return json.loads((RAIZ / ruta).read_text(encoding="utf-8"))


def ids_territorios() -> set[str]:
    dart = (RAIZ / "lib" / "territorios.dart").read_text(encoding="utf-8")
    return {"estado", *re.findall(r"(?:Territorio|Comunidad)\(\s*'([a-z-]+)'", dart)}


def ids_temas() -> set[str]:
    t = leer("data/temas.json")
    r = set()
    for tm in t["temas"]:
        r.add(tm["id"])
        r.update(s["id"] for s in tm.get("subtemas", []))
    return r


class Gasto:
    def __init__(self, mes: str):
        self.ruta = RAIZ / "robot" / "gasto.json"
        self.datos = (
            json.loads(self.ruta.read_text(encoding="utf-8"))
            if self.ruta.exists()
            else {}
        )
        self.mes = mes

    @property
    def total(self) -> float:
        return self.datos.get(self.mes, {}).get("usd", 0.0)

    def sumar(self, usage):
        usd = (
            usage.input_tokens * PRECIO_ENTRADA + usage.output_tokens * PRECIO_SALIDA
        ) / 1_000_000
        m = self.datos.setdefault(self.mes, {"usd": 0.0, "llamadas": 0})
        m["usd"] = round(m["usd"] + usd, 6)
        m["llamadas"] += 1
        self.ruta.write_text(
            json.dumps(self.datos, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )

    def queda(self) -> bool:
        return self.total < LIMITE_USD


def pedir(cliente, gasto: Gasto, sistema: str, texto: str, max_tokens: int):
    if not gasto.queda():
        print(f"Tope mensual alcanzado ({gasto.total:.2f} $). Paro.")
        sys.exit(SALIDA_TOPE)
    try:
        r = cliente.messages.create(
            model=MODELO,
            max_tokens=max_tokens,
            system=sistema,
            messages=[{"role": "user", "content": texto}],
        )
    except anthropic.AuthenticationError:
        print("La clave ANTHROPIC_API_KEY no es válida.")
        sys.exit(SALIDA_CLAVE)
    except anthropic.APIStatusError as e:
        if "credit" in str(e).lower():
            print("La cuenta de la API no tiene créditos.")
            sys.exit(SALIDA_SIN_CREDITOS)
        raise
    gasto.sumar(r.usage)
    salida = "".join(b.text for b in r.content if b.type == "text")
    m = re.search(r"\{.*\}", salida, re.S)
    if not m:
        raise SystemExit("La respuesta no trae JSON. No publico nada.")
    return json.loads(m.group(0))


def main():
    dia = sys.argv[1] if len(sys.argv) > 1 else dt.date.today().isoformat()
    bruto_ruta = RAIZ / "robot" / "bruto" / f"{dia}.json"
    if not bruto_ruta.exists():
        print(f"No hay BOE recogido para {dia}. Nada que hacer.")
        return
    bitacora = leer("data/bitacora.json")
    if any(e["fecha"] == dia for e in bitacora["entradas"]):
        print(f"Ya hay entrada del {dia}. Nada que hacer.")
        return
    items = json.loads(bruto_ruta.read_text(encoding="utf-8"))["items"]
    if not items:
        print("El BOE de hoy no trae nada de interés general.")
        return

    gasto = Gasto(dia[:7])
    cliente = anthropic.Anthropic()
    guia = (RAIZ / "robot" / "GUIA-REDACCION.md").read_text(encoding="utf-8")
    sistema = (
        "Eres el redactor de Bitácora, una app que explica la política española "
        "en lenguaje llano. Sigue al pie de la letra esta guía:\n\n" + guia
    )

    # 1. Elegir lo importante, solo con los títulos (barato).
    lista = "\n".join(
        f"- {it['id']} | {it['departamento']} | {it['titulo']}" for it in items
    )
    eleccion = pedir(
        cliente,
        gasto,
        sistema,
        "Este es el BOE de hoy. Según el apartado 6 de la guía, elige como máximo "
        f"{MAX_HECHOS} disposiciones que de verdad importan a la gente. Si ninguna "
        'importa, devuelve una lista vacía. Responde solo con JSON: {"elegidos": '
        '["BOE-A-…"]}\n\n' + lista,
        400,
    )
    por_id = {it["id"]: it for it in items}
    elegidos = [por_id[i] for i in eleccion.get("elegidos", []) if i in por_id]
    elegidos = elegidos[:MAX_HECHOS]
    if not elegidos:
        print("Nada relevante hoy en el BOE.")
        return

    # 2. Redactar cada hecho con el texto de la norma.
    temas = sorted(ids_temas())
    territorios = sorted(ids_territorios())
    partidos = [p["id"] for p in leer("data/congreso.json")["partidos"]]
    textos = "\n\n".join(
        f"### {it['id']}\nDepartamento: {it['departamento']}\nTítulo: {it['titulo']}"
        f"\nTexto (inicio): {it.get('texto', '')}"
        for it in elegidos
    )
    peticion = (
        f"Fecha de hoy: {dia}. Redacta un hecho por cada disposición, siguiendo la "
        "guía. Usa solo lo que dice el texto: si algo no aparece, no lo pongas.\n"
        f"Temas permitidos: {', '.join(temas)}\n"
        f"Territorios permitidos: {', '.join(territorios)}\n"
        f"Partidos permitidos: {', '.join(partidos)}\n\n"
        "Responde solo con JSON con esta forma:\n"
        '{"resumen": "1 o 2 frases con lo más importante del día", "hechos": [{'
        '"boe": "BOE-A-…", "id": "AAAA-MM-DD-palabra", "tipo": "boe|ley|gobierno", '
        '"titulo": "", "resumen": "", "queSignifica": "", "temas": [], '
        '"subtemas": [], "etiquetas": [], "partidos": [], "territorios": ["estado"]}]}'
        "\n\n" + textos
    )
    res = pedir(cliente, gasto, sistema, peticion, 4000)

    # 3. Comprobar todo antes de tocar los datos.
    validos = set(temas)
    hechos = []
    for h in res.get("hechos", []):
        it = por_id.get(h.get("boe", ""))
        if not it:
            continue
        if h.get("tipo") not in TIPOS:
            h["tipo"] = "boe"
        hecho = {
            "id": re.sub(r"[^a-z0-9-]", "", h.get("id", "").lower())
            or f"{dia}-{it['id'].lower()}",
            "tipo": h["tipo"],
            "partidos": [p for p in h.get("partidos", []) if p in partidos],
            "titulo": h.get("titulo", "").strip(),
            "resumen": h.get("resumen", "").strip(),
            "queSignifica": h.get("queSignifica", "").strip(),
            "sello": "oficial",
            # El enlace lo ponemos nosotros: el modelo nunca escribe URLs.
            "fuentes": [
                {
                    "nombre": f"BOE: {it['titulo'][:140]}",
                    "url": it["url"] or it["pdf"],
                    "tipo": "oficial",
                }
            ],
            "temas": [t for t in h.get("temas", []) if t in validos][:3],
            "subtemas": [t for t in h.get("subtemas", []) if t in validos],
            "etiquetas": [str(e) for e in h.get("etiquetas", [])][:8],
            # El plan B no elige dibujo: mejor ninguno que uno que no encaje.
            "dibujo": "ninguno",
            "territorios": [t for t in h.get("territorios", []) if t in territorios]
            or ["estado"],
        }
        if not (hecho["titulo"] and hecho["resumen"] and hecho["queSignifica"]):
            continue
        # Etiqueta todos los partidos que se nombran (lo exige un test).
        congreso = leer("data/congreso.json")["partidos"]
        txt = " ".join([hecho["titulo"], hecho["resumen"], hecho["queSignifica"]])
        for x in congreso:
            for n in {x["nombre"], x.get("nombreLargo", "")}:
                if len(n) >= 2 and re.search(
                    r"(?<![\w-])" + re.escape(n) + r"(?![\w-])", txt
                ):
                    if x["id"] not in hecho["partidos"]:
                        hecho["partidos"].append(x["id"])
                    break
        orden = [x["id"] for x in congreso]
        hecho["partidos"].sort(key=orden.index)
        if not hecho["id"].startswith(dia):
            hecho["id"] = f"{dia}-{hecho['id']}"
        hechos.append(hecho)
    if not hechos:
        print("El modelo no devolvió hechos válidos. No publico nada.")
        return

    numero = max(e["numero"] for e in bitacora["entradas"]) + 1
    bitacora["entradas"].insert(
        0,
        {
            "fecha": dia,
            "numero": numero,
            "resumen": res.get("resumen", "").strip() or hechos[0]["titulo"],
            "hechos": hechos,
        },
    )
    bitacora["actualizado"] = dt.datetime.now(dt.timezone.utc).isoformat(
        timespec="seconds"
    )
    (RAIZ / "data" / "bitacora.json").write_text(
        json.dumps(bitacora, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(
        f"Entrada nº {numero} con {len(hechos)} hechos. "
        f"Gasto del mes: {gasto.total:.4f} $ de {LIMITE_USD} $."
    )


if __name__ == "__main__":
    if not os.environ.get("ANTHROPIC_API_KEY"):
        print("Plan B sin activar (no hay ANTHROPIC_API_KEY). Nada que hacer.")
        sys.exit(0)
    main()
