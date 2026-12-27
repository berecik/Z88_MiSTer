; hello.asm: a first assembler program for the Cambridge Z88, built with z88dk (z80asm).
; It runs from BBC BASIC:  RUN "HELLOASM.BAS"
; Build: make -C dev asm       (zcc +z88 hello.asm -o helloasm.bas)
; The text is written with calls to the OZ operating system (see stdio.def of z88dk).

        SECTION code_user
        PUBLIC  _main
        INCLUDE "stdio.def"

_main:
        ld      hl, text
        call_oz(gn_sop)         ; write the text at HL, up to the 0 byte
        call_oz(gn_nln)         ; new line
        ld      b, 5            ; five stars, one by one
stars:
        ld      a, '*'
        call_oz(os_out)         ; write the character in A
        djnz    stars
        call_oz(gn_nln)
        ld      hl, 0           ; result for BASIC
        ret

text:   defm    "Hello from assembler on the Z88!", 0
