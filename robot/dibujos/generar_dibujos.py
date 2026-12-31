"""Genera los dibujos a tinta de las noticias (assets/dibujos/).

Son dibujos propios, hechos con código: no hay fotos, licencias ni IA de
imágenes. Cada uno se guarda como una máscara (solo tinta y transparencia) y
la app la tiñe con el color del texto, así vale igual de día que de noche.

    python robot/dibujos/generar_dibujos.py /tmp/dibujos.html
    node robot/dibujos/capturar.js /tmp/dibujos.html /tmp/dibujos
    python robot/dibujos/generar_dibujos.py --mascaras /tmp/dibujos

El segundo paso necesita Playwright y el tercero, Pillow. Para añadir
uno: una función «nombre_1» (o «nombre_2» si es una variante), su descripción
en lib/widgets/ilustracion.dart y su nombre en robot/GUIA-REDACCION.md.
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


def cielo(izq=230, der=518):
    """Nubes a los lados: de 80 a izq y de der a 650, para no pisar el dibujo."""
    o = ""
    for a, b, filas in ((80, izq, ((0, 60, .6), (.2, 70, .8), (.1, 80, .4))),
                        (der, 650, ((.17, 48, .7), (.4, 58, .6), (0, 68, 1)))):
        for f, y, n in filas:
            x, n = a + f * (b - a), n * (b - a)
            if b > a:
                o += P(f"M{x:.0f} {y}q{n / 4:.0f} -7 {n / 2:.0f} 0t{n / 2:.0f} 0", w=1.5)
    return o


def rayos(cx, cy, rx, ry, a0=200, a1=340, n=16, hueco=0):
    """Destellos en arco. hueco = grados sin rayos arriba, para figuras altas."""
    o = ""
    for i in range(n):
        g = a0 + (a1 - a0) * i / (n - 1)
        if abs(g - 270) < hueco / 2:
            continue
        a = math.radians(g)
        x, y = cx + rx * math.cos(a), cy + ry * math.sin(a)
        k = 30 if i % 2 else 18
        o += P(f"M{x:.1f} {y:.1f}l{k * math.cos(a):.1f} {k * math.sin(a):.1f}", w=1.3)
    return o


def dentro(d, contenido):
    """Recorta el contenido a la forma d: nada se sale de ella."""
    dentro.n += 1
    return (f'<clipPath id="c{dentro.n}"><path d="{d}"/></clipPath>'
            f'<g clip-path="url(#c{dentro.n})">{contenido}</g>')


dentro.n = 0


def bajar(s, y):
    return f'<g transform="translate(0 {y})">{s}</g>'


def tomo(x, y, w, h, f):
    """Libro cerrado visto por el corte: lomo a la izquierda, tapas que
    sobresalen y hojas cerradas por la derecha."""
    s = poly(f"M{x + 26} {y + 7}H{x + w - 12}V{y + h - 7}H{x + 26}z", w=2)
    n = (h - 14) // 5
    s += "".join(P(f"M{x + 30} {y + 7 + i * 5}H{x + w - 16}", w=1) for i in range(1, n))
    d = (f"M{x + w} {y}H{x + 16}Q{x} {y} {x} {y + h / 2}Q{x} {y + h} {x + 16} {y + h}"
         f"H{x + w}V{y + h - 8}H{x + 30}Q{x + 20} {y + h / 2} {x + 30} {y + 8}H{x + w}z")
    return s + poly(d, f)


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
    o = rayos(360, 190, 156, 156, 236, 304, 9) + suelo()
    o += poly("M352 80h16l5 150h-26z", H2) + poly("M300 262q8 -30 60 -32q52 2 60 32z", H1)
    o += P("M206 92Q283 62 360 84Q437 62 514 92Q437 76 360 98Q283 76 206 92z", TINTA)
    o += poly(circ(360, 63, 15), H2)
    for x in (206, 514):
        o += P(f"M{x} 92L{x - 52} 188M{x} 92L{x + 52} 188M{x} 92V188", w=1.6)
        o += poly(circ(x, 92, 4), TINTA)
        o += poly(f"M{x - 60} 188h120q-10 36 -60 36t-60 -36z", H1)
    return o


def justicia_2():  # libros de leyes apilados, por el lomo (aquí no se usa mazo)
    o = rayos(360, 176, 206, 118, 200, 340, 16) + suelo()
    for x, y, w, f, t in ((196, 210, 328, H1, "CÓDIGO CIVIL"), (220, 158, 296, H3, "CÓDIGO PENAL"),
                          (204, 106, 304, H1, "CONSTITUCIÓN")):
        lomo = f"M{x + 8} {y}h{w - 16}q8 0 8 8v36q0 8 -8 8h{16 - w}q-8 0 -8 -8v-36q0 -8 8 -8z"
        o += poly(lomo, f)
        for bx in (x + 18, x + w - 34):
            o += poly(rect(bx, y, 6, 52), w=1.8) + poly(rect(bx + 10, y, 6, 52), w=1.8)
        o += poly(rect(x + 44, y + 9, w - 88, 34), w=2)
        o += (f'<text x="{x + w / 2}" y="{y + 32}" text-anchor="middle" font-size="18" '
              f'font-weight="bold" font-family="DejaVu Serif, serif" letter-spacing="1">{t}</text>')
    return o


def justicia_3():  # libro de leyes abierto y pluma
    s = poly("M170 242L190 100H530L550 242z", H2)
    izq = "M360 116Q290 84 200 100L184 234Q290 214 360 236z"
    der = "M360 116Q430 84 520 100L536 234Q430 214 360 236z"
    s += poly(izq) + poly(der) + P("M360 116V236", w=3.2)
    for i in range(8):
        y = 122 + i * 13
        s += P(f"M{212 - i * 1.5:.1f} {y}q70 -12 {130 + i * 1.5:.1f} 8", w=1.6)
        s += P(f"M378 {y + 8}q60 -20 {130 + i * 1.5:.1f} -8", w=1.6)
    s += pluma(440, 210, 8)
    return cielo(180, 545) + suelo() + bajar(s, 20)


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
        o += poly(rect(x - 9, 108, 18, 154), HV, 2)
    return o


def gobierno_3():  # decreto enrollado con sello de lacre, y tintero
    o = suelo() + poly(rect(212, 48, 232, 196))
    for y in (34, 236):
        o += poly(f"M204 {y}h248q8 0 8 12t-8 12h-248q-8 0 -8 -12t8 -12z", HV)
        o += poly(circ(204, y + 12, 6, 12), w=2) + poly(circ(452, y + 12, 6, 12), w=2)
    o += P("M250 80h156", w=6) + renglones(236, 104, 184, 6, 14)
    o += poly("M374 200l-10 32l14 -6l8 8l6 -30z", H1, 2) + poly("M402 200l10 32l-14 -6l-8 8l-6 -30z", H1, 2)
    rim = "M" + "L".join(pt(388, 188, 28 if i % 2 else 23, math.pi * 2 * i / 24)
                         for i in range(24)) + "z"
    o += poly(rim, H2) + poly(circ(388, 188, 15)) + P("M381 188l5 6l10 -12", w=3)
    o += pluma(548, 190, -4)
    return o + poly("M530 206v-12h40v12q14 4 14 18v38h-68v-38q0 -14 14 -18z", H1) + P("M530 206h40", w=1.8)


# ---------------------------------------------------------------- Cortes

def cortes_1():  # palacio con columnas
    o = cielo() + suelo()
    for bx in (124, 470):
        o += poly(rect(bx, 130, 126, 132))
        for i in range(3):
            for y in (150, 206):
                o += poly(rect(bx + 14 + i * 34 + (6 if bx > 300 else 0), y, 20, 34), H2)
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


def cortes_2():  # hemiciclo: cuatro bloques de asientos con sus pasillos
    cx, cy = 360, 256
    o = suelo()
    for r, n in ((212, 7), (180, 6), (148, 5), (116, 4)):
        o += P(f"M{cx - r - 15} {cy + 4}A{r + 15} {r + 15} 0 0 1 {cx + r + 15} {cy + 4}", w=1.6)
        for bloque in range(4):
            pasillo = 13 / r
            a0 = math.pi + bloque * math.pi / 4 + (pasillo if bloque else .035)
            a1 = math.pi + (bloque + 1) * math.pi / 4 - (pasillo if bloque < 3 else .035)
            for i in range(n):
                a = a0 + (a1 - a0) * (i + .5) / n
                x, y = cx + r * math.cos(a), cy + r * math.sin(a)
                o += giro(poly(f"M{x - 8:.1f} {y + 9:.1f}v-12q0 -7 8 -7t8 7v12z", H2, 1.8),
                          round(math.degrees(a) + 90, 1), round(x, 1), round(y, 1))
    o += poly(rect(296, 226, 128, 36), H1) + poly(rect(288, 218, 144, 10))
    o += poly(rect(334, 196, 52, 22), H2)
    return o + P("M350 196v-10M370 196v-10", w=2) + poly(circ(350, 183, 4), TINTA) + poly(circ(370, 183, 4), TINTA)


def cortes_3():  # tribuna con micrófonos
    o = rayos(360, 150, 165, 120, 190, 350, 20, hueco=66) + suelo()
    o += poly("M278 132h164l-18 130H296z", H1) + poly("M314 156h92l-8 76h-76z")
    o += P(circ(360, 192, 24)) + P(circ(360, 192, 18), H2, 1.4)
    o += poly("M258 132l18 -26h168l18 26z") + poly("M306 126l8 -14h92l8 14z", w=1.8)
    for x, d in ((326, -16), (394, 16)):
        o += P(f"M{x} 106q0 -30 {d} -44", w=3)
        o += giro(poly(f"M{x + d - 8} 66v-24q0 -9 8 -9t8 9v24z", H2, 2.2), d, x + d, 64)
    return o + poly(rect(238, 250, 244, 12), HV)


# ---------------------------------------------------------------- El resto

def elecciones_1():  # urna
    o = cielo(225) + suelo()
    o += giro(poly(rect(312, 28, 100, 82)) + P("M312 28l50 40l50 -40"), -8, 360, 70)
    o += poly(rect(246, 112, 228, 150))
    o += P(rect(258, 124, 204, 126), w=1.4)
    for x, y, a in ((280, 214, -12), (340, 220, 7), (394, 210, -5), (308, 190, 16), (368, 186, -18)):
        o += giro(poly(rect(x, y, 54, 34), w=1.8) + P(f"M{x} {y}l27 18l27 -18", w=1.4), a, x + 27, y + 17)
    o += poly(rect(232, 98, 256, 20), H2) + P("M306 104h108", w=6)
    return o + P("M268 134v70M276 134v40", w=1.4)


def partidos_1():  # banderines iguales, sin color ni siglas
    o = suelo()
    for i, x in enumerate((150, 270, 390, 510)):
        y = 60 if i % 2 else 78
        o += P(f"M{x} {SUELO}V{y - 14}", w=5) + poly(circ(x, y - 18, 6), TINTA)
        o += poly(f"M{x} {y}q26 -14 48 0t48 0v64q-26 14 -48 0t-48 0z", (H1, HV, H3, H2)[i])
    return o


def igualdad_1():  # dos símbolos sobre el mismo escalón
    o = suelo() + rayos(370, 170, 226, 126, 205, 335, 14)
    o += poly(rect(180, 224, 360, 38), H1) + poly(rect(166, 212, 388, 14))
    for x, y in ((258, 108), (454, 168)):
        aro = circ(x, y, 40) + circ(x, y, 27)
        o += f'<path d="{aro}" fill="{H2}" fill-rule="evenodd"/>' + P(aro)
    o += poly("M252 148h12v20h18v12h-18v32h-12v-32h-18v-12h18z", H2, 2.2)
    o += poly("M478 135l33 -33h-24v-13h47v47h-13v-24l-33 33z", H2, 2.2)
    return o + poly(rect(328, 138, 56, 11), TINTA) + poly(rect(328, 162, 56, 11), TINTA)


def vivienda_1():
    o = cielo(205) + suelo()

    def casa(x, w, h, t):
        y = SUELO - h
        s = poly(rect(x, y, w, h)) + poly(rect(x + w * .74, y, w * .26, h), H1)
        s += poly(f"M{x - 9} {y}L{x + w / 2} {y - t}L{x + w + 9} {y}z", H2)
        n = max(1, h // 58)
        for r in range(n):
            for c in range(2):
                X, Y = x + 11 + c * w * .34, y + 16 + r * 54
                if r == n - 1 and c == 0:
                    s += poly(f"M{X} 262v-42q11 -14 22 0v42z", H2)
                else:
                    s += poly(rect(X, Y, 21, 30), H3) + P(f"M{X + 10.5} {Y}v30M{X - 3} {Y + 34}h27", w=1.6)
        return s
    o += poly(rect(244, 54, 20, 48), H1) + P("M254 46q-14 -12 4 -20t2 -16", w=1.5)
    return o + casa(96, 104, 96, 38) + casa(222, 112, 150, 40) + casa(356, 126, 144, 34) + casa(504, 110, 100, 44)


def engranaje(cx, cy, r, n, f, giro_=0):
    d = []
    for i in range(n):
        for k, rr in ((-.30, r), (-.18, r + 16), (.18, r + 16), (.30, r)):
            d.append(pt(cx, cy, rr, 2 * math.pi * (i + k) / n + math.radians(giro_)))
    return (poly("M" + "L".join(d) + "z", f) + poly(circ(cx, cy, r * .62))
            + poly(circ(cx, cy, r * .26), H2))


def empleo_1():  # engranajes y llave
    o = suelo() + engranaje(270, 170, 74, 12, H1, -24) + engranaje(408, 108.6, 46, 9, H2, 176)
    k = poly("M470 128h26v104h-26z", HV)
    k += poly("M456 128q-14 -40 14 -58v30h26v-30q28 18 14 58z", H1)
    k += poly(circ(483, 236, 22), H1) + poly(circ(483, 236, 9))
    return o + giro(k, 14, 483, 262)


def pensiones_1():  # reloj de arena y monedas
    o = suelo() + rayos(300, 180, 172, 142, 200, 340, 16)
    vidrio = ("M258 72H342Q342 122 306 150V158Q342 186 342 236H258Q258 186 294 158V150"
              "Q258 122 258 72z")
    o += poly(vidrio)
    arena = P("M250 106q50 10 100 0V152H250z", H2, 1.8)
    arena += P("M300 150v60", w=2) + P("M250 240Q300 172 350 240z", H2, 1.8)
    o += dentro(vidrio, arena) + P(vidrio)
    for y in (54, 236):
        o += poly(rect(232, y, 136, 18), H1)
    for x in (238, 354):
        o += poly(rect(x, 72, 8, 164), w=2)
    return o + poly(rect(226, 253, 148, 9)) + monedas(446, 252, 5) + monedas(518, 252, 3)


def impuestos_1():  # recibo con % y monedas
    o = cielo(165) + suelo()
    o += poly(f"M180 262V48h180v214" + "".join("l-10 -10l-10 10" for _ in range(9)) + "z")
    o += P("M204 76h90", w=6) + renglones(204, 100, 132, 6, 16) + P("M204 206h132", w=3)
    o += P("M292 222h44", w=6)
    o += monedas(424, 252, 4) + monedas(494, 252, 7) + monedas(564, 252, 10)
    o += bajar(poly(circ(424, 140, 32), H1) + poly(circ(424, 140, 23))
               + P("M414 152l20 -24", w=3) + P(circ(415, 132, 4), w=2.4)
               + P(circ(433, 148, 4), w=2.4), 24)
    return o


def sanidad_1():  # maletín y fonendo
    o = suelo() + cielo()
    o += P("M310 104v-18q0 -12 12 -12h76q12 0 12 12v18", w=8)
    o += poly("M226 104h268q14 0 14 14v144H212V118q0 -14 14 -14z", H1)
    o += poly(circ(360, 180, 52)) + poly("M346 142h28v24h24v28h-24v24h-28v-24h-24v-28h24z", TINTA)
    o += P("M212 128h296", w=1.6)
    # Fonendoscopio: olivas, tubos que se juntan y campana en el suelo.
    o += P("M550 112q-2 40 26 58q28 -18 26 -58", w=3)
    o += P("M576 170q4 44 -4 62q-6 12 -20 14", w=5.5)
    o += giro(poly(circ(550, 108, 4, 7), TINTA), 20, 550, 108)
    o += giro(poly(circ(602, 108, 4, 7), TINTA), -20, 602, 108)
    return o + poly(circ(537, 246, 16), H2) + poly(circ(537, 246, 8))


def educacion_1():  # libros y birrete
    o = suelo() + rayos(360, 170, 172, 124, 200, 340, 16)
    o += tomo(222, 224, 272, 38, H1) + tomo(246, 186, 236, 38, H2) + tomo(232, 148, 252, 38, H3)
    o += poly("M304 100v36q56 22 112 0v-36z", H1) + poly("M360 54L474 94L360 134L246 94z", H2)
    o += P("M360 94L442 107V146", w=2.6) + poly(circ(360, 94, 5, 3), TINTA)
    return o + poly("M435 146h14l5 30h-24z", HV, 2)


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


def territorial_1():  # mapa desplegado con una ruta entre tres puntos
    papel = "M130 74L250 46L370 74L490 46L590 70V226L490 204L370 232L250 204L130 230z"
    s = poly(papel)
    s += P("M250 46L370 74V232L250 204z", H1, .01) + P("M490 46L590 70V226L490 204z", H1, .01)
    s += dentro(papel, P("M216 40q-18 44 4 80t-10 120M424 40q-26 50 6 84t-10 120", w=1.6))
    ruta = "M172 158C222 190 280 186 318 160S390 176 426 178S500 180 532 150"
    s += f'<path d="{ruta}" fill="none" stroke="#fff" stroke-width="9"/>'
    s += (f'<path d="{ruta}" fill="none" stroke="#000" stroke-width="3.4" '
          'stroke-dasharray="11 8" stroke-linecap="round"/>')
    s += P("M250 46V204M370 74V232M490 46V204", w=1.8) + P(papel)
    for x, y in ((172, 158), (318, 160), (532, 150)):
        s += poly(f"M{x} {y}q-20 -26 -20 -38a20 20 0 0 1 40 0q0 12 -20 38z", H2) + poly(circ(x, y - 38, 7))
    return suelo() + bajar(s, 30)


def europa_1():  # globo terráqueo, con el eje inclinado y su soporte
    cx, cy, r, brazo = 360, 128, 88, 104
    esfera = circ(cx, cy, r)
    t = "".join(P(circ(cx, cy, k, r), w=1.3) for k in (30, 64))
    t += P(f"M{cx - r} {cy}h{2 * r}M{cx - r} {cy - 44}h{2 * r}M{cx - r} {cy + 44}h{2 * r}", w=1.3)
    t += poly("M322 66q30 -20 58 -4q26 -4 40 16q-14 18 -36 12q-6 18 -26 12q-10 16 -28 8q8 -18 -8 -24z", H2, 2)
    t += poly("M330 120q34 -12 62 4q22 24 0 46q-10 34 -28 30q-14 -26 -14 -40q-28 -6 -20 -40z", H2, 2)
    t += poly("M288 92q14 -8 18 8t-12 30q-14 -10 -6 -38z", H2, 2)
    eje = math.radians(-90 + 23)
    polo = [pt(cx, cy, brazo, eje), pt(cx, cy, brazo, eje + math.pi)]
    o = cielo() + suelo()
    o += P(f"M{polo[0]}L{pt(cx, cy, r, eje)}M{polo[1]}L{pt(cx, cy, r, eje + math.pi)}", w=5)
    o += P(f"M{polo[0]}A{brazo} {brazo} 0 0 1 {polo[1]}", w=7)
    o += poly(esfera) + dentro(esfera, giro(t, 23, cx, cy)) + P(esfera)
    return o + poly("M350 234h20l6 14h-32z", H2) + poly("M296 262q10 -16 64 -16t64 16z", H1)


def medio_ambiente_1():  # montes, árboles y molinos
    o = cielo(200, 650) + suelo()
    o += poly("M96 262L214 104L268 168L330 88L470 262z") + P("M214 104L268 168L240 262H176z", H1, .01)
    o += P("M330 88L470 262H360z", H1, .01) + poly("M330 88L302 124l16 12l12 -12l14 16l13 -17z", w=2)
    for x, y, r in ((520, 92, 56), (612, 128, 42)):
        o += poly(f"M{x - 3} {y}h6l4 {SUELO - y}h-14z", w=2)
        for k in range(3):
            o += giro(poly(f"M{x} {y}q10 -10 5 -{r}q-12 {r * .5} -5 {r}z", H2, 1.8), 20 + 120 * k, x, y)
        o += poly(circ(x, y, 5), TINTA)
    for x, h in ((120, 74), (176, 56), (420, 82), (478, 60)):
        o += P(f"M{x} {SUELO}v-14", w=6)
        for k in range(3):
            w, y = 30 - k * 7, SUELO - 12 - k * h * .28
            o += poly(f"M{x - w} {y:.0f}L{x} {y - h * .44:.0f}L{x + w} {y:.0f}z", H2, 2)
    return o


def seguridad_1():  # escudo y llave
    o = suelo() + rayos(360, 150, 168, 124, 190, 350, 20, hueco=70)
    s = poly("M360 38q46 28 100 26q8 130 -100 192q-108 -62 -100 -192q54 2 100 -26z", H1)
    s += poly("M360 60q36 20 80 20q4 102 -80 152q-84 -50 -80 -152q44 0 80 -20z")
    s += poly("M354 134h12v68h-12zM366 172h20v11h-20zM366 189h14v11h-14z", TINTA)
    s += poly(circ(360, 114, 25), H2, 3) + poly(circ(360, 114, 11))
    return o + bajar(s, 6)


def corrupcion_1():  # lupa sobre un documento
    o = suelo() + cielo(215)
    o += giro(poly(rect(238, 44, 160, 206), H1), -6, 238, 250)
    o += poly(rect(246, 42, 168, 220)) + P("M268 70h80", w=6) + renglones(268, 94, 124, 11, 14)
    m = poly(rect(405, 214, 18, 24), HV) + poly("M400 236h28v54q-14 10 -28 0z", H1)
    o += giro(m, -45, 414, 156)
    aro = circ(414, 156, 62) + circ(414, 156, 50)
    o += poly(circ(414, 156, 50)) + f'<path d="{aro}" fill="#fff" fill-rule="evenodd"/>'
    o += f'<path d="{aro}" fill="{H2}" fill-rule="evenodd"/>' + P(aro)
    o += P("M384 140h60M378 158h72M386 176h44", w=5)
    return o + P("M378 128q8 -12 22 -16", w=1.8)


def consumo_1():  # cesta de la compra con la etiqueta del precio
    o = cielo(205) + suelo()
    pan = poly("M300 150V48q14 -16 28 0v102z", H3)
    pan += P("M304 66l18 8M304 88l18 8M304 110l18 8", w=1.8)
    o += giro(pan, -10, 314, 150)
    o += poly("M352 150V84q0 -10 8 -14V44h22v26q8 4 8 14v66z") + poly(rect(352, 98, 38, 28), H2, 2)
    o += poly(rect(358, 36, 26, 10), TINTA, 2)
    o += P("M426 104q2 -16 14 -20", w=3) + poly(circ(426, 128, 25), H1)
    o += poly(circ(270, 134, 20), H2)
    cesta = "M228 152h264l-28 110H256z"
    o += poly(cesta, H1)
    lineas = "".join(P(f"M{228 + i * 29.3:.0f} 152L{256 + i * 23.1:.0f} 262", w=1.6) for i in range(1, 9))
    o += dentro(cesta, lineas + P("M220 184h280M220 218h280", w=1.6)) + P(cesta)
    o += poly(rect(216, 142, 288, 18), HV)
    # Etiqueta colgada del asa con un cordel.
    o += P("M494 156q34 -18 52 20", w=2)
    e = poly("M546 166l24 20v66h-48v-66z") + poly(circ(546, 182, 4), w=2)
    e += ('<text x="546" y="232" text-anchor="middle" font-size="36" font-weight="bold" '
          'font-family="DejaVu Serif, serif">€</text>')
    return o + giro(e, -8, 546, 176)


# ------------------------------------------------- Asuntos concretos
# No son temas de la app: los elige quien escribe la noticia (campo «dibujo»).

def espejo(s, x=360):
    return f'<g transform="translate({2 * x} 0) scale(-1 1)">{s}</g>'


def letras(x, y, texto, t=20):
    return (f'<text x="{x}" y="{y}" text-anchor="middle" font-size="{t}" font-weight="bold" '
            f'font-family="DejaVu Serif, serif">{texto}</text>')


def rueda(x, y, r):
    return poly(circ(x, y, r), H2, 3) + poly(circ(x, y, r * .45))


def coche(x):
    """Coche de lado, mirando a la izquierda; ocupa 170 de ancho."""
    o = poly(f"M{x} 244v-22q2 -14 22 -17l28 -5l30 -30h48l30 30q12 4 12 18v26z", H1)
    o += poly(f"M{x + 58} 200l25 -23h16v23z", w=2) + poly(f"M{x + 106} 200v-23h20l22 23z", w=2)
    o += poly(circ(x + 9, 222, 5), w=2)
    return o + rueda(x + 40, 246, 16) + rueda(x + 134, 246, 16)


def peaje_1():  # cabina de peaje, barrera y coche
    o = suelo()
    for x in (150, 372):
        o += poly(rect(x, 92, 12, 170), H2)
    o += poly(rect(120, 72, 294, 24), H1) + poly(rect(196, 34, 142, 42)) + letras(267, 62, "PEAJE", 24)
    o += poly(rect(190, 142, 92, 120), H1) + poly(rect(204, 156, 64, 44)) + poly(rect(182, 132, 108, 12))
    o += P("M212 192l18 -28M228 194l18 -28", w=1.4)
    o += poly(rect(306, 186, 20, 76), H2)
    brazo = rect(316, 194, 132, 12)
    franjas = "".join(f'<path d="M{x} 206l8 -12h14l-8 12z"/>' for x in range(336, 450, 30))
    o += poly(brazo) + dentro(brazo, franjas) + P(brazo)
    return o + coche(474)


def carretera_1():  # carretera que se pierde entre montes, con un coche de espaldas
    o = cielo(170, 610) + poly(circ(452, 70, 22), H2)
    o += poly("M40 150L150 92L214 128L286 66L352 118L400 96L486 142L560 104L680 150z", H1)
    # La calzada llega hasta el borde de abajo, así que no se cierra ahí.
    ancho = lambda y: 10 + (y - 150) * 1.75
    o += f'<path d="M350 150h20L{360 + ancho(304)} 304H{360 - ancho(304)}z" fill="#fff"/>'
    o += f'<path d="M350 150h20L{360 + ancho(304)} 304H{360 - ancho(304)}z" fill="{H2}"/>'
    for lado in (-1, 1):  # raya blanca del arcén
        o += (f'<path d="M{360 + lado * 8} 151L{360 + lado * ancho(304) * .93:.1f} 304'
              f'H{360 + lado * ancho(304) * .86:.1f}z" fill="#fff"/>')
        o += P(f"M{360 + lado * 10} 150L{360 + lado * ancho(304):.1f} 304")
    for y, h in ((162, 9), (180, 15), (206, 24), (244, 38)):
        a, b = ancho(y) * .05, ancho(y + h) * .05
        o += poly(f"M{360 - a:.1f} {y}H{360 + a:.1f}L{360 + b:.1f} {y + h}H{360 - b:.1f}z", w=1.6)
    # Coche de espaldas en el carril derecho.
    o += poly(rect(398, 262, 14, 14), TINTA) + poly(rect(454, 262, 14, 14), TINTA)
    c = "M392 264v-22q0 -8 8 -10l10 -22q2 -4 8 -4h30q6 0 8 4l10 22q8 2 8 10v22z"
    o += f'<path d="{c}" fill="#fff"/>' + poly(c, H1)
    o += poly("M412 230l8 -16h26l8 16z", w=2) + poly(rect(397, 240, 13, 8), w=2)
    o += poly(rect(456, 240, 13, 8), w=2) + poly(rect(421, 246, 24, 10), w=2)
    return o


def transporte_1():  # autobús en su parada
    o = cielo(150, 610) + suelo()
    o += poly("M196 246V104q0 -14 14 -14h284q14 0 14 14v142z", H1)
    o += poly(rect(196, 196, 312, 12))
    for x in (212, 262, 312, 408, 458):
        o += poly(rect(x, 112, 38, 50)) + P(f"M{x + 8} 146l16 -22", w=1.3)
    o += poly(rect(360, 112, 38, 134)) + P("M379 112V246", w=2)
    o += poly(circ(202, 222, 6), w=2)
    o += rueda(252, 244, 18) + rueda(456, 244, 18)
    return o + P("M572 262V100", w=5) + poly(rect(540, 74, 64, 40)) + letras(572, 101, "BUS", 20)


def tren_1():  # tren de frente sobre la vía
    o = cielo() + suelo()
    o += P("M322 236L262 286M398 236L458 286", w=4)
    for i, y in enumerate((246, 258, 272)):
        o += P(f"M{300 - i * 16} {y}H{420 + i * 16}", w=4)
    o += poly("M278 232V110q0 -66 82 -66t82 66v122q0 8 -8 8H286q-8 0 -8 -8z", H1)
    o += poly("M298 146V112q0 -44 62 -44t62 44v34z") + P("M360 68V146", w=2)
    o += P("M312 136l22 -34M322 138l18 -28", w=1.4)
    o += poly(rect(278, 160, 164, 14))
    for x in (306, 414):
        o += poly(circ(x, 200, 12)) + poly(circ(x, 200, 5), TINTA)
    return o + poly(rect(336, 190, 48, 26), H2) + poly("M300 240h120l-10 14H310z", H2)


def trafico_1():  # semáforo y señal de velocidad
    o = cielo(230, 560) + suelo()
    o += poly(rect(302, 196, 12, 66), H2)
    o += poly("M276 44q0 -8 8 -8h48q8 0 8 8v144q0 8 -8 8h-48q-8 0 -8 -8z", H1)
    for y, f in ((66, H2), (115, "none"), (164, "none")):
        o += poly(circ(308, y, 17), f) + P(f"M{288} {y - 6}q20 -26 40 0", w=3.4)
    o += P("M452 262V140", w=6) + poly(circ(452, 104, 44), H2) + poly(circ(452, 104, 32))
    return o + letras(452, 116, "50", 32)


def patinete_1():  # patinete eléctrico
    o = cielo() + suelo()
    o += poly("M262 222h166l22 -18l10 10l-26 24H262q-8 0 -8 -8t8 -8z", H1)
    o += poly("M446 214L418 84h12l30 128z", H2)
    o += P("M396 82h56", w=8) + poly(rect(414, 66, 20, 16), H2, 2) + P("M392 82h12", w=12)
    o += poly("M236 226q12 -26 38 -8l-4 8z", H2, 2)
    o += rueda(256, 244, 18) + rueda(464, 244, 18)
    return o + poly("M466 220q18 2 22 18l-8 2q-6 -10 -16 -12z", H2, 2) + poly(circ(434, 128, 6), w=2)


def gasolina_1():  # surtidor
    o = cielo() + suelo()
    # La manguera baja de la boquilla, que está colgada, y vuelve al surtidor.
    o += P("M446 142v74q0 24 -20 24t-22 -24", w=6)
    o += poly("M286 252V62q0 -12 12 -12h94q12 0 12 12v190z", H1) + poly(rect(274, 250, 142, 12), H2)
    o += poly(rect(302, 68, 86, 50)) + letras(345, 103, "€", 30)
    o += poly("M345 142q22 30 22 46a22 22 0 0 1 -44 0q0 -16 22 -46z") + P("M333 190q2 10 11 12", w=2)
    return o + poly("M420 88h26q12 0 12 12v44h-24v-26h-14z", H2) + poly(rect(404, 78, 16, 50))


def gas_1():  # olla sobre un fogón de gas
    o = suelo()
    for x, d in ((318, 4), (360, -4), (402, 4)):
        o += P(f"M{x} 62q{-3 * d} -12 0 -22t0 -22", w=1.8)
    o += poly("M262 98h196v64q0 18 -18 18H280q-18 0 -18 -18z", H1)
    o += poly("M252 98q0 -24 108 -24t108 24z", H2) + poly(circ(360, 70, 7))
    o += poly("M262 112h-24q-8 0 -8 8t8 8h24v-6h-16v-4h16z", w=2)
    o += poly("M458 112h24q8 0 8 8t-8 8h-24v-6h16v-4h-16z", w=2)
    for x in range(292, 436, 23):
        o += poly(f"M{x} 214q-12 -8 -4 -20q5 4 5 -10q14 14 9 24q-2 6 -10 6z", w=2)
    o += P("M250 188V214M470 188V214M250 184h220", w=5) + poly(rect(282, 212, 156, 8), TINTA)
    o += poly(rect(214, 220, 292, 42), H1)
    for x in (262, 328, 392, 458):
        o += poly(circ(x, 242, 11)) + P(f"M{x} 242v-9", w=3)
    return o


def luz_1():  # bombilla
    o = suelo() + rayos(360, 118, 96, 96, 150, 390, 17)
    o += poly("M332 196q0 -22 -20 -42a66 66 0 1 1 96 0q-20 20 -20 42z")
    o += P("M346 196l-10 -60l12 12l12 -12l12 12l12 -12l-10 60", w=2.2)
    o += P("M312 90q8 -22 28 -28", w=2)
    for y in (196, 211, 226):
        o += poly(f"M{330} {y}h60q6 0 6 7.500t-6 7.500h-60q-6 0 -6 -7.500t6 -7.500z", HV, 2)
    return o + poly("M338 241h44q-4 21 -22 21t-22 -21z", H2)


def agua_1():  # grifo y vaso
    o = suelo()
    # La pared de la que sale el grifo.
    o += poly(rect(176, 36, 30, 226), H1, .01) + P("M206 36V262", w=2.6)
    o += poly("M206 86h20v64h-20z", H2)
    o += poly("M226 100H400q50 0 50 50v14h-34v-12q0 -18 -20 -18H226z", H1)
    o += poly(rect(410, 160, 46, 12), H2) + poly(rect(312, 72, 20, 28), H2)
    o += poly("M272 60h100q8 0 8 7t-8 7H272q-8 0 -8 -7t8 -7z", H1)
    o += poly("M433 180q10 14 10 21a10 10 0 0 1 -20 0q0 -7 10 -21z", H2, 2.2)
    vaso = "M398 220L407 262H459L468 220z"
    o += poly(vaso) + dentro(vaso, P("M390 238q12 -6 22 0t22 0t22 0t22 0V270H390z", H2, 2)) + P(vaso)
    return o


def telefono_1():  # teléfono de mesa
    o = suelo() + rayos(360, 160, 176, 118, 200, 340, 14)
    o += poly("M292 118h136l12 34l36 84q4 26 -20 26H264q-24 0 -20 -26l36 -84z", H1)
    o += poly(circ(360, 192, 46))
    for i in range(10):
        a = math.radians(-60 + i * 30)
        o += poly(circ(round(360 + 32 * math.cos(a), 1), round(192 + 32 * math.sin(a), 1), 6), w=1.8)
    o += poly(circ(360, 192, 15), H2)
    for x in (308, 398):
        o += poly(rect(x, 100, 14, 22), w=2)
    o += poly("M240 116q-14 0 -14 -14q0 -42 134 -42t134 42q0 14 -14 14h-34q-12 0 -14 -14"
              "q-2 -10 -72 -10t-72 10q-2 14 -14 14z", H2)
    return o


def barco_1():  # barco de carga en el mar
    o = cielo(190, 560)
    o += poly(rect(456, 92, 82, 92), H1) + poly(rect(444, 82, 106, 12))
    for x in (468, 490, 512):
        o += poly(rect(x, 106, 14, 14), w=2)
        o += poly(circ(x + 7, 148, 7), w=2)
    o += poly(rect(488, 48, 28, 34), H2) + P("M502 40q-16 -8 2 -16t30 -8", w=1.6)
    for x in (212, 292, 372):
        o += poly(rect(x, 160, 66, 26), H2) + P(f"M{x + 33} 160v-14M{x + 23} 146h20", w=3)
    o += P("M176 184V96M176 110L212 160", w=3)
    o += poly("M120 184H568L548 250H168q-30 -20 -48 -66z", H1) + P("M136 206H560", w=2)
    o += poly(circ(168, 218, 6), TINTA)
    o += '<path d="M60 250H640V300H60z" fill="#fff"/>'
    for k, y in enumerate((248, 266, 284)):
        o += "".join(P(f"M{x} {y}q14 -12 28 0t28 0", w=2.2 if k == 0 else 1.4)
                     for x in range(64 + k * 18, 620, 56 if k == 0 else 84))
    return o


def ciberataque_1():  # portátil con un candado en la pantalla
    o = suelo() + rayos(360, 160, 232, 130, 205, 335, 16)
    o += poly("M238 62q0 -10 10 -10h224q10 0 10 10v164H238z", H1) + poly(rect(252, 66, 216, 146))
    o += poly("M196 226h328l22 28q2 8 -8 8H182q-10 0 -8 -8z", H2) + poly("M326 226h68l-6 9h-56z", w=2)
    o += P("M334 136v-20q0 -26 26 -26t26 26v20", w=9)
    o += poly(rect(318, 134, 84, 62), H1) + poly(circ(360, 158, 8), TINTA) + P("M360 160v18", w=6)
    return o


def videojuego_1():  # mando de consola
    o = suelo() + rayos(360, 170, 200, 126, 200, 340, 16, hueco=34)
    o += P("M360 96V74q0 -14 14 -14h10q12 0 12 -14V34", w=3)
    o += poly("M272 96h176q50 0 66 62l20 72q4 32 -22 32q-16 0 -30 -18l-28 -34H266l-28 34"
              "q-14 18 -30 18q-26 0 -22 -32l20 -72q16 -62 66 -62z", H1)
    o += poly("M262 118h20v20h20v20h-20v20h-20v-20h-20v-20h20z")
    for x, y in ((452, 122), (476, 146), (428, 146), (452, 170)):
        o += poly(circ(x, y, 10))
    for x in (318, 402):
        o += poly(circ(x, 184, 19)) + poly(circ(x, 184, 10), H2, 2)
    return o + poly(rect(334, 124, 20, 9), w=2) + poly(rect(366, 124, 20, 9), w=2)


def vacuna_1():  # jeringuilla y vial
    o = cielo(190, 560) + suelo()
    j = P("M212 150h-36", w=2.6) + poly(rect(212, 142, 16, 16), H2)
    tubo = rect(228, 128, 160, 44)
    j += poly(tubo) + poly(rect(230, 130, 92, 40), H1, 2)
    j += "".join(P(f"M{x} 128v{16 if i % 2 else 11}", w=2) for i, x in enumerate(range(244, 380, 16)))
    j += P(tubo) + poly(rect(320, 130, 10, 40), TINTA)
    j += poly(rect(330, 144, 100, 12)) + poly(rect(386, 116, 10, 68), H2) + poly(rect(428, 126, 12, 48), H2)
    # Tumbada: apoya en la punta del tubo y en las aletas.
    o += f'<g transform="translate(-30 78)">{giro(j, -4.2, 391, 184)}</g>'
    o += poly("M474 164h52v14q14 6 14 20v64h-80v-64q0 -14 14 -20z") + poly(rect(460, 206, 80, 36), H1, 2)
    return o + poly(rect(468, 144, 64, 22), H2) + poly("M494 212h12v7h7v10h-7v7h-12v-7h-7v-10h7z", w=2)


def mascarilla_1():  # mascarilla sanitaria
    o = P("M250 104q-96 -14 -84 50t88 40M470 104q96 -14 84 50t-88 40", w=4)
    d = "M250 92q54 -22 110 -22t110 22v98q-30 58 -110 58t-110 -58z"
    o += poly(d, H1) + poly("M250 92q54 -22 110 -22t110 22v18q-54 -20 -110 -20t-110 20z")
    for i, y in enumerate((132, 160, 188)):
        o += P(f"M{250 + i * 2} {y}q110 {14 + i * 4} {220 - i * 4} 0", w=3)
    return suelo() + cielo(170, 600) + bajar(o + P("M326 80q34 -8 68 0", w=5), 13)


def corona_1():  # corona sobre un cojín
    o = suelo() + rayos(360, 160, 172, 124, 200, 340, 16)
    o += poly("M226 262q-22 -4 -14 -24q8 -20 -2 -30q20 -12 150 -12t150 12q-10 10 -2 30q8 20 -14 24"
              "q-134 -10 -268 0z", H1)
    o += poly("M284 200L262 104L312 146L360 74L408 146L458 104L436 200z", H3)
    o += poly("M280 182h160q6 0 6 9t-6 9h-160q-6 0 -6 -9t6 -9z", H2)
    for x, y in ((262, 98), (360, 66), (458, 98), (312, 142), (408, 142)):
        o += poly(circ(x, y, 9 if y < 100 else 6), H2)
    for x in (310, 360, 410):
        o += poly(f"M{x} 183l8 8l-8 8l-8 -8z", w=1.8)
    return o


def reunion_1():  # mesa con dos sillas iguales, frente a frente
    o = suelo()
    silla = poly("M168 88q0 -8 8 -8h10q8 0 8 8v104h-26z", H1)
    silla += poly(rect(168, 188, 82, 14), H2) + poly(rect(172, 202, 9, 60)) + poly(rect(236, 202, 9, 60))
    o += silla + espejo(silla)
    o += poly(rect(346, 176, 28, 78), H1) + poly("M300 262q6 -14 60 -14t60 14z", H2)
    o += poly(rect(262, 162, 196, 16), H2)
    papel = poly("M278 160l10 -10h42l-10 10z", w=2)
    o += papel + espejo(papel)
    o += poly("M352 130h16l-2 32h-12z") + P("M353 144h14", w=1.6)
    for x, n in ((236, 46), (396, 46)):
        o += poly(f"M{x} 56q0 -10 10 -10h72q10 0 10 10v28q0 10 -10 10h-{40 if x < 300 else 26}"
                  f"l-12 14v-14h-{20 if x < 300 else 34}q-10 0 -10 -10z")
        o += P(f"M{x + 16} 62h60M{x + 16} 76h40", w=2.4)
    return o


def turismo_1():  # sombrilla, hamaca y sol
    o = suelo() + poly(circ(560, 76, 26), H2) + rayos(560, 76, 36, 36, 0, 330, 12)
    o += P("M306 262L330 92", w=6)
    o += poly("M196 128Q222 44 336 52Q446 62 462 164Q436 146 408 154Q382 132 350 142"
              "Q318 118 286 130Q258 108 226 122Q208 118 196 128z", H1)
    o += P("M286 130Q300 78 336 52M350 142Q356 92 336 52M226 122Q262 68 336 52M408 154Q396 94 336 52", w=2)
    o += poly(circ(337, 48, 5), TINTA)
    o += poly("M392 214h112l58 -54l10 9l-62 60H392z", H2)
    return o + P("M410 230v32M500 230v32M546 188v74", w=5)


def television_1():  # televisor con antena
    o = suelo() + rayos(360, 160, 200, 126, 200, 340, 16, hueco=50)
    o += P("M360 84L318 36M360 84L402 36", w=3.4) + poly(circ(318, 34, 5), TINTA) + poly(circ(402, 34, 5), TINTA)
    o += poly("M222 94q0 -12 12 -12h252q12 0 12 12v140q0 12 -12 12H234q-12 0 -12 -12z", H1)
    o += poly("M242 112q0 -10 10 -10q80 -6 160 0q10 0 10 10v104q0 10 -10 10q-80 6 -160 0q-10 0 -10 -10z")
    o += P("M262 176l40 -56M278 186l44 -62", w=1.8)
    for y in (124, 156):
        o += poly(circ(460, y, 12)) + P(f"M460 {y}l6 -8", w=2.4)
    o += P("M446 188h28M446 200h28M446 212h28", w=2.4)
    return o + poly("M262 246h22l-10 16h-18z", H2) + poly("M458 246h-22l10 16h18z", H2)


def basura_1():  # contenedor
    o = cielo(215) + suelo()
    o += poly("M262 104h196l-18 146H280z", H1)
    for x, d in ((306, 5), (360, 0), (414, -5)):
        o += P(f"M{x} 124L{x + d} 234", w=3)
    o += poly("M248 104q4 -34 34 -34h156q30 0 34 34z", H2) + poly(rect(326, 60, 68, 12))
    o += poly(rect(242, 102, 236, 12))
    o += rueda(296, 248, 14) + rueda(424, 248, 14)
    o += poly("M508 262q-14 -34 10 -56q-8 -8 -2 -14h28q6 6 -2 14q24 22 10 56z", H1)
    return o + P("M518 206h24", w=4) + P("M524 222q-6 14 -2 28", w=1.8)


def discapacidad_1():  # tarjeta con el símbolo de accesibilidad
    o = suelo() + rayos(360, 168, 262, 134, 205, 335, 16)
    o += poly("M204 80q0 -12 12 -12h288q12 0 12 12v170q0 12 -12 12H216q-12 0 -12 -12z")
    o += poly(rect(222, 88, 132, 156), H1) + poly(rect(230, 96, 116, 140))
    o += P(circ(280, 194, 32), w=7) + f'<path d="{rect(276, 150, 46, 40)}" fill="#fff"/>'
    o += poly(circ(276, 116, 10), TINTA)
    o += P("M276 136V178H308L322 214H334M276 154H304", w=9)
    return o + P("M376 104h112", w=8) + renglones(376, 132, 112, 4, 18, 2.4) + poly(rect(376, 212, 44, 26), H2)


def bebe_1():  # cochecito de bebé
    o = cielo(200) + suelo()
    o += poly("M262 142H458Q454 214 384 214H336Q266 214 262 142z", H1)
    o += poly("M360 142V46Q264 50 262 142z", H2) + P("M360 142L292 74M360 142L324 52M360 142L270 106", w=2)
    o += poly(rect(254, 136, 212, 12)) + P("M462 142L506 98q8 -8 18 -2", w=6)
    o += P("M318 214L300 232M402 214L420 232M318 214L420 236M402 214L300 236", w=4)
    return o + rueda(300, 240, 22) + rueda(420, 240, 22)


def calendario_1():  # hoja de calendario con un día marcado
    o = cielo(210) + suelo()
    o += poly(rect(252, 58, 216, 204)) + poly(rect(252, 58, 216, 44), H2)
    for x in (296, 424):
        o += poly(circ(x, 78, 7)) + P(f"M{x} 78V44", w=5)
    for f in range(4):
        for c in range(6):
            o += poly(rect(268 + c * 32, 116 + f * 35, 24, 24), H1 if (f, c) != (2, 3) else "none", 1.8)
    return o + P(circ(376, 198, 25, 23), w=4.5) + P("M368 198l6 8l12 -16", w=3.6)


def cultura_1():  # máscara de teatro y entrada
    o = suelo() + cielo(165, 560)
    m = poly("M204 70q68 26 136 0q14 102 -68 156q-82 -54 -68 -156z", H1)
    m += "".join(poly(f"M{x} 122q16 -18 32 0q-16 8 -32 0z", w=2.4) for x in (226, 286))
    m += poly("M232 158q40 14 80 0q-8 40 -40 40t-40 -40z") + P("M272 128l-8 22h14", w=2.6)
    o += bajar(giro(m, -8, 272, 150), 36)
    t = poly("M400 160h160v28a12 12 0 0 0 0 24v28H400v-28a12 12 0 0 0 0 -24z")
    t += P("M516 164v72", w=2).replace("/>", ' stroke-dasharray="6 6"/>')
    t += letras(462, 200, "ENTRADA", 15) + P("M426 218h72", w=2.4) + poly(circ(536, 200, 9), H2, 2)
    return o + bajar(giro(t, 6, 480, 200), 14)


def campo_1():  # tractor
    o = cielo(190, 560) + suelo()
    o += poly(rect(330, 60, 128, 12), H2) + poly("M344 72h100v90H344z") + P("M392 72v90", w=3)
    o += P("M356 140l20 -34M406 140l20 -34", w=1.4)
    o += poly("M202 166q2 -20 24 -20h118v74H202z", H1) + poly("M344 162h132v58H344z", H1)
    o += P("M220 166v36M232 166v36M244 166v36", w=2) + poly(rect(272, 92, 10, 54), H2)
    o += P("M278 84q-12 -10 2 -20t-2 -20", w=1.6)
    for x, y, r in ((436, 208, 54), (238, 230, 32)):
        o += poly(circ(x, y, r), H2, 3.4) + poly(circ(x, y, r * .6)) + poly(circ(x, y, r * .2), TINTA)
        for i in range(6):
            a = i * math.pi / 3
            o += P(f"M{pt(x, y, r * .24, a)}L{pt(x, y, r * .56, a)}", w=2)
    return o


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
