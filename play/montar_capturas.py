"""Monta las capturas de Google Play: titular arriba y pantalla real debajo.

Lee play/titulares.json y las pantallas de play/graficos/pantallas/, y deja
el resultado en play/graficos/capturas/ (1080 x 1920, sin marco de móvil,
como pide Google). Uso: python3 play/montar_capturas.py
"""
import json
import pathlib

from PIL import Image, ImageDraw, ImageFont

RAIZ = pathlib.Path(__file__).resolve().parent
W, H = 1080, 1920
ALTO_TITULAR = 360  # menos del 20 % de la imagen, como recomienda Google
FONDOS = {
    "dia": ((0xF4, 0xEF, 0xE3), (0x1B, 0x2A, 0x41)),  # papel y tinta
    "noche": ((0x0F, 0x1A, 0x2A), (0xED, 0xE4, 0xCF)),  # noche y crema
}
BORDE = {"dia": (0xDC, 0xD2, 0xBD), "noche": (0x2A, 0x3A, 0x55)}


def redondear(im, r):
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, *im.size), r, fill=255)
    out = Image.new("RGBA", im.size)
    out.paste(im, (0, 0), m)
    return out


def montar(n, c, fuente):
    fondo, tinta = FONDOS[c.get("fondo", "dia")]
    lienzo = Image.new("RGB", (W, H), fondo)
    d = ImageDraw.Draw(lienzo)
    d.multiline_text(
        (W // 2, ALTO_TITULAR // 2 + 20), c["titular"], font=fuente, fill=tinta,
        anchor="mm", align="center", spacing=14,
    )
    pant = Image.open(RAIZ / "graficos/pantallas" / f"{c['pantalla']}.png").convert("RGB")
    alto = H - ALTO_TITULAR - 40
    ancho = round(pant.width * alto / pant.height)
    pant = redondear(pant.resize((ancho, alto), Image.LANCZOS), 36)
    x = (W - ancho) // 2
    sombra = Image.new("RGBA", (ancho, alto), (0, 0, 0, 40))
    lienzo.paste(sombra, (x + 4, ALTO_TITULAR + 8), redondear(sombra, 36))
    lienzo.paste(pant, (x, ALTO_TITULAR), pant)
    d.rounded_rectangle(
        (x - 2, ALTO_TITULAR - 2, x + ancho + 1, ALTO_TITULAR + alto + 1), 38,
        outline=BORDE[c.get("fondo", "dia")], width=3,
    )
    nombre = f"{n}-{c['pantalla']}.png"
    lienzo.save(RAIZ / "graficos/capturas" / nombre, optimize=True)
    return nombre


def main():
    datos = json.loads((RAIZ / "titulares.json").read_text(encoding="utf-8"))
    fuente = ImageFont.truetype(str(RAIZ / "fuentes/Fraunces.ttf"), 70)
    salida = RAIZ / "graficos/capturas"
    salida.mkdir(exist_ok=True)
    for f in salida.glob("*.png"):
        f.unlink()
    for n, c in enumerate(datos["capturas"], 1):
        print(montar(n, c, fuente))


if __name__ == "__main__":
    main()
