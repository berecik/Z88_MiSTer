#!/usr/bin/env python3
# make_help.py: makes rtl/help_text.hex and rtl/help_font.hex (the key panel under the LCD) from help/keys.txt.
# The panel is 80 x 16 characters of 8x16 pixels. In the text {0}-{5} choose the colour: white, yellow, green, red,
# blue, grey. The font is Terminus 8x16 (help/terminus-8x16.txt), made bold by drawing every pixel twice.
import os

P = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 80, 16
page = [[(" ", 0)] * W for _ in range(H)]
for y, l in enumerate(open(P + "/help/keys.txt", encoding="utf8").read().rstrip("\n").split("\n")):
    x, k, i = 1, 0, 0
    while i < len(l):
        if l[i] == "{" and l[i + 2 : i + 3] == "}":
            k = int(l[i + 1])
            i += 3
            continue
        assert x < W and y < H, (l, x, y)
        page[y][x] = (l[i], k)
        x += 1
        i += 1
G = {}
for l in open(P + "/help/terminus-8x16.txt"):
    if not l.startswith("#"):
        a = [int(v, 16) for v in l.split()]
        G[a[0]] = [(r | r >> 1) & 255 for r in a[1:]]
with open(P + "/rtl/help_font.hex", "w") as f:  # address = character (7 bits), row (4 bits)
    for z in range(128):
        f.write(" ".join("%02X" % v for v in G.get(z, [0] * 16)) + "\n")
with open(P + "/rtl/help_text.hex", "w") as f:  # address = row (4 bits), column (7 bits); value = colour (3 bits), character (7 bits)
    for y in range(H):
        f.write(" ".join("%03X" % (page[y][x][1] << 7 | ord(page[y][x][0]) if x < W else 0) for x in range(128)) + "\n")
