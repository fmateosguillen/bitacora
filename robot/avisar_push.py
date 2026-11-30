"""Manda avisos al móvil (Firebase Cloud Messaging, gratis) de los hechos nuevos.

Se ejecuta en GitHub Actions cada vez que cambia data/bitacora.json en main
(es decir, cuando se aprueba una entrada del robot). Compara la versión
anterior con la nueva y avisa de los hechos que no estaban, solo si son
recientes (para no avisar al cargar datos antiguos).

Cada aviso va a una «condición» de temas. La app se apunta a los temas según
lo que la persona elige en Ajustes (ver lib/avisos_push.dart):
  t_<tipo>      tipo de aviso
  z_todo/z_<id> zona
  p_<partido>   partidos que sigue (para las noticias de partidos)

Uso:
  python3 robot/avisar_push.py ANTES DESPUES   (commits de git)
  python3 robot/avisar_push.py --prueba        (aviso de prueba)
Opciones: --seco (no manda nada, solo enseña lo que mandaría).

Necesita el secreto FCM_CUENTA_SERVICIO (el JSON de la cuenta de servicio de
Firebase). Sin él, no hace nada.
"""

import datetime as dt
import json
import os
import re
import subprocess
import sys

TIPOS = {"ley", "boe", "gobierno", "elecciones", "votacion", "promesa", "partidos"}
MAX_AVISOS = 5  # por ejecución, para no saturar
DIAS_RECIENTE = 2
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Canal de Android de cada tipo (los crea MainActivity.kt) y etiqueta corta
# que va delante del título para saber de un vistazo de qué va el aviso.
CANAL = {"ley": "leyes", "votacion": "leyes", "boe": "boe", "gobierno": "gobierno",
         "elecciones": "gobierno", "promesa": "promesas", "partidos": "partidos"}
ETIQUETA = {"ley": "Ley", "votacion": "Votación", "boe": "BOE", "gobierno": "Gobierno",
            "elecciones": "Elecciones", "promesa": "Promesa", "partidos": "Partidos"}


def _siglas():
    try:
        with open(os.path.join(RAIZ, "data", "congreso.json"), encoding="utf-8") as f:
            return {p["id"]: p["nombre"] for p in json.load(f)["partidos"]}
    except (OSError, ValueError, KeyError):
        return {}


def _territorios():
    try:
        with open(os.path.join(RAIZ, "lib", "territorios.dart"), encoding="utf-8") as f:
            txt = f.read()
    except OSError:
        return {}
    return dict(re.findall(r"(?:Comunidad|Territorio)\('([^']+)', '([^']+)'", txt))


SIGLAS = _siglas()
ZONAS = _territorios()


def contexto(h):
    """«PSOE, PP · Andalucía»: partidos y zona, si los hay."""
    ps = [SIGLAS.get(p, p.upper()) for p in h.get("partidos", [])[:3]]
    zs = [ZONAS.get(z, z) for z in (h.get("territorios") or []) if z != "estado"][:2]
    return " · ".join(x for x in (", ".join(ps), ", ".join(zs)) if x)


def limpio(s):
    return re.sub(r"[^a-zA-Z0-9_.~-]", "_", s)


def hechos_de(commit):
    try:
        txt = subprocess.run(
            ["git", "show", f"{commit}:data/bitacora.json"],
            capture_output=True, text=True, check=True,
        ).stdout
    except subprocess.CalledProcessError:
        return {}
    d = json.loads(txt)
    r = {}
    for e in d.get("entradas", []):
        for h in e.get("hechos", []):
            h = dict(h)
            h.setdefault("fecha", e.get("fecha", ""))
            r[h["id"]] = h
    return r


def condicion(h):
    tipo = h.get("tipo", "")
    if tipo not in TIPOS:
        return None
    if tipo == "partidos":
        ps = [f"'p_{limpio(p)}' in topics" for p in h.get("partidos", [])[:4]]
        if not ps:
            return None
        return f"'t_partidos' in topics && ({' || '.join(ps)})"
    zonas = ["'z_todo' in topics"] + [
        f"'z_{limpio(z)}' in topics" for z in (h.get("territorios") or ["estado"])[:3]
    ]
    return f"'t_{tipo}' in topics && ({' || '.join(zonas)})"


def corto(s, n):
    s = " ".join((s or "").split())
    return s if len(s) <= n else s[: n - 1].rstrip() + "…"


def mensaje(cond, titulo, cuerpo, id_, canal="app"):
    return {
        "message": {
            "condition": cond,
            "notification": {"title": corto(titulo, 90), "body": corto(cuerpo, 240)},
            "data": {"id": id_},
            "android": {
                "priority": "high",
                "ttl": "86400s",  # si el móvil está apagado más de un día, ya no avisa
                "notification": {
                    "icon": "ic_aviso",
                    "color": "#C9A227",
                    "channel_id": canal,
                    "tag": id_,
                    "visibility": "PUBLIC",
                },
            },
        }
    }


def mensaje_hecho(cond, h):
    tipo = h.get("tipo", "")
    titulo = f"{ETIQUETA.get(tipo, 'Bitácora')}: {h.get('titulo', '')}"
    ctx = contexto(h)
    cuerpo = f"{ctx}. {h.get('resumen', '')}" if ctx else h.get("resumen", "")
    return mensaje(cond, titulo, cuerpo, h["id"], CANAL.get(tipo, "app"))


def enviar(mensajes, seco):
    if seco:
        for m in mensajes:
            print(json.dumps(m, ensure_ascii=False))
        return
    cuenta = os.environ.get("FCM_CUENTA_SERVICIO", "").strip()
    if not cuenta:
        print("Sin FCM_CUENTA_SERVICIO: no se manda ningún aviso.")
        return
    from google.auth.transport.requests import AuthorizedSession
    from google.oauth2 import service_account

    info = json.loads(cuenta)
    cred = service_account.Credentials.from_service_account_info(
        info, scopes=["https://www.googleapis.com/auth/firebase.messaging"]
    )
    s = AuthorizedSession(cred)
    url = f"https://fcm.googleapis.com/v1/projects/{info['project_id']}/messages:send"
    fallos = 0
    for m in mensajes:
        r = s.post(url, json=m, timeout=30)
        print(r.status_code, m["message"]["notification"]["title"])
        if r.status_code != 200:
            fallos += 1
            print(r.text[:500])
    if fallos:
        sys.exit(1)


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    seco = "--seco" in sys.argv
    if "--prueba" in sys.argv:
        enviar([mensaje(
            "'t_ley' in topics || 't_gobierno' in topics || 't_boe' in topics",
            "Prueba de avisos de Bitácora",
            "Si ves esto, los avisos al móvil funcionan.",
            "prueba",
        )], seco)
        return
    antes, despues = args
    viejos = hechos_de(antes) if not re.fullmatch(r"0+", antes) else {}
    nuevos = hechos_de(despues)
    hoy = dt.datetime.now(dt.timezone(dt.timedelta(hours=1))).date()
    limite = (hoy - dt.timedelta(days=DIAS_RECIENTE)).isoformat()
    candidatos = [
        h for i, h in nuevos.items()
        if i not in viejos and str(h.get("fecha", "")) >= limite
    ]
    mensajes = []
    for h in candidatos[:MAX_AVISOS]:
        c = condicion(h)
        if c:
            mensajes.append(mensaje_hecho(c, h))
    print(f"{len(candidatos)} hechos nuevos recientes, {len(mensajes)} avisos.")
    if mensajes:
        enviar(mensajes, seco)


if __name__ == "__main__":
    main()
