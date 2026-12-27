# Self-test image for the Z88 core: bank 0 = test program, banks 8-15 = a copy of a real ROM to compare.
# Result is shown by the address where the program loops:
#   0F00 all passed; 1400+2n ROM block n differs (n = bank*64 + page, bank 0-7 of the copy);
#   1800+2b RAM bank 20+b failed alone; 1880+2b RAM bank 20+b failed after all banks were written
import sys
rom = open(sys.argv[1], 'rb').read()
assert len(rom) == 131072
code = bytearray(); labels = {}; fix = []
def L(n): labels[n] = len(code)
def B(*b): code.extend(b)
def JR(op, n): code.extend((op, 0)); fix.append((len(code) - 1, n, 'r'))
def JP(op, n): code.extend((op, 0, 0)); fix.append((len(code) - 2, n, 'a'))
B(0xF3)                              # di
B(0xD9, 0x21, 0x00, 0x04, 0xD9)      # exx; ld hl,0400 (table); exx
B(0x3E, 0x08)                        # ld a,8
L('bank'); B(0xD3, 0xD3, 0x08)       # out (D3),a; ex af,af'
B(0x21, 0x00, 0xC0)                  # ld hl,C000
L('block'); B(0x11, 0, 0, 0x06, 0)   # ld de,0; ld b,0
L('byte'); B(0x7E, 0x83, 0x5F)       # ld a,(hl); add a,e; ld e,a
JR(0x30, 'nc'); B(0x14)              # jr nc; inc d
L('nc'); B(0x23); JR(0x10, 'byte')   # inc hl; djnz
B(0xD9, 0x7E, 0x23, 0xD9, 0xBB); JR(0x20, 'f1')   # exx; ld a,(hl); inc hl; exx; cp e; jr nz
B(0xD9, 0x7E, 0x23, 0xD9, 0xBA); JR(0x20, 'f2')   # same, cp d
B(0x7C, 0xB7); JR(0x20, 'block')     # ld a,h; or a; jr nz
B(0x08, 0x3C, 0xFE, 0x10); JR(0x20, 'bank')       # ex af,af'; inc a; cp 16; jr nz
JR(0x18, 'ram')
L('f2'); B(0xD9, 0x2B, 0xD9)         # exx; dec hl; exx
L('f1'); B(0xD9, 0x2B, 0x11, 0x00, 0x10, 0x19, 0xE9)   # exx; dec hl; ld de,1000; add hl,de; jp (hl)
# RAM: pattern = h*3 + l + c (c = bank, or its complement in d... kept simple: xor with e)
def fill():   # write the pattern to C000-FFFF; c = bank, e = xor value
    n = len(code)
    B(0x21, 0x00, 0xC0)
    L('w%d' % n); B(0x7C, 0x87, 0x84, 0x85, 0x81, 0xAB, 0x77, 0x23, 0x7C, 0xB7); JR(0x20, 'w%d' % n)
def check(fail):
    n = len(code)
    B(0x21, 0x00, 0xC0)
    L('v%d' % n); B(0x7C, 0x87, 0x84, 0x85, 0x81, 0xAB, 0xBE); JP(0xC2, fail); B(0x23, 0x7C, 0xB7); JR(0x20, 'v%d' % n)
L('ram'); B(0x1E, 0x00)              # ld e,0
L('passA'); B(0x0E, 0x20)            # ld c,20
L('a1'); B(0x79, 0xD3, 0xD3)         # ld a,c; out (D3),a
fill(); check('failA')
B(0x0C, 0x79, 0xFE, 0x40); JR(0x20, 'a1')         # inc c; ld a,c; cp 40; jr nz
B(0x7B, 0x2F, 0x5F, 0xB7); JR(0x20, 'passA')      # ld a,e; cpl; ld e,a; or a; jr nz (second round with FF)
B(0x0E, 0x20)
L('b1'); B(0x79, 0xD3, 0xD3); fill(); B(0x0C, 0x79, 0xFE, 0x40); JR(0x20, 'b1')
B(0x0E, 0x20)
L('b2'); B(0x79, 0xD3, 0xD3); check('failB'); B(0x0C, 0x79, 0xFE, 0x40); JR(0x20, 'b2')
JP(0xC3, 'pass')
L('failA'); B(0x79, 0xD6, 0x20, 0x87, 0x6F, 0x26, 0x18, 0xE9)          # ld a,c; sub 20; add a,a; ld l,a; ld h,18; jp (hl)
L('failB')
rep = sys.argv[3] if len(sys.argv) > 3 else 'bank'
if rep == 'bank': B(0x79, 0xD6, 0x20, 0x87, 0xC6, 0x80)
elif rep == 'h':  B(0x7C, 0xD6, 0xC0, 0x87)          # page - C0
elif rep == 'lhi': B(0x7D, 0x0F, 0x0F, 0x0F, 0xE6, 0x1E)   # l >> 4, times 2
elif rep == 'llo': B(0x7D, 0xE6, 0x0F, 0x87)         # l & 15, times 2
elif rep == 'vhi': B(0x7E, 0x0F, 0x0F, 0x0F, 0xE6, 0x1E)
elif rep == 'vlo': B(0x7E, 0xE6, 0x0F, 0x87)
elif rep == 'ehi': B(0x0F, 0x0F, 0x0F, 0xE6, 0x1E)   # expected value is in a
elif rep == 'elo': B(0xE6, 0x0F, 0x87)
B(0x6F, 0x26, 0x18, 0xE9)
assert len(code) < 0x3C0
labels['pass'] = 0x0F00
for pos, n, kind in fix:
    if kind == 'r':
        d = labels[n] - (pos + 1); assert -128 <= d < 128, n; code[pos] = d & 255
    else:
        t = labels[n] if n == 'pass' else labels[n] + 0x40; code[pos] = t & 255; code[pos + 1] = t >> 8
bank0 = bytearray([0xFF]) * 16384
bank0[0:4] = b'\xF3\xC3\x40\x00'; bank0[0x38:0x3B] = b'\xC3\x40\x00'   # entry also for a start through RST 38
bank0[0x40:0x40 + len(code)] = code
for n in range(512):
    s = sum(rom[n * 256:(n + 1) * 256]) & 0xFFFF
    bank0[0x400 + 2 * n] = s & 255; bank0[0x401 + 2 * n] = s >> 8
bank0[0x0F00:0x0F02] = b'\x18\xFE'
for a in range(0x1400, 0x1900, 2): bank0[a:a + 2] = b'\x18\xFE'
img = bytes(bank0) + b'\xFF' * (7 * 16384) + rom
open(sys.argv[2], 'wb').write(img)
print(len(code), len(img))
