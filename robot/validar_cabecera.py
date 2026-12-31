#!/usr/bin/env python3
"""Comprueba un cambio de la cabecera del Gobierno antes de publicarlo solo.

Uso: python3 robot/validar_cabecera.py DIA data/gobierno.json NUEVA.json

- DIA: la fecha de la rama (robot/DIA-cabecera).
- data/gobierno.json: la versión que hay ahora en main.
- NUEVA.json: la versión que propone el robot.

Las fases son siempre las mismas y en el mismo orden: solo pueden cambiar su
estado, su fecha y su explicación. Todo cambio necesita fuentes nuevas que
cumplan la regla de oro: una oficial o tres medios distintos. Si cambian el
presidente o la situación del Gobierno, hace falta una fuente oficial nueva.
Si algo falla, escribe los motivos y termina con código 1: entonces la
propuesta espera a que Javi la revise.

Este archivo se ejecuta siempre desde main, nunca desde la rama del robot.
Con --sin-enlaces no mira si los enlaces existen (para probar en la nube).
"""
import json
import re
import sys
from datetime import date, datetime
from pathlib import Path

from validar_entrada import (PROHIBIDAS, dominio, enlace_vivo, es_espanol,
                             es_oficial, medio)

GENERALES = ("estado", "titulo", "presidente", "explicacion")
CAMPOS = {"actualizado", "fases", "fuentes", *GENERALES}
CAMPOS_FASE = {"id", "nombre", "estado", "fecha", "explicacion"}


def es_texto(v: object) -> bool:
    return isinstance(v, str) and bool(v.strip())


def comprobar(dia: str, vieja: dict, nueva: object, enlaces: bool) -> list[str]:
    if not isinstance(nueva, dict) or set(nueva) != CAMPOS:
        return ["La cabecera no tiene los campos de siempre."]
    errores = []
    for c in ("actualizado", *GENERALES):
        if not es_texto(nueva[c]):
            errores.append(f"«{c}» está vacío o no es un texto.")
    if errores:
        return errores
    try:
        if datetime.fromisoformat(nueva["actualizado"]).date().isoformat() != dia:
            errores.append(f"«actualizado» debe llevar la fecha de hoy ({dia}).")
    except ValueError:
        errores.append("«actualizado» no es una fecha válida.")

    # Fases: las mismas, en orden, hechas → actual → pendientes.
    fases = nueva["fases"]
    if (not isinstance(fases, list)
            or any(not isinstance(f, dict) or set(f) != CAMPOS_FASE for f in fases)
            or [(f["id"], f["nombre"]) for f in fases]
            != [(f["id"], f["nombre"]) for f in vieja["fases"]]):
        return errores + ["Las fases no son las de siempre (mismo orden, nombre y campos)."]
    orden = {"hecho": 0, "actual": 1, "pendiente": 2}
    estados = [f["estado"] for f in fases]
    if any(not isinstance(e, str) or e not in orden for e in estados):
        errores.append("Hay una fase con un estado que no existe.")
    else:
        if estados != sorted(estados, key=orden.get):
            errores.append("Las fases deben ir en orden: hechas, la actual y pendientes.")
        if estados.count("actual") > 1 or (
                "actual" not in estados and "pendiente" in estados):
            errores.append("Debe haber una sola fase actual.")
        for a, b in zip(vieja["fases"], fases):
            if orden[b["estado"]] > orden[a["estado"]]:
                errores.append(f"La fase «{a['nombre']}» vuelve atrás.")
    for f in fases:
        pre = f"Fase «{f['nombre']}»: "
        if not es_texto(f["explicacion"]) or len(f["explicacion"].strip()) < 10:
            errores.append(pre + "le falta la explicación.")
        fecha = None
        if f["fecha"] is not None:
            try:
                if not re.fullmatch(r"\d{4}-\d\d-\d\d", str(f["fecha"])):
                    raise ValueError
                fecha = date.fromisoformat(f["fecha"])
            except ValueError:
                errores.append(pre + "la fecha no es válida (AAAA-MM-DD).")
                continue
        if f["estado"] == "hecho" and (fecha is None or fecha.isoformat() > dia):
            errores.append(pre + "está hecha, pero no tiene fecha o es futura.")

    texto = " ".join([nueva["titulo"], nueva["explicacion"]]
                     + [str(f["explicacion"]) for f in fases]).lower()
    for p in PROHIBIDAS:
        if p in texto:
            errores.append(f"Usa una expresión que la guía prohíbe: «{p}».")

    # Fuentes: se conservan las que había y las nuevas cumplen la regla de oro.
    fuentes = nueva["fuentes"]
    if not isinstance(fuentes, list) or any(
            not isinstance(f, dict) or set(f) != {"nombre", "url", "tipo"}
            or not all(es_texto(v) for v in f.values()) for f in fuentes):
        return errores + ["Hay una fuente sin nombre, enlace o tipo."]
    generales = any(nueva[c] != vieja[c] for c in GENERALES)
    if not generales and any(f not in fuentes for f in vieja["fuentes"]):
        errores.append("Quita o cambia fuentes que ya estaban.")
    antes = {f["url"] for f in vieja["fuentes"]}
    oficiales, medios = 0, set()
    for f in fuentes:
        if f in vieja["fuentes"]:
            continue
        url, d = f["url"], dominio(f["url"])
        if not url.startswith("https://") or not d:
            errores.append(f"Enlace no válido: {url}")
            continue
        if not es_espanol(d):
            errores.append(f"Fuente que no consta como española: {d}")
        if f["tipo"] == "oficial" and not es_oficial(d):
            errores.append(f"{d} está marcada como oficial y no es un organismo oficial.")
        elif f["tipo"] not in ("oficial", "prensa"):
            errores.append(f"La fuente {url} tiene un tipo no válido.")
        elif url not in antes:
            if f["tipo"] == "oficial":
                oficiales += 1
            else:
                medios.add(medio(f, d))
        if enlaces and not enlace_vivo(url):
            errores.append(f"El enlace no existe (404 o web caída): {url}")

    if generales or fases != vieja["fases"]:
        if not oficiales and len(medios) < 3:
            errores.append("El cambio necesita fuentes nuevas: una oficial o tres medios "
                           f"distintos (hay {len(medios)}).")
    else:
        errores.append("No cambia nada de la cabecera.")
    if any(nueva[c] != vieja[c] for c in ("estado", "presidente")) and not oficiales:
        errores.append("Cambiar el presidente o la situación del Gobierno necesita una "
                       "fuente oficial nueva (BOE, Congreso, Casa Real…).")
    return errores


def main() -> int:
    if len(sys.argv) < 4:
        print(__doc__)
        return 2
    vieja = json.loads(Path(sys.argv[2]).read_text(encoding="utf-8"))
    try:
        nueva = json.loads(Path(sys.argv[3]).read_text(encoding="utf-8"))
    except json.JSONDecodeError as e:
        print(f"- El archivo no es un JSON válido: {e}")
        return 1
    errores = comprobar(sys.argv[1], vieja, nueva, "--sin-enlaces" not in sys.argv)
    print("\n".join(f"- {e}" for e in errores) or "Todo correcto.")
    return 1 if errores else 0


if __name__ == "__main__":
    sys.exit(main())
