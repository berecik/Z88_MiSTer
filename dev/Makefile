# Developer set for the Cambridge Z88 core: C and assembler with z88dk (run from Docker), BBC BASIC helpers.
#   make            builds everything into build/
#   make send       copies the results to the MiSTer (ssh mister), into games/Z88/files/to_z88
# Without Docker, set ZCC to your own z88dk: make ZCC="zcc"
ZCC ?= docker run --rm -v "$(CURDIR)":/src -w /src/build -u $(shell id -u):$(shell id -g) z88dk/z88dk zcc
MISTER ?= mister

all: c asm basic

build:
	mkdir -p build

c: build build/hello.bas build/hiapp.epr
asm: build build/helloasm.bas
basic: build build/PRIMES.CLI build/ASMDEMO.CLI

build/hello.bas: c/hello.c
	$(ZCC) +z88 ../c/hello.c -o hello.bas

build/hiapp.epr: c/hiapp.c
	$(ZCC) +z88 -subtype=app -vn -create-app ../c/hiapp.c -o hiapp.bin

build/helloasm.bas: asm/hello.asm
	$(ZCC) +z88 ../asm/hello.asm -o helloasm.bas

build/PRIMES.CLI: basic/primes.txt
	python3 ../tools/bbcbasic.py cli $< -o $@

build/ASMDEMO.CLI: basic/asmdemo.txt
	python3 ../tools/bbcbasic.py cli $< -o $@

send: all
	ssh $(MISTER) mkdir -p /media/fat/games/Z88/files/to_z88
	scp build/hello.bas build/helloasm.bas build/PRIMES.CLI build/ASMDEMO.CLI $(MISTER):/media/fat/games/Z88/files/to_z88/

clean:
	rm -rf build

.PHONY: all c asm basic send clean
