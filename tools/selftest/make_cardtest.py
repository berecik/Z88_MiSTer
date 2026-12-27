#!/usr/bin/env python3
# make_cardtest.py: a small test ROM for the cards in the slots (run in the simulator in place of OZ).
# Usage: make_cardtest.py out.rom amd|intel|eprom|ram [device code in hex, for amd and intel]
# The card is expected in slot 3 (ram: slot 1), filled with FF (ram: with 00). The test waits half a second, then
# works through its steps. It ends in a loop at 0F00 when all is right, else at 1800 + 2 x the number of the step.
import sys

out, kind = sys.argv[1:3]
dev = int(sys.argv[3], 16) if len(sys.argv) > 3 else 0
code = bytearray()
step = 0


def bind(bank):  # bank into segment 1 (4000-7FFF)
    code.extend((0x3E, bank, 0xD3, 0xD1))


def wr(addr, val):
    code.extend((0x3E, val, 0x32, addr & 255, addr >> 8))


def port(p, val):
    code.extend((0x3E, val, 0xD3, p))


def expect(addr, val):  # ld a,(addr); cp val; jp nz,fail
    global step
    step += 1
    fail = 0x1800 + 2 * step
    code.extend((0x3A, addr & 255, addr >> 8, 0xFE, val, 0xC2, fail & 255, fail >> 8))


def amd(cmd):
    wr(0x4555, 0xAA); wr(0x42AA, 0x55); wr(0x4555, cmd)


code.extend((0xF3, 0x01, 0x00, 0x00, 0x0B, 0x78, 0xB1, 0x20, 0xFB))  # di; ld bc,0; dec bc; ld a,b; or c; jr nz
if kind == "amd":
    bind(0xC0)
    amd(0x90); expect(0x4000, 0x01); expect(0x4001, dev); wr(0x4000, 0xF0)   # 1, 2: identification
    expect(0x4100, 0xFF)                                                    # 3: back in the memory, erased
    amd(0xA0); wr(0x4100, 0x5A); expect(0x4100, 0x5A)                        # 4: program a byte
    amd(0xA0); wr(0x4100, 0xA5); expect(0x4100, 0x00)                        # 5: programming only clears bits
    bind(0xC5); amd(0xA0); wr(0x4200, 0x3C); expect(0x4200, 0x3C)            # 6: another bank
    bind(0xC0); expect(0x4200, 0xFF)                                        # 7: ... and not this one
    amd(0x80); wr(0x4555, 0xAA); wr(0x42AA, 0x55); wr(0x4000, 0x30)          # erase the sector of bank C0
    expect(0x4100, 0xFF)                                                    # 8
    bind(0xC5); expect(0x4200, 0x3C)                                        # 9: the other sector is untouched
    wr(0x4200, 0x00); expect(0x4200, 0x3C)                                  # 10: a plain write changes nothing
elif kind == "intel":
    bind(0xC0)
    wr(0x4000, 0x90); expect(0x4000, 0x89); expect(0x4001, dev); wr(0x4000, 0xFF)   # 1, 2
    expect(0x4100, 0xFF)                                                    # 3
    wr(0x4100, 0x40); wr(0x4100, 0x5A); wr(0x4100, 0x70); expect(0x4100, 0x98)      # 4: no programming voltage
    wr(0x4100, 0x50); wr(0x4100, 0xFF); expect(0x4100, 0xFF)                # 5: nothing was written
    port(0xB0, 0x03)                                                        # VPP on
    wr(0x4100, 0x40); wr(0x4100, 0x5A); wr(0x4100, 0x70); expect(0x4100, 0x80)      # 6: ready, no error
    wr(0x4100, 0xFF); expect(0x4100, 0x5A)                                  # 7
    wr(0x4000, 0x20); wr(0x4000, 0xD0); wr(0x4000, 0x70); expect(0x4000, 0x80)      # 8: erase the block
    wr(0x4000, 0xFF); expect(0x4100, 0xFF)                                  # 9
elif kind == "eprom":
    bind(0xC0)
    expect(0x4100, 0xFF)                                                    # 1
    wr(0x4100, 0x5A); expect(0x4100, 0xFF)                                  # 2: not in programming mode
    port(0xB0, 0x0A); wr(0x4100, 0x5A); port(0xB0, 0x00); expect(0x4100, 0x5A)      # 3
    port(0xB0, 0x0A); wr(0x4100, 0xA5); port(0xB0, 0x00); expect(0x4100, 0x00)      # 4: only clears bits
elif kind == "ram":
    bind(0x40)
    expect(0x4100, 0x00)                                                    # 1
    wr(0x4100, 0x5A); expect(0x4100, 0x5A)                                  # 2
    bind(0x60); expect(0x4100, 0x5A)                                        # 3: a 512 KB card repeats in the slot
    bind(0x41); expect(0x4100, 0x00)                                        # 4: another bank
    bind(0x80); expect(0x4100, 0xFF)                                        # 5: slot 2 is empty
code.extend((0xC3, 0x00, 0x0F))
bank0 = bytearray([0xFF]) * 16384
bank0[0:4] = b"\xF3\xC3\x40\x00"
bank0[0x38:0x3B] = b"\xC3\x40\x00"
bank0[0x40 : 0x40 + len(code)] = code
bank0[0x0F00:0x0F02] = b"\x18\xFE"
for a in range(0x1800, 0x1900, 2):
    bank0[a : a + 2] = b"\x18\xFE"
open(out, "wb").write(bytes(bank0) + b"\xFF" * (7 * 16384))
