"""Genera los dibujos a tinta de las noticias (assets/dibujos/).

Son dibujos propios, hechos con código: no hay fotos, licencias ni IA de
imágenes. Cada uno se guarda como una máscara (solo tinta y transparencia) y
la app la tiñe con el color del texto, así vale igual de día que de noche.

    python robot/dibujos/generar_dibujos.py /tmp/dibujos.html
    node robot/dibujos/capturar.js /tmp/dibujos.html /tmp/dibujos
    python robot/dibujos/generar_dibujos.py --mascaras /tmp/dibujos

El segundo paso necesita Playwright y el tercero, Pillow. Para añadir una
variante de un tema basta con otra función en DIBUJOS («tema-2», «tema-3»…) y
subir el número en lib/widgets/ilustracion.dart.
"""

import math
import random
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent.parent
ANCHO, ALTO = 720, 300
SUELO = 262


def trama(id_, angulo, paso, grosor=1.3):
    return (f'<pattern id="{id_}" width="{paso}" height="{paso}" '
            f'patternUnits="userSpaceOnUse" patternTransform="rotate({angulo})">'
            f'<line x1="0" y1="0" x2="0" y2="{paso}" stroke="#000" '
            f'stroke-width="{grosor}"/></pattern>')


DEFS = ('<svg width="0" height="0" style="position:absolute"><defs>'
        + trama("h1", 45, 7) + trama("h2", 45, 4.5) + trama("h3", -45, 6)
        + trama("hv", 90, 6, 1.1)
        + '<filter id="mano" x="-5%" y="-5%" width="110%" height="110%">'
        '<feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="3" seed="7"/>'
        '<feDisplacementMap in="SourceGraphic" scale="5" xChannelSelector="R" '
        'yChannelSelector="G"/></filter></defs></svg>')

H1, H2, H3, HV = "url(#h1)", "url(#h2)", "url(#h3)", "url(#hv)"
TINTA = "#000"


def P(d, f="none", w=2.6):
    return (f'<path d="{d}" fill="{f}" stroke="#000" stroke-width="{w}" '
            'stroke-linejoin="round" stroke-linecap="round"/>')


def poly(d, f="none", w=2.6):
    """Forma opaca (tapa lo de detrás), con su trama y su contorno."""
    s = f'<path d="{d}" fill="#fff"/>'
    if f != "none":
        s += f'<path d="{d}" fill="{f}"/>'
    return s + P(d, w=w)


def rect(x, y, w, h):
    return f"M{x} {y}h{w}v{h}h{-w}z"


def circ(x, y, r, ry=None):
    ry = ry or r
    return f"M{x - r} {y}a{r} {ry} 0 1 0 {2 * r} 0a{r} {ry} 0 1 0 {-2 * r} 0z"


def giro(s, a, x, y):
    return f'<g transform="rotate({a} {x} {y})">{s}</g>'


def pt(cx, cy, r, a):
    return f"{cx + r * math.cos(a):.1f} {cy + r * math.sin(a):.1f}"


def suelo(y=SUELO):
    return P(f"M60 {y}H660") + "".join(
        P(f"M{random.randint(70, 560)} {y + random.randint(7, 24)}"
          f"h{random.randint(25, 90)}", w=1.4) for _ in range(14))


def cielo():
    return "".join(P(f"M{x} {y}q{n / 4} -7 {n / 2} 0t{n / 2} 0", w=1.5)
                   for x, y, n in [(80, 60, 90), (110, 70, 120), (95, 80, 60),
                                   (540, 48, 100), (570, 58, 80), (520, 68, 130)])


def rayos(cx, cy, r, a0=195, a1=345, n=16):
    o = ""
    for i in range(n):
        a = math.radians(a0 + (a1 - a0) * i / (n - 1))
        o += P(f"M{pt(cx, cy, r, a)}L{pt(cx, cy, r + (34 if i % 2 else 20), a)}", w=1.3)
    return o


def renglones(x, y, w, n, paso=12, grosor=1.6):
    return "".join(P(f"M{x} {y + i * paso}h{w * (0.6 if i == n - 1 else 1):.0f}", w=grosor)
                   for i in range(n))


def monedas(x, y, n, r=30):
    o = ""
    for i in range(n):
        yy = y - i * 13
        o += poly(f"M{x - r} {yy}v-13a{r} 9 0 0 1 {2 * r} 0v13a{r} 9 0 0 1 {-2 * r} 0z", HV, 2)
        o += poly(circ(x, yy - 13, r, 9), w=2)
    return o + P(circ(x, y - n * 13, r - 9, 5), w=1.4)


def pluma(x, y, a=0):
    s = poly(f"M{x} {y}q10 -70 70 -120q8 60 -50 100z", H2, 2.2)
    s += P(f"M{x - 12} {y + 22}L{x + 60} {y - 108}", w=2.4)
    return giro(s, a, x, y)


# ---------------------------------------------------------------- Justicia

def justicia_1():  # balanza
    o = rayos(360, 190, 150) + suelo()
    o += poly("M352 80h16l5 150h-26z", H2) + poly("M300 262q8 -30 60 -32q52 2 60 32z", H1)
    o += P("M206 92Q283 62 360 84Q437 62 514 92Q437 76 360 98Q283 76 206 92z", TINTA)
    o += poly(circ(360, 63, 15), H2)
    for x in (206, 514):
        o += P(f"M{x} 92L{x - 52} 188M{x} 92L{x + 52} 188M{x} 92V188", w=1.6)
        o += poly(f"M{x - 60} 188h120q-10 36 -60 36t-60 -36z", H1)
        o += P(f"M{x + 10} 219q38 -5 44 -28", w=5)
    return o


def justicia_2():  # expedientes atados (en España los jueces no usan mazo)
    o = cielo() + suelo()
    for x, y, w, f in ((226, 214, 268, H1), (240, 166, 250, H3), (222, 118, 262, H1)):
        o += poly(rect(x, y, w, 48), f)
        o += poly(rect(x + 10, y + 9, w - 10, 30), w=1.8)
        o += "".join(P(f"M{x + 14} {y + 14 + i * 5}h{w - 18}", w=1) for i in range(5))
        o += poly(rect(x + w * .62, y, 16, 48), H2, 2)
    o += poly("M222 118l34 -34h262l-34 34z") + poly("M384 118l34 -34h16l-34 34z", H2, 2)
    o += P("M300 104h64M310 96h48", w=3)
    o += poly("M409 98q-34 -34 -44 -12q-2 18 44 12z", H2, 2.2)
    return o + poly("M409 98q34 -34 48 -12q2 18 -48 12z", H2, 2.2) + P("M409 98l-14 22M409 98l20 22", w=4)


def justicia_3():  # libro de leyes abierto y pluma
    o = cielo() + suelo()
    o += poly("M170 242L190 100H530L550 242z", H2)
    o += poly("M360 116Q290 84 200 100L184 234Q290 214 360 244z")
    o += poly("M360 116Q430 84 520 100L536 234Q430 214 360 244z")
    o += P("M360 116V244", w=3.2)
    for i in range(8):
        y = 122 + i * 13
        o += P(f"M{212 - i * 1.5:.0f} {y}q70 -12 128 8", w=1.6)
        if i < 6:
            o += P(f"M{380} {y + 8}q60 -20 {128 + i} -8", w=1.6)
    o += P("M212 108h30", w=5) + poly("M344 240l0 34l10 -8l10 8l0 -34z", H2)
    return o + pluma(440, 214, 8)


# ---------------------------------------------------------------- Gobierno

def gobierno_1():  # timón
    cx, cy = 360, 148
    o = "".join(P(f"M{x} {y}q9 -7 18 0t18 0", w=1.2)
                for y in range(40, 290, 26) for x in range(40 + (y % 52), 670, 74)
                if abs(x + 18 - cx) > 165)
    for i in range(8):
        a = math.pi / 4 * i + math.pi / 8
        s = poly(f"M{cx + 22} {cy - 6}h94v12h-94z", HV, 2)
        s += poly(f"M{cx + 98} {cy - 7}h20q20 -5 28 7q-8 12 -28 7h-20z", H1, 2.2)
        o += giro(s, math.degrees(a), cx, cy)
    aro = circ(cx, cy, 100) + circ(cx, cy, 78)
    o += f'<path d="{aro}" fill="#fff" fill-rule="evenodd"/>'
    o += f'<path d="{aro}" fill="{H1}" fill-rule="evenodd"/>' + P(aro)
    o += P(circ(cx, cy, 89), w=1.3)
    return o + poly(circ(cx, cy, 26), H2) + poly(circ(cx, cy, 10))


def gobierno_2():  # cartera de ministro
    o = cielo() + suelo()
    o += P("M310 108v-22q0 -14 14 -14h72q14 0 14 14v22", w=9)
    o += '<path d="M310 108v-22q0 -14 14 -14h72q14 0 14 14v22" fill="none" stroke="#fff" stroke-width="3"/>'
    o += poly("M208 108h304q12 0 12 12v142H196V120q0 -12 12 -12z", H1)
    o += poly("M196 120q0 -12 12 -12h304q12 0 12 12v44q-80 34 -164 34t-164 -34z")
    o += P("M206 164q76 24 154 24t154 -24", w=1.4)
    o += poly(rect(336, 178, 48, 40), H2) + poly(circ(360, 193, 6), TINTA) + P("M360 193v14", w=4)
    for x in (236, 484):
        o += poly(rect(x - 9, 108, 18, 150), HV, 2)
    return o


def gobierno_3():  # decreto con sello de lacre
    o = suelo()
    o += poly("M226 40H470q18 0 18 18t-18 18H452V262H208V58q0 -18 18 -18z")
    o += poly("M452 76V58q0 -18 18 -18t18 18t-18 18z", H2)
    o += P("M250 74h150", w=6) + renglones(238, 100, 184, 7, 14)
    o += poly("M384 214l-14 52l20 -10l12 16l10 -52z", H1) + poly("M404 214l16 52l-20 -10z", H1)
    rim = "M" + "L".join(pt(398, 208, 32 if i % 2 else 27, math.pi * 2 * i / 24)
                         for i in range(24)) + "z"
    o += poly(rim, H2) + poly(circ(398, 208, 17)) + P("M390 208l6 7l11 -14", w=3)
    return o + poly(rect(520, 206, 60, 56), H1) + poly(rect(530, 194, 40, 12)) + pluma(548, 190, -4)


# ---------------------------------------------------------------- Cortes

def cortes_1():  # palacio con columnas
    o = cielo() + suelo()
    for bx in (130, 460):
        o += poly(rect(bx, 130, 130, 132))
        for i in range(3):
            for y in (150, 208):
                o += poly(rect(bx + 16 + i * 38, y, 20, 34), H2)
    o += poly(rect(250, 118, 220, 144), H2)
    for i in range(6):
        x = 262 + i * 36
        o += poly(rect(x, 124, 16, 118)) + P(f"M{x + 11} 130V238M{x + 13.5} 130V238M{x + 8} 130V238", w=1)
        o += P(f"M{x - 3} 124h22M{x - 3} 242h22")
    o += poly(rect(242, 106, 236, 16)) + poly("M236 106L360 52L484 106z")
    o += P("M262 99L360 62L458 99z", H1, 1.6)
    for i in range(3):
        o += poly(rect(250 - i * 8, 242 + i * 7, 220 + i * 16, 7))
    return o + P("M360 52V18") + poly("M360 18q14 -7 26 0t24 0v16q-12 7 -24 0t-26 0z", HV)


def cortes_2():  # hemiciclo
    cx, cy = 360, 256
    o = suelo()
    for f, r in enumerate((212, 180, 148, 116)):
        o += P(f"M{cx - r - 14} {cy}A{r + 14} {r + 14} 0 0 1 {cx + r + 14} {cy}", w=1.6)
        n = round(r / 9.2)
        for i in range(n):
            a = math.pi + math.pi * (i + .5) / n
            if abs(a - 1.5 * math.pi) < 9 / r or abs(abs(a - 1.5 * math.pi) - math.pi / 4) < 7 / r:
                continue
            x, y = cx + r * math.cos(a), cy + r * math.sin(a)
            o += giro(poly(f"M{x - 9:.1f} {y + 9:.1f}v-12q0 -7 9 -7t9 7v12z", H2, 1.8),
                      math.degrees(a) + 90, round(x, 1), round(y, 1))
    o += poly(rect(296, 226, 128, 36), H1) + poly(rect(288, 218, 144, 10))
    return o + poly(rect(334, 196, 52, 24), H2) + P("M352 196v-14M368 196v-14", w=2)


def cortes_3():  # tribuna con micrófonos
    o = rayos(360, 150, 150, 200, 340, 14) + suelo()
    o += poly("M278 132h164l-18 130H296z", H1) + poly("M314 156h92l-8 76h-76z")
    o += P(circ(360, 192, 24)) + P(circ(360, 192, 18), H2, 1.4)
    o += poly("M258 132l18 -26h168l18 26z") + poly("M306 126l8 -14h92l8 14z", w=1.8)
    for x, d in ((326, -16), (394, 16)):
        o += P(f"M{x} 106q0 -30 {d} -44", w=3)
        o += giro(poly(f"M{x + d - 8} 66v-24q0 -9 8 -9t8 9v24z", H2, 2.2), d, x + d, 64)
    return o + poly(rect(238, 250, 244, 12), HV)


# ---------------------------------------------------------------- El resto

def elecciones_1():  # urna
    o = cielo() + suelo()
    o += giro(poly(rect(312, 28, 100, 82)) + P("M312 28l50 40l50 -40"), -8, 360, 70)
    o += poly(rect(246, 112, 228, 150))
    o += P(rect(258, 124, 204, 126), w=1.4)
    for x, y, a in ((280, 214, -12), (340, 220, 7), (394, 210, -5), (308, 190, 16), (368, 186, -18)):
        o += giro(poly(rect(x, y, 54, 34), w=1.8) + P(f"M{x} {y}l27 18l27 -18", w=1.4), a, x + 27, y + 17)
    o += poly(rect(232, 98, 256, 20), H2) + P("M306 104h108", w=6)
    return o + P("M268 134v70M276 134v40", w=1.4)


def partidos_1():  # banderines iguales, sin color ni siglas
    o = cielo() + suelo()
    for i, x in enumerate((150, 270, 390, 510)):
        y = 60 if i % 2 else 78
        o += P(f"M{x} {SUELO}V{y - 14}", w=5) + poly(circ(x, y - 18, 6), TINTA)
        o += poly(f"M{x} {y}q26 -14 48 0t48 0v64q-26 14 -48 0t-48 0z", (H1, HV, H3, H2)[i])
    return o


def igualdad_1():  # dos símbolos sobre el mismo escalón
    o = suelo() + rayos(360, 170, 160, 205, 335, 14)
    o += poly(rect(180, 224, 360, 38), H1) + poly(rect(166, 212, 388, 14))
    for x, y in ((258, 108), (454, 168)):
        aro = circ(x, y, 40) + circ(x, y, 27)
        o += f'<path d="{aro}" fill="{H2}" fill-rule="evenodd"/>' + P(aro)
    o += poly("M252 148h12v20h18v12h-18v32h-12v-32h-18v-12h18z", H2, 2.2)
    o += poly("M478 135l33 -33h-24v-13h47v47h-13v-24l-33 33z", H2, 2.2)
    return o + poly(rect(328, 138, 56, 11), TINTA) + poly(rect(328, 162, 56, 11), TINTA)


def vivienda_1():
    o = cielo() + suelo()

    def casa(x, w, h, t):
        y = SUELO - h
        s = poly(rect(x, y, w, h)) + poly(rect(x + w * .72, y, w * .28, h), H1)
        s += poly(f"M{x - 12} {y}L{x + w / 2} {y - t}L{x + w + 12} {y}z", H2)
        n = max(1, h // 58)
        for r in range(n):
            for c in range(2):
                X, Y = x + 14 + c * w * .36, y + 16 + r * 54
                if r == n - 1 and c == 0:
                    s += poly(f"M{X} 262v-42q12 -14 24 0v42z", H2)
                else:
                    s += poly(rect(X, Y, 24, 30), H3) + P(f"M{X + 12} {Y}v30M{X - 4} {Y + 34}h32", w=1.6)
        return s
    o += poly(rect(250, 54, 22, 50), H1) + P("M260 48q-14 -14 4 -22t2 -20", w=1.5)
    return o + casa(120, 104, 96, 38) + casa(224, 112, 150, 40) + casa(490, 110, 100, 44) + casa(348, 126, 144, 34)


def engranaje(cx, cy, r, n, f):
    d = []
    for i in range(n):
        for k, rr in ((-.30, r), (-.18, r + 16), (.18, r + 16), (.30, r)):
            d.append(pt(cx, cy, rr, 2 * math.pi * (i + k) / n))
    return (poly("M" + "L".join(d) + "z", f) + poly(circ(cx, cy, r * .62))
            + poly(circ(cx, cy, r * .26), H2))


def empleo_1():  # engranajes y llave
    o = suelo() + engranaje(280, 168, 74, 12, H1) + engranaje(412, 112, 46, 9, H2)
    k = poly("M470 128h26v104h-26z", HV)
    k += poly("M456 128q-14 -40 14 -58v30h26v-30q28 18 14 58z", H1)
    k += poly(circ(483, 236, 22), H1) + poly(circ(483, 236, 9))
    return o + giro(k, 14, 483, 262)


def pensiones_1():  # reloj de arena y monedas
    o = suelo() + rayos(300, 170, 150, 205, 335, 14)
    o += poly("M246 72h108q0 52 -42 82q42 30 42 82H246q0 -52 42 -82q-42 -30 -42 -82z")
    o += P("M262 104q38 10 76 0q-8 24 -38 46q-30 -22 -38 -46z", H2, 1.6)
    o += P("M300 150v50", w=2) + P("M256 234q44 -58 88 0z", H2, 1.6)
    for y in (54, 236):
        o += poly(rect(232, y, 136, 18), H1)
    for x in (240, 352):
        o += poly(rect(x, 72, 8, 164), "none", 2)
    return o + poly(rect(226, 252, 148, 10)) + monedas(446, 256, 5) + monedas(518, 256, 3)


def impuestos_1():  # recibo con % y monedas
    o = cielo() + suelo()
    z = "".join("l10 -10l10 10" for _ in range(9))
    o += poly(f"M180 262V48h180v214" + "".join("l-10 -10l-10 10" for _ in range(9)) + "z")
    o += P("M204 76h90", w=6) + renglones(204, 100, 132, 6, 16) + P("M204 206h132", w=3)
    o += P("M292 222h44", w=6)
    o += monedas(424, 256, 4) + monedas(494, 256, 7) + monedas(564, 256, 10)
    o += poly(circ(424, 140, 32), H1) + poly(circ(424, 140, 23))
    o += P("M414 152l20 -24", w=3) + P(circ(415, 132, 4), w=2.4) + P(circ(433, 148, 4), w=2.4)
    return o


def sanidad_1():  # maletín y fonendo
    o = suelo() + cielo()
    o += P("M310 104v-18q0 -12 12 -12h76q12 0 12 12v18", w=8)
    o += poly("M226 104h268q14 0 14 14v144H212V118q0 -14 14 -14z", H1)
    o += poly(circ(360, 180, 52)) + poly("M346 142h28v24h24v28h-24v24h-28v-24h-24v-28h24z", TINTA)
    o += P("M212 128h296", w=1.6)
    o += P("M548 110q-6 64 24 70t26 -70M572 180q0 60 -34 66", w=4)
    return o + poly(circ(528, 246, 13), H2) + P("M548 110l-8 -8M598 110l8 -8", w=5)


def educacion_1():  # libros y birrete
    o = suelo() + rayos(360, 150, 165, 205, 335, 14)
    for x, y, w, f in ((232, 224, 256, H1), (250, 188, 220, H2), (240, 152, 236, H3)):
        o += poly(rect(x, y, w, 38 if y == 224 else 36), f)
        o += poly(f"M{x + w} {y + 6}h-{w - 34}q-12 12 0 24h{w - 34}z", w=1.8)
        o += P(f"M{x + 40} {y + 14}h{w - 44}M{x + 40} {y + 22}h{w - 44}", w=1)
    o += poly("M304 104v34q56 24 112 0v-34z", H1) + poly("M360 58L474 98L360 138L246 98z", H2)
    return o + P("M360 98L448 112V150", w=2.4) + poly("M440 150h16l5 30h-26z", HV, 2)


def inmigracion_1():  # maleta y pasaporte
    o = cielo() + suelo()
    o += P("M286 92v-26q0 -10 10 -10h68q10 0 10 10v26", w=7)
    o += poly("M206 92h248q12 0 12 12v158H194V104q0 -12 12 -12z", H1)
    for x in (232, 404):
        o += poly(rect(x, 92, 24, 170), HV, 2) + poly(rect(x - 3, 150, 30, 20), w=2)
    o += giro(poly(rect(284, 126, 88, 52), w=2) + renglones(294, 140, 66, 3, 12), -7, 328, 150)
    s = poly(rect(488, 150, 92, 112), H2) + poly(circ(534, 200, 26))
    s += P("M508 200h52M534 174v52", w=1.5) + P(circ(534, 200, 11, 26), w=1.5)
    return o + s + P("M510 166h48M514 242h40", w=5)


def territorial_1():  # mapa desplegado con ruta y brújula
    o = suelo()
    d = "M130 74L250 46L370 74L490 46L590 70V226L490 204L370 232L250 204L130 230z"
    o += poly(d) + P("M250 46V204M370 74V232M490 46V204", w=1.8)
    o += P("M250 46L370 74V232L250 204z", H1, .01) + P("M490 46L590 70V226L490 204z", H1, .01)
    o += P("M150 120q40 -30 70 0t60 10t50 40t70 -10t60 20t50 -30t60 6", w=1.8)
    o += P("M220 84q30 30 20 60t30 70M420 64q-20 40 10 70t0 78", w=1.5)
    for x, y in ((206, 150), (330, 124), (520, 128)):
        o += poly(f"M{x} {y}q-20 -26 -20 -38a20 20 0 0 1 40 0q0 12 -20 38z", H2) + poly(circ(x, y - 38, 7))
    return o


def europa_1():  # globo terráqueo
    cx, cy = 360, 138
    o = cielo() + suelo()
    o += P(f"M{cx - 88} {cy + 70}A112 112 0 1 0 {cx + 44} {cy - 103}", w=7)
    o += poly(circ(cx, cy, 92))
    for r in (30, 66):
        o += P(circ(cx, cy, r, 92), w=1.3)
    o += P(f"M{cx - 92} {cy}h184M{cx - 80} {cy - 46}h160M{cx - 80} {cy + 46}h160", w=1.3)
    o += poly("M322 74q30 -20 58 -4q26 -4 40 16q-14 18 -36 12q-6 18 -26 12q-10 16 -28 8q8 -18 -8 -24z", H2, 2)
    o += poly("M330 128q34 -12 62 4q22 24 0 46q-10 34 -28 30q-14 -26 -14 -40q-28 -6 -20 -40z", H2, 2)
    o += poly("M286 100q14 -8 18 8t-12 30q-14 -10 -6 -38z", H2, 2)
    return o + poly("M348 246h24l6 -12h-36z", H1) + poly("M296 262q10 -18 64 -18t64 18z", H1)


def medio_ambiente_1():  # montes, árboles y molinos
    o = cielo() + suelo()
    o += poly("M96 262L214 104L268 168L330 88L470 262z") + P("M214 104L268 168L240 262H176z", H1, .01)
    o += P("M330 88L470 262H360z", H1, .01) + P("M304 122l16 14l12 -12l14 16l12 -14", w=1.8)
    for x, y, r in ((520, 92, 56), (612, 128, 42)):
        o += poly(f"M{x - 3} {y}h6l4 {SUELO - y}h-14z", w=2)
        for k in range(3):
            o += giro(poly(f"M{x} {y}q10 -10 5 -{r}q-12 {r * .5} -5 {r}z", H2, 1.8), 20 + 120 * k, x, y)
        o += poly(circ(x, y, 5), TINTA)
    for x, h in ((130, 74), (172, 56), (424, 82), (466, 60)):
        o += P(f"M{x} {SUELO}v-14", w=6)
        for k in range(3):
            w, y = 30 - k * 7, SUELO - 12 - k * h * .28
            o += poly(f"M{x - w} {y:.0f}L{x} {y - h * .44:.0f}L{x + w} {y:.0f}z", H2, 2)
    return o


def seguridad_1():  # escudo y llave
    o = suelo() + rayos(360, 160, 160, 200, 340, 16)
    d = "M360 38q46 28 100 26q8 130 -100 192q-108 -62 -100 -192q54 2 100 -26z"
    o += poly(d, H1) + poly("M360 60q36 20 80 20q4 102 -80 152q-84 -50 -80 -152q44 0 80 -20z")
    o += P("M360 60q36 20 80 20q4 102 -80 152z", H2, 1.4)
    k = poly(circ(360, 116, 24), "none", 3) + poly(circ(360, 116, 11), H2)
    k += poly("M354 140h12v66h-12zM366 178h18v10h-18zM366 194h13v10h-13z", TINTA)
    return o + poly(circ(360, 116, 34), w=.01) + poly(rect(344, 140, 48, 72), w=.01) + k


def corrupcion_1():  # lupa sobre un documento
    o = suelo() + cielo()
    o += giro(poly(rect(236, 42, 168, 212), H1), -7, 320, 150)
    o += poly(rect(246, 42, 168, 220)) + P("M268 70h80", w=6) + renglones(268, 94, 124, 11, 14)
    m = poly(rect(444, 212, 19, 26), HV) + poly("M440 234h27v64q-13 10 -27 0z", H1)
    o += giro(m, -45, 414, 156)
    aro = circ(414, 156, 62) + circ(414, 156, 50)
    o += poly(circ(414, 156, 50)) + f'<path d="{aro}" fill="#fff" fill-rule="evenodd"/>'
    o += f'<path d="{aro}" fill="{H2}" fill-rule="evenodd"/>' + P(aro)
    o += P("M384 140h60M378 158h72M386 176h44", w=5)
    return o + P("M378 128q8 -12 22 -16", w=1.8)


def consumo_1():  # cesta de la compra
    o = cielo() + suelo()
    o += giro(poly("M300 150V48q14 -16 28 0v102z", H3), -10, 314, 150)
    o += P("M306 74l14 8M306 94l14 8M306 114l14 8", w=1.6)
    o += poly("M352 150V84q0 -10 8 -14V44h22v26q8 4 8 14v66z") + poly(rect(352, 98, 38, 28), H2, 2)
    o += poly(circ(426, 128, 25), H1) + P("M426 104q2 -16 14 -20", w=3)
    o += poly(circ(270, 134, 20), H2)
    o += poly("M228 152h264l-28 110H256z", H1)
    for i in range(1, 9):
        o += P(f"M{228 + i * 29} 152L{256 + i * 23} 262", w=1.6)
    o += P("M236 184h248M244 218h232", w=1.6) + poly(rect(216, 142, 288, 18), HV)
    s = poly("M548 178l22 -20h50v92h-72z") + P(circ(570, 180, 5), w=2)
    return o + s + P("M560 206h48M560 222h48", w=2) + P("M560 238h30", w=5)


DIBUJOS = {n[:-2] + "-" + n[-1]: f for n, f in list(globals().items())
           if callable(f) and n[-2:-1] == "_" and n[-1].isdigit()}


def html(ruta):
    o = f'<meta charset="utf-8"><style>body{{margin:0;background:#fff}}svg.d{{display:block}}</style>{DEFS}'
    for nombre, f in DIBUJOS.items():
        random.seed(nombre)
        o += (f'<svg class="d" id="{nombre}" width="{ANCHO}" height="{ALTO}" '
              f'viewBox="0 0 {ANCHO} {ALTO}"><g filter="url(#mano)">{f()}</g></svg>')
    Path(ruta).write_text(o, encoding="utf-8")


def mascaras(carpeta):
    from PIL import Image, ImageOps
    destino = RAIZ / "assets" / "dibujos"
    destino.mkdir(parents=True, exist_ok=True)
    for nombre in DIBUJOS:
        gris = Image.open(Path(carpeta) / f"{nombre}.png").convert("L")
        alfa = ImageOps.invert(gris).point(lambda v: v // 17 * 17)
        negro = Image.new("L", alfa.size, 0)
        Image.merge("LA", (negro, alfa)).save(
            destino / f"{nombre}.webp", lossless=True, method=6)
    print(f"{len(DIBUJOS)} dibujos")


if __name__ == "__main__":
    mascaras(sys.argv[2]) if sys.argv[1] == "--mascaras" else html(sys.argv[1])
