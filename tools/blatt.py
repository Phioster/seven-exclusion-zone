#!/usr/bin/env python3
"""Laedt fertige PixelLab-Bilder und baut ein Vorschaublatt.
Aufruf: blatt.py <ordner> <blatt.png> <vergroesserung> name:job_id:Beschriftung ...
Die Bilder landen als <ordner>/<name>.png. Laeuft auch auf dem Handy (nur Herunterladen und Zusammensetzen)."""
import sys, os, subprocess
from PIL import Image, ImageDraw, ImageFont
ordner, blatt, mal = sys.argv[1], sys.argv[2], int(sys.argv[3])
os.makedirs(ordner, exist_ok=True)
F = ImageFont.truetype("/system/fonts/Roboto-Regular.ttf", 26)
bilder = []
for e in sys.argv[4:]:
    name, job, text = e.split(":", 2)
    pfad = f"{ordner}/{name}.png"
    if job != "-":
        subprocess.run(["curl", "-sS", "-m", "60", "-o", pfad, f"https://api.pixellab.ai/mcp/images/{job}/download"], check=True)
    bilder.append((Image.open(pfad).convert("RGBA"), text))
breit = max(760, max(b.width * mal for b, _ in bilder) + 40)
hoch = sum(b.height * mal + 62 for b, _ in bilder) + 20
B = Image.new("RGBA", (breit, hoch), (18, 20, 19, 255)); D = ImageDraw.Draw(B); y = 16
for b, text in bilder:
    D.text((20, y), text, font=F, fill=(220, 215, 190)); y += 38
    B.alpha_composite(b.resize((b.width * mal, b.height * mal), Image.NEAREST), (20, y)); y += b.height * mal + 24
B.convert("RGB").save(blatt); print(blatt, B.size)
