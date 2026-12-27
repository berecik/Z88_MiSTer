# RAM-only self-test variants: write all banks 20-3F, then check them. Loops at 0F00 when all is right, else at
# 1800 + 2x, where x depends on "report": bank-20, page-C0, low address / 2, or the wrong value read / 2.
import sys
out, order, report = sys.argv[1:4]
code = bytearray(); labels = {}; fix = []
ORG = 0x40
def L(n): labels[n] = len(code) + ORG
def B(*b): code.extend(b)
def JR(op, n): code.extend((op, 0)); fix.append((len(code) - 1, n, 'r'))
def JP(op, n): code.extend((op, 0, 0)); fix.append((len(code) - 2, n, 'a'))
first, last, step = (0x20, 0x40, 0x0C) if order == 'up' else (0x3F, 0x1F, 0x0D)   # inc c / dec c
pre = len(sys.argv) > 4
if pre:   # first fill everything with the complement pattern
    B(0x1E, 0xFF, 0x0E, 0x20)
    L('p1'); B(0x79, 0xD3, 0xD3, 0x21, 0x00, 0xC0)
    L('pw'); B(0x7C, 0x87, 0x84, 0x85, 0x81, 0xAB, 0x77, 0x23, 0x7C, 0xB7); JR(0x20, 'pw')
    B(0x0C, 0x79, 0xFE, 0x40); JR(0x20, 'p1')
B(0x1E, 0x00)
L('again'); B(0x0E, first)
L('b1'); B(0x79, 0xD3, 0xD3, 0x21, 0x00, 0xC0)
L('w'); B(0x7C, 0x87, 0x84, 0x85, 0x81, 0xAB, 0x77, 0x23, 0x7C, 0xB7); JR(0x20, 'w')
B(step, 0x79, 0xFE, last); JR(0x20, 'b1')
B(0x0E, 0x20)
L('b2'); B(0x79, 0xD3, 0xD3, 0x21, 0x00, 0xC0)
L('v'); B(0x7C, 0x87, 0x84, 0x85, 0x81, 0xAB, 0xBE); JP(0xC2, 'fail'); B(0x23, 0x7C, 0xB7); JR(0x20, 'v')
B(0x0C, 0x79, 0xFE, 0x40); JR(0x20, 'b2')
B(0x7B, 0x2F, 0x5F) if report.startswith('loop') else None   # ld a,e; cpl; ld e,a
JP(0xC3, 'again' if report.startswith('loop') else 'pass')
L('fail')
if report in ('bank', 'loop'): B(0x79, 0xD6, 0x20, 0x87)          # ld a,c; sub 20; add a,a
elif report == 'h':  B(0x7C, 0xD6, 0xC0, 0x87)          # ld a,h; sub C0; add a,a
elif report == 'l':  B(0x7D, 0xE6, 0xFE)                # ld a,l; and FE
elif report == 'val': B(0x7E, 0xE6, 0xFE)               # ld a,(hl); and FE
elif report == 'exp': B(0xE6, 0xFE)                     # expected value (in a); and FE
B(0x6F, 0x26, 0x18, 0xE9)                               # ld l,a; ld h,18; jp (hl)
labels['pass'] = 0x0F00
for pos, n, kind in fix:
    if kind == 'r':
        d = labels[n] - (pos + 1 + ORG); assert -128 <= d < 128, n; code[pos] = d & 255
    else:
        code[pos] = labels[n] & 255; code[pos + 1] = labels[n] >> 8
bank0 = bytearray([0xFF]) * 16384
bank0[0:4] = b'\xF3\xC3\x40\x00'; bank0[0x38:0x3B] = b'\xC3\x40\x00'
bank0[ORG:ORG + len(code)] = code
bank0[0x0F00:0x0F02] = b'\x18\xFE'
for a in range(0x1800, 0x1900, 2): bank0[a:a + 2] = b'\x18\xFE'
open(out, 'wb').write(bytes(bank0) + b'\xFF' * (15 * 16384))
