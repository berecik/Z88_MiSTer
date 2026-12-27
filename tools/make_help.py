#!/usr/bin/env python3
# make_help.py: makes rtl/help_text.hex and rtl/help_font.hex (the key panel under the LCD) from help/keys.txt.
# The panel is 80 x 16 characters of 8x16 pixels. In the text {0}-{5} choose the colour: white, yellow, green, red,
# blue, grey. The font is Terminus 8x16 (help/terminus-8x16.txt), made bold by drawing every pixel twice.
# "[]" and "<>" in the text become the SQUARE and DIAMOND signs of the Z88 keys, drawn here, two characters wide.
import os

P = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 80, 16
page = [[(" ", 0)] * W for _ in range(H)]
SQUARE = [0, 0, 0, 0x3FFC, 0x3FFC, 0x300C, 0x300C, 0x300C, 0x300C, 0x300C, 0x300C, 0x3FFC, 0x3FFC, 0, 0, 0]
DIAMOND = [0, 0, 0x0180, 0x03C0, 0x0660, 0x0C30, 0x1818, 0x300C, 0x300C, 0x1818, 0x0C30, 0x0660, 0x03C0, 0x0180, 0, 0]
for y, l in enumerate(open(P + "/help/keys.txt", encoding="utf8").read().rstrip("\n").split("\n")):
    l = l.replace("[]", "\x01\x02").replace("<>", "\x03\x04")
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
for code, sign in ((1, SQUARE), (3, DIAMOND)):
    G[code] = [r >> 8 for r in sign]
    G[code + 1] = [r & 255 for r in sign]
with open(P + "/rtl/help_font.hex", "w") as f:  # address = character (7 bits), row (4 bits)
    for z in range(128):
        f.write(" ".join("%02X" % v for v in G.get(z, [0] * 16)) + "\n")
with open(P + "/rtl/help_text.hex", "w") as f:  # address = row (4 bits), column (7 bits); value = colour (3 bits), character (7 bits)
    for y in range(H):
        f.write(" ".join("%03X" % (page[y][x][1] << 7 | ord(page[y][x][0]) if x < W else 0) for x in range(128)) + "\n")
