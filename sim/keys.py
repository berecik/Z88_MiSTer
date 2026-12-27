#!/usr/bin/env python3
# keys.py START "text with {enter} {tab} {menu} {diamond} {square+b} {wait} ..." -> key schedule for test_start
import sys, re
SH = {'"': "'", ':': ';', '+': '=', '(': '9', ')': '0', '*': '8', '$': '4', '!': '1', '?': '/', '<': 'r62', '>': '.', '_': '-', '%': '5', '&': '7', '@': '2', '#': '3', '^': '6'}
t = int(sys.argv[1]); gap = int(sys.argv[3]) if len(sys.argv) > 3 else 130; out = []
for m in re.finditer(r"\{([^}]*)\}|(.)", sys.argv[2], re.S):
    if m.group(1) is not None:
        k = m.group(1)
        if k.startswith("wait"): t += int(k[4:] or 1000); continue
    else:
        c = m.group(2)
        k = "r62" if c == "," else "space" if c == " " else "lshift+" + c.lower() if c.isupper() else "lshift+" + SH[c] if c in SH else c
    out.append("%d:%s" % (t, k)); t += gap + (60 if "+" in k else 0)
print(",".join(out)); print(t, file=sys.stderr)
