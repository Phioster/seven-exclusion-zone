#!/usr/bin/env python3
"""Vorschaublatt als Gitter fuer Figuren und Gegenstaende.
Aufruf: gitterblatt.py <blatt.png> <spalten> <vergroesserung> pfad:Beschriftung ..."""
import sys
from PIL import Image, ImageDraw, ImageFont
blatt, spalten, mal = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
F = ImageFont.truetype("/system/fonts/Roboto-Regular.ttf", 20)
e = [(Image.open(a.split(":", 1)[0]).convert("RGBA"), a.split(":", 1)[1]) for a in sys.argv[4:]]
zw = max(b.width for b, _ in e) * mal + 16; zh = max(b.height for b, _ in e) * mal + 44
reihen = (len(e) + spalten - 1) // spalten
B = Image.new("RGBA", (spalten * zw + 16, reihen * zh + 16), (46, 56, 51, 255)); D = ImageDraw.Draw(B)
for i, (b, t) in enumerate(e):
    x = 16 + (i % spalten) * zw; y = 12 + (i // spalten) * zh
    g = b.resize((b.width * mal, b.height * mal), Image.NEAREST)
    B.alpha_composite(g, (x + (zw - 16 - g.width) // 2, y + (zh - 44 - g.height)))
    D.text((x, y + zh - 40), t, font=F, fill=(225, 220, 200))
B.convert("RGB").save(blatt); print(blatt, B.size)
