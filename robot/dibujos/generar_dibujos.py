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
