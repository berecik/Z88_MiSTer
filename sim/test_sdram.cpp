// test_sdram: the Z88 core with the real SDRAM controller and a model of the chip; boots OZ and reports
// protocol errors found by the model. Usage: test_sdram boot.rom milliseconds   (128 KB ROM)
#include "Vz88_sdram.h"
#include "verilated.h"
#include <cstdio>
#include <cstdlib>
#include <vector>
static Vz88_sdram *t;
static void step() { t->clk = 1; t->eval(); t->clk = 0; t->eval(); }
int main(int argc, char **argv) {
	if (argc < 3) return 1;
	Verilated::commandArgs(argc, argv);
	FILE *f = fopen(argv[1], "rb");
	if (!f) { perror(argv[1]); return 1; }
	std::vector<unsigned char> rom(128 << 10);
	size_t n = fread(rom.data(), 1, rom.size(), f);
	fclose(f);
	t = new Vz88_sdram;
	t->reset = 1; t->rom_load = 1;
	while (!t->ready) step();
	for (size_t i = 0; i < n; i++) {
		t->rom_addr = i; t->rom_data = rom[i]; t->rom_wr = 1; step();
		t->rom_wr = 0;
		do step(); while (t->rom_busy);
	}
	for (int i = 0; i < 100; i++) step();
	t->rom_load = 0;
	for (int i = 0; i < 100; i++) step();
	t->reset = 0;
	long ms = atol(argv[2]);
	unsigned long lit = 0;
	for (long i = 0; i < ms * 39322; i++) {
		step();
		if (t->ce_pix && !t->hblank && !t->vblank && t->r == 0x46) lit++;   // dark LCD pixels drawn
	}
	printf("%ld ms, LCD %s, dark pixels drawn %lu, SDRAM errors %u\n", ms, t->lcd_on ? "on" : "off", lit, t->errors);
	return t->errors != 0;
}
