#!/usr/bin/env python3
# make_help.py: makes rtl/help_text.hex and rtl/help_font.hex (the key panel under the LCD) from help/keys.txt.
# In the text {0}-{5} choose the colour: white, yellow, green, red, blue, grey.
import os

P = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 160, 16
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
charset = sorted({c for row in page for c, _ in row})
assert charset[0] == " " and len(charset) <= 128, len(charset)
G = {}
code = None
bitmap = None
for l in open(P + "/help/4x6.bdf", encoding="latin1"):
    a = l.split()
    if a[0] == "ENCODING":
        code = int(a[1])
    elif a[0] == "BBX":
        bw, bh, bx, by = map(int, a[1:])
    elif a[0] == "BITMAP":
        bitmap = []
    elif a[0] == "ENDCHAR":
        g = [0] * 8
        top = 1 + 5 - (by + bh)  # text line: 5 rows above the base line, 1 below; rows 0 and 7 are empty
        for i, b in enumerate(bitmap):
            g[top + i] = (b >> 4) >> bx
        G[code] = g
        bitmap = None
    elif bitmap is not None:
        bitmap.append(int(a[0], 16))
with open(P + "/rtl/help_font.hex", "w") as f:
    for z in range(128):
        f.write(" ".join("%X" % (v & 15) for v in (G[ord(charset[z])] if z < len(charset) else [0] * 8)) + "\n")
with open(P + "/rtl/help_text.hex", "w") as f:  # address = row (4 bits), column (8 bits)
    for y in range(H):
        f.write(" ".join("%03X" % (page[y][x][1] << 7 | charset.index(page[y][x][0]) if x < W else 0) for x in range(256)) + "\n")
print("characters:", len(charset))
