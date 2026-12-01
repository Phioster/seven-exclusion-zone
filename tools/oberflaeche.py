#!/usr/bin/env python3
"""Malt alle Bilder der Rostblech-Oberflaeche nach assets/ui/thema/.
Aufruf aus dem Projektordner: python3 tools/oberflaeche.py
Ein Oberflaechen-Pixel wird 4x4 Bildpixel gross gespeichert. Fester Zufallskeim: jeder Lauf ergibt dieselben Dateien."""
import os, random
from PIL import Image

M = 4
ZIEL = "assets/ui/thema"
os.makedirs(ZIEL, exist_ok=True)

def hx(s, a=255):
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)

def dunkler(s, anteil=0.5):
    r, g, b, _ = hx(s)
    return "%02x%02x%02x" % (int(r * (1 - anteil) + 0.5), int(g * (1 - anteil) + 0.5), int(b * (1 - anteil) + 0.5))

SCHWARZ, TIEF, GRUND, MITTEL, HELL, NIETE = "0e1110", "171c1a", "2e3833", "3c4841", "4d5a50", "788374"
FLECK = ["3c4841", "40301f", "6e3524", "222a26"]
WARN = "d6a828"
SIGNAL = {"rot": "b3392f", "gelb": "d9a520", "tuerkis": "3fb8a8", "gruen": "6f8a5a", "blau": "5a7f9a", "orange": "c9772e"}

def speichere(im, name):
    im.resize((im.width * M, im.height * M), Image.NEAREST).save(f"{ZIEL}/{name}.png")

def platte(w, h, grund, hell, dunkel, flecken, keim, nieten=True, dichte=0.10, gedrueckt=False):
    rnd = random.Random(keim)
    im = Image.new("RGBA", (w, h), hx(grund))
    for _ in range(int(w * h * dichte)):
        x, y = rnd.randrange(1, w - 1), rnd.randrange(1, h - 1)
        c = hx(rnd.choice(flecken))
        for k in range(rnd.choice([1, 1, 2, 3])):
            if x + k < w - 1:
                im.putpixel((x + k, y), c)
    a, b = (dunkel, hell) if gedrueckt else (hell, dunkel)
    for x in range(1, w - 1):
        im.putpixel((x, 1), hx(a)); im.putpixel((x, h - 2), hx(b))
    for y in range(1, h - 1):
        im.putpixel((1, y), hx(a)); im.putpixel((w - 2, y), hx(b))
    for x in range(w):
        im.putpixel((x, 0), hx(SCHWARZ)); im.putpixel((x, h - 1), hx(SCHWARZ))
    for y in range(h):
        im.putpixel((0, y), hx(SCHWARZ)); im.putpixel((w - 1, y), hx(SCHWARZ))
    if nieten:
        for nx, ny in ((2, 2), (w - 4, 2), (2, h - 4), (w - 4, h - 4)):
            im.putpixel((nx, ny), hx(NIETE)); im.putpixel((nx + 1, ny + 1), hx(TIEF))
    return im

def mulde(w, h, grund, keim, dichte=0.03):
    rnd = random.Random(keim)
    im = Image.new("RGBA", (w, h), hx(grund))
    for _ in range(int(w * h * dichte)):
        im.putpixel((rnd.randrange(2, w - 2), rnd.randrange(2, h - 2)), hx(rnd.choice(["1c2024", "222a26"])))
    for x in range(w):
        im.putpixel((x, 0), hx(SCHWARZ)); im.putpixel((x, h - 1), hx(HELL))
    for y in range(h):
        im.putpixel((0, y), hx(SCHWARZ)); im.putpixel((w - 1, y), hx(HELL))
    for x in range(1, w - 1):
        im.putpixel((x, 1), hx(SCHWARZ))
    for y in range(1, h - 1):
        im.putpixel((1, y), hx(SCHWARZ))
    return im

def mit_streifen(im):
    """Warnstreifen oben und unten, nur ueber der kachelnden Mitte (Spalten 4 bis Breite-4)."""
    w, h = im.size
    for x in range(4, w - 4):
        for k in range(3):
            c = hx(WARN) if ((x + k) // 3) % 2 == 0 else hx(TIEF)
            im.putpixel((x, 2 + k), c); im.putpixel((x, h - 5 + k), c)
        im.putpixel((x, 5), hx(TIEF)); im.putpixel((x, h - 6), hx(TIEF))
    return im

speichere(platte(40, 40, GRUND, HELL, TIEF, FLECK, 1, dichte=0.035), "blech")
speichere(platte(40, 40, MITTEL, "606d60", TIEF, FLECK, 2, dichte=0.045), "knopf")
speichere(platte(40, 40, GRUND, "606d60", TIEF, FLECK, 2, dichte=0.045, gedrueckt=True), "knopf_gedrueckt")
speichere(platte(40, 40, TIEF, "222a26", SCHWARZ, ["1c2024", "222a26"], 3, nieten=False, dichte=0.04), "knopf_gesperrt")
speichere(mit_streifen(platte(44, 40, MITTEL, "606d60", TIEF, FLECK, 4, dichte=0.045)), "haupt")
speichere(mit_streifen(platte(44, 40, GRUND, "606d60", TIEF, FLECK, 4, dichte=0.045, gedrueckt=True)), "haupt_gedrueckt")
for i, (name, farbe) in enumerate(SIGNAL.items()):
    grund = dunkler(farbe)
    lack = [grund, grund, MITTEL, TIEF]
    speichere(platte(40, 40, grund, farbe, TIEF, lack, 10 + i, dichte=0.045), f"knopf_{name}")
    speichere(platte(40, 40, grund, farbe, TIEF, lack, 10 + i, dichte=0.045, gedrueckt=True), f"knopf_{name}_gedrueckt")
speichere(mulde(40, 40, TIEF, 20, dichte=0.015), "mulde")
speichere(mulde(24, 24, "222a26", 21, dichte=0.0), "fach")
speichere(mulde(24, 24, TIEF, 22, dichte=0.0), "fach_leer")
speichere(platte(24, 16, MITTEL, "606d60", TIEF, FLECK, 23), "schild")

rahmen = platte(24, 24, GRUND, HELL, TIEF, FLECK, 24, nieten=False)
for y in range(3, 21):
    for x in range(3, 21):
        rahmen.putpixel((x, y), hx(SCHWARZ) if x in (3, 20) or y in (3, 20) else (0, 0, 0, 0))
speichere(rahmen, "rahmen")

trenner = Image.new("RGBA", (8, 2), hx(SCHWARZ))
for x in range(8):
    trenner.putpixel((x, 1), hx(HELL))
speichere(trenner, "trenner")

# Sinnbilder der Werte, 9x9 Oberflaechen-Pixel: 1 = Farbe des Werts, 3 = heller Glanz bzw. Knochen, 4 = gelber Kern.
SINN = {
 "leben": ("b3392f", [
  ".11...11.",
  "1331.1111",
  "131111111",
  "111111111",
  "111111111",
  ".1111111.",
  "..11111..",
  "...111...",
  "....1...."]),
 "energie": ("6f8a5a", [
  "....1111.",
  "...1111..",
  "..1111...",
  ".1111....",
  ".1111111.",
  "....1111.",
  "...1111..",
  "..111....",
  ".11......"]),
 "hunger": ("c9772e", [
  "....1111.",
  "...111311",
  "..1111131",
  "..1111111",
  "..1111111",
  "...11111.",
  "..3311...",
  "333......",
  "33......."]),
 "durst": ("5a7f9a", [
  "....1....",
  "....1....",
  "...111...",
  "...111...",
  "..11111..",
  ".1311111.",
  ".1311111.",
  ".1131111.",
  "..11111.."]),
 "waerme": ("d2542b", [
  "....1....",
  "...11....",
  "...111.1.",
  "..1111.1.",
  ".1111111.",
  ".1114111.",
  ".1144411.",
  ".1144411.",
  "..11111.."]),
 "strahlung": ("d9a520", [
  ".11...11.",
  "1111.1111",
  "1111.1111",
  ".11...11.",
  "....1....",
  ".........",
  "...111...",
  "..11111..",
  "..11111.."]),
}
for name, (farbe, zeilen) in SINN.items():
    im = Image.new("RGBA", (9, 9), (0, 0, 0, 0))
    for y, z in enumerate(zeilen):
        for x, c in enumerate(z):
            if c == "1":
                im.putpixel((x, y), hx(farbe))
            elif c == "3":
                im.putpixel((x, y), hx("aeb3a2"))
            elif c == "4":
                im.putpixel((x, y), hx("d9a520"))
    speichere(im, f"sinn_{name}")
print(sorted(os.listdir(ZIEL)))
