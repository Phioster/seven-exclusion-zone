#!/usr/bin/env python3
"""Dunkelt leuchtende Fenster und Innenraeume in einem Schauplatzbild ab.
Aufruf: dunkel.py <ein.png> <aus.png> [x0 y0 x1 y1]  (ohne Kasten: Umriss der gelben Flaechen plus Rand)"""
import sys
from PIL import Image
WARM = {(140,122,52):(34,42,38), (138,74,44):(42,49,56), (117,89,58):(46,56,51), (122,42,34):(43,34,25),
        (110,53,36):(34,42,38), (110,116,54):(46,56,51), (82,90,42):(34,42,38)}
GELB = (140,122,52)
i = Image.open(sys.argv[1]).convert("RGB"); p = i.load(); w, h = i.size
if len(sys.argv) >= 7:
    x0, y0, x1, y1 = map(int, sys.argv[3:7])
else:
    xs = [x for y in range(h) for x in range(w) if p[x, y] == GELB]; ys = [y for y in range(h) for x in range(w) if p[x, y] == GELB]
    if not xs: i.save(sys.argv[2]); sys.exit()
    x0, y0, x1, y1 = max(min(xs)-3, 0), max(min(ys)-3, 0), min(max(xs)+4, w), min(max(ys)+4, h)
o = i.copy(); q = o.load()
for y in range(y0, y1):
    for x in range(x0, x1):
        c = p[x, y]
        if c in WARM: q[x, y] = WARM[c]
        elif c[0] > 140 and any(p[min(w-1, max(0, x+dx)), min(h-1, max(0, y+dy))] in WARM for dx in (-1,0,1) for dy in (-1,0,1)): q[x, y] = (61,70,76)
o.save(sys.argv[2]); print(sys.argv[2], (x0, y0, x1, y1))
