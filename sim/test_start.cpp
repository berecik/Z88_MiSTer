// test_start: runs the Z88 core with a ROM image and saves the picture as PNG.
// Usage: test_start boot.rom result.png milliseconds [keys]
//   keys: list of "ms:key" or "ms:key+key", separated by commas; each is held for 60 ms (HOLD=ms changes that).
//         key = a letter, digit or name: enter esc tab space del index menu help diamond square lshift rshift caps
//               up down left right, or rRC for row R, column C of the matrix; reset = reset button, hardreset = with the flap open.
// Variables: RAM=32|128|512 (KB of internal RAM, default 128), RAMFILL=byte (default 0), LCD=file (640x64 LCD as text),
//            PCHIST=ms (count instruction addresses from that time), IOLOG=ms (list port accesses from that time), SHOTS=ms (a PNG every ms milliseconds: result-N.png).
#include "Vz88.h"
#include "verilated.h"
#include "Vz88___024root.h"
#include <zlib.h>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <sstream>
#include <vector>
#include <map>
static Vz88 *t;
static std::vector<unsigned char> mem(4 << 20);
static unsigned long tick;
static const int W = 640, H = 360;
static std::vector<unsigned char> frame(W * H * 3), shown(W * H * 3);
static unsigned long frames;

static unsigned long spkEdges, spkFirst, spkLast, tickNow;
static void memory() { // answers in the clock after the request, well inside the 5 clocks allowed
	static bool req, we;
	static unsigned addr, data;
	if (req) {
		if (we) mem[addr] = data;
		else t->mem_rdata = mem[addr];
	}
	req = t->mem_req;
	we = t->mem_we;
	addr = t->mem_addr;
	data = t->mem_wdata;
}
// The MiSTer side of disks 0-3, as hps_io does it: "ack" rises, 512 bytes go one way or the other, "ack" falls.
static std::vector<unsigned char> disks[4];
static unsigned long diskReads[4], diskWrites[4];
static void sdcard() {
	static int state, i, gap, d;
	static bool wr;
	static unsigned lba;
	t->sd_buff_wr = 0;
	if (gap) { gap--; return; }
	std::vector<unsigned char> &disk = disks[d];
	switch (state) {
	case 0:
		if (t->sd_rd || t->sd_wr) {
			int m = t->sd_rd | t->sd_wr;
			d = m & 1 ? 0 : m & 2 ? 1 : m & 4 ? 2 : 3;
			wr = t->sd_wr >> d & 1; lba = t->sd_lba; state = 1; gap = 40;
		}
		break;
	case 1:
		t->sd_ack = 1 << d; i = 0; state = 2; gap = 20;
		break;
	case 2:
		t->sd_buff_addr = i;
		if (wr) { state = 3; gap = 3; }
		else {
			t->sd_buff_dout = (size_t)lba * 512 + i < disk.size() ? disk[lba * 512 + i] : 0;
			t->sd_buff_wr = 1; gap = 6;
			if (++i == 512) state = 4;
		}
		break;
	case 3:
		if ((size_t)lba * 512 + i < disk.size()) disk[lba * 512 + i] = t->sd_buff_din;
		state = ++i == 512 ? 4 : 2; gap = 3;
		break;
	case 4:
		t->sd_ack = 0; state = 0; gap = 20;
		if (wr) diskWrites[d]++; else diskReads[d]++;
		break;
	}
}
static void video() {
	static int x, y;
	static bool hb, vb;
	if (!t->ce_pix) return;
	if (!t->hblank && !t->vblank && x < W && y < H) {
		unsigned char *p = &frame[(y * W + x) * 3];
		p[0] = t->r; p[1] = t->g; p[2] = t->b;
		x++;
	}
	if (t->hblank && !hb) { if (!t->vblank) y++; x = 0; }
	if (t->vblank && !vb) { shown = frame; frames++; y = 0; }
	hb = t->hblank;
	vb = t->vblank;
}
static std::map<unsigned, unsigned long> pcHist;
static bool histOn, ioLog;
static void debug() {
	auto r = t->rootp;
	static bool oldFetch, oldIo;
	bool fetch = !r->z88__DOT__m1_n && !r->z88__DOT__mreq_n && !r->z88__DOT__rd_n;
	if (histOn && fetch && !oldFetch) pcHist[r->z88__DOT__cpu_bank << 16 | r->z88__DOT__a]++;
	static int clkN = getenv("TRACECLK") ? atoi(getenv("TRACECLK")) : 0;   // print the first N clocks after reset
	if (clkN && !t->reset) { clkN--; printf("clk q=%02X iorq=%d ph=%2d pres=%d m1=%d mreq=%d rd=%d a=%04X di=%02X | req=%d addr=%06X rdata=%02X\n", r->z88__DOT__cpu_mem_q, r->z88__DOT__iorq_n, r->z88__DOT__ph, r->z88__DOT__cpu_present, r->z88__DOT__m1_n, r->z88__DOT__mreq_n, r->z88__DOT__rd_n, (unsigned)r->z88__DOT__a, r->z88__DOT__cpu_di, t->mem_req, (unsigned)t->mem_addr, t->mem_rdata); }
	static int traceN = getenv("TRACE") ? atoi(getenv("TRACE")) : 0;   // print the first N opcode fetches, at their end
	if (traceN && !fetch && oldFetch) { traceN--; printf("fetch PC=%04X %02X int_n=%d iff=%d\n", (unsigned)(r->z88__DOT__cpu_regs[2] & 0xFFFF), r->z88__DOT__cpu_di, r->z88__DOT__int_n, (unsigned)(r->z88__DOT__cpu_regs[6] >> 18) & 3); }
	oldFetch = fetch;
	bool io = !r->z88__DOT__iorq_n && r->z88__DOT__m1_n && (!r->z88__DOT__rd_n || !r->z88__DOT__wr_n);
	if (ioLog && !io && oldIo) {
		static unsigned lastA, lastD; static bool lastW;
	}
	static unsigned ioA, ioD; static bool ioW;
	if (io) { ioA = r->z88__DOT__a; ioW = !r->z88__DOT__wr_n; ioD = ioW ? r->z88__DOT__cpu_do : r->z88__DOT__cpu_di; }
	if (ioLog && !io && oldIo) {
		static unsigned long same; static unsigned pa = ~0u, pd; static bool pw;
		if (ioA == pa && ioD == pd && ioW == pw) same++;
		else {
			if (same) printf("   (x%lu)\n", same + 1);
			same = 0; pa = ioA; pd = ioD; pw = ioW;
			printf("%9.3f ms  %s %04X %s %02X\n", tick / 39321.6, ioW ? "OUT" : "IN ", ioA, ioW ? "<-" : "->", ioD);
		}
	}
	oldIo = io;
}
// The other end of the serial cable, 8 bits, no parity, 1 stop bit. SER=1 connects it (CTS and DCD on).
// SEROUT=file gets the bytes the Z88 sends. SERIN=file is sent to the Z88 from SERAT ms; XOFF and XON from the Z88
// are obeyed, and with SERRTS=0 or 1 also the RTS line (the value that means "ready"). SERBIT = clocks per bit.
static FILE *serOut;
static std::vector<unsigned char> serIn;
static size_t serPos, serGot;
static bool serSend, serXoff;
static void serial() {
	static int bit = getenv("SERBIT") ? atoi(getenv("SERBIT")) : 4096;
	static int rtsReady = getenv("SERRTS") ? atoi(getenv("SERRTS")) : -1;
	static int rxN = -1, rxCnt, rxByte, txN = -1, txCnt, txByte, oldRts = -1;
	if (t->rts != oldRts) { oldRts = t->rts; if (getenv("SERLOG")) printf("%lu ms: RTS %d\n", tickNow / 39322, oldRts); }
	if (rxN < 0) { if (!t->txd) { rxN = 0; rxCnt = bit + bit / 2; rxByte = 0; } }
	else if (--rxCnt == 0) {
		rxCnt = bit;
		if (rxN < 8) rxByte |= t->txd << rxN++;
		else {
			rxN = -1; serGot++;
			if (rxByte == 0x13) serXoff = true; else if (rxByte == 0x11) serXoff = false;
			if (serOut) { fputc(rxByte, serOut); fflush(serOut); }
			if (getenv("SERLOG")) printf("%lu ms: Z88 sent %02X%s\n", tickNow / 39322, rxByte, t->txd ? "" : " (bad stop bit)");
		}
	}
	if (txN < 0) {
		t->rxd = 1;
		if (serSend && serPos < serIn.size() && !serXoff && (rtsReady < 0 || t->rts == rtsReady)) { txByte = serIn[serPos++]; txN = 0; txCnt = bit; t->rxd = 0; }
	}
	else if (--txCnt == 0) {
		txCnt = bit;
		if (txN < 8) t->rxd = (txByte >> txN++) & 1;
		else if (txN == 8) { t->rxd = 1; txN++; txCnt = bit + (getenv("SERGAP") ? atoi(getenv("SERGAP")) : 0); }
		else txN = -1;
	}
}
static void step() {
	t->clk = 1; t->eval();
	memory();
	video();
	sdcard();
	static bool ser = getenv("SER");
	if (ser) serial();
	static bool oldSpk;
	if (t->speaker != oldSpk) { if (!spkEdges) spkFirst = tickNow; spkLast = tickNow; spkEdges++; oldSpk = t->speaker; }
	tickNow++;
	static bool traceOn = getenv("TRACE");
	if (histOn || ioLog || traceOn) debug();
	t->clk = 0; t->eval();
	tick++;
}
static void png(const char *name, const unsigned char *rgb, int w, int h) {
	std::vector<unsigned char> raw;
	for (int y = 0; y < h; y++) { raw.push_back(0); raw.insert(raw.end(), rgb + y * w * 3, rgb + (y + 1) * w * 3); }
	uLongf n = compressBound(raw.size());
	std::vector<unsigned char> z(n);
	compress(z.data(), &n, raw.data(), raw.size());
	FILE *f = fopen(name, "wb");
	if (!f) { perror(name); exit(1); }
	auto chunk = [&](const char *type, const unsigned char *d, unsigned len) {
		unsigned char b[4] = {(unsigned char)(len >> 24), (unsigned char)(len >> 16), (unsigned char)(len >> 8), (unsigned char)len};
		fwrite(b, 1, 4, f); fwrite(type, 1, 4, f); if (len) fwrite(d, 1, len, f);
		unsigned long c = crc32(0, (const Bytef *)type, 4);
		if (len) c = crc32(c, d, len);
		unsigned char e[4] = {(unsigned char)(c >> 24), (unsigned char)(c >> 16), (unsigned char)(c >> 8), (unsigned char)c};
		fwrite(e, 1, 4, f);
	};
	fwrite("\x89PNG\r\n\x1a\n", 1, 8, f);
	unsigned char hd[13] = {(unsigned char)(w >> 24), (unsigned char)(w >> 16), (unsigned char)(w >> 8), (unsigned char)w,
	                        (unsigned char)(h >> 24), (unsigned char)(h >> 16), (unsigned char)(h >> 8), (unsigned char)h, 8, 2, 0, 0, 0};
	chunk("IHDR", hd, 13);
	chunk("IDAT", z.data(), n);
	chunk("IEND", nullptr, 0);
	fclose(f);
}
// keyboard matrix: row = address line A8-A15, column = data bit (Developers' Notes, hardware section)
static int keyCode(const std::string &k) {
	static const char *rows[8] = {"8 7 n h y 6 enter del", "i u b g t 5 up \\", "o j v f r 4 down =", "9 k c d e 3 right -",
	                              "p m x s w 2 left ]", "0 l z a q 1 space [", "' ; , menu diamond tab lshift help",
	                              "pound / . caps index esc square rshift"};
	if (k == "reset") return 100;
	if (k == "hardreset") return 101;
	if (k.size() == 3 && k[0] == 'r' && isdigit(k[1]) && isdigit(k[2])) return (k[1] - '0') * 8 + (k[2] - '0');
	for (int r = 0; r < 8; r++) {
		std::istringstream in(rows[r]);
		std::string name;
		for (int c = 0; in >> name; c++)
			if (k == name) return r * 8 + c;
	}
	fprintf(stderr, "unknown key: %s\n", k.c_str());
	exit(1);
}
int main(int argc, char **argv) {
	if (argc < 4) { fprintf(stderr, "usage: test_start boot.rom result.png milliseconds [keys]\n"); return 1; }
	Verilated::commandArgs(argc, argv);
	FILE *f = fopen(argv[1], "rb");
	if (!f) { perror(argv[1]); return 1; }
	std::vector<unsigned char> rom(512 << 10);
	size_t romSize = fread(rom.data(), 1, rom.size(), f);
	fclose(f);
	int ramK = getenv("RAM") ? atoi(getenv("RAM")) : 128;
	memset(mem.data(), getenv("RAMFILL") ? strtol(getenv("RAMFILL"), nullptr, 0) : 0, mem.size());
	long hold = getenv("HOLD") ? atol(getenv("HOLD")) : 60;
	long shots = getenv("SHOTS") ? atol(getenv("SHOTS")) : 0;

	std::multimap<long, std::pair<int, bool>> events; // ms -> key, pressed
	if (argc > 4) {
		char *s = strdup(argv[4]);
		for (char *p = strtok(s, ","); p; p = strtok(nullptr, ",")) {
			long ms = atol(p);
			std::string ks = strchr(p, ':') + 1;
			size_t a = 0;
			while (a <= ks.size()) {
				size_t b = ks.find('+', a);
				if (b == std::string::npos) b = ks.size();
				int k = keyCode(ks.substr(a, b - a));
				events.insert({ms, {k, true}});
				events.insert({ms + hold, {k, false}});
				a = b + 1;
			}
		}
	}

	t = new Vz88;
	t->rom_mask = romSize > (128 << 10) ? 0x1F : 0x07;
	t->ram_mask = ramK >= 512 ? 0x1F : ramK >= 128 ? 0x07 : 0x01;
	t->help = !getenv("NOHELP");
	t->debug = getenv("DEBUG") ? 0x100 : 0;
	t->rxd = 1; t->cts = t->dcd = getenv("SER") != nullptr;
	if (getenv("SEROUT")) serOut = fopen(getenv("SEROUT"), "wb");
	if (getenv("SERIN")) { FILE *f = fopen(getenv("SERIN"), "rb"); int c; while (f && (c = fgetc(f)) != EOF) serIn.push_back(c); }
	long serAt = getenv("SERAT") ? atol(getenv("SERAT")) : 0;
	t->rtc_oz43 = romSize > (128 << 10);
	// Files: DISKIN=file is the internal RAM, mounted MOUNTAT ms after the start (new:KB makes an empty one, newff:KB one
	// filled with FF); DISK1IN-DISK3IN are the cards, mounted at MOUNT1AT.. (default 300), of chip type CARD1-CARD3
	// (0 EPROM, 1 RAM, 2 AMD flash, 3 Intel flash); SAVEAT=ms starts a save; DISKOUT, DISK1OUT.. get the results.
	const char *diskIn[4];
	long mountAt[4], saveAt = getenv("SAVEAT") ? atol(getenv("SAVEAT")) : 0;
	for (int d = 0; d < 4; d++) {
		std::string n = d ? std::to_string(d) : "";
		diskIn[d] = getenv(("DISK" + n + "IN").c_str());
		const char *at = getenv(("MOUNT" + n + "AT").c_str());
		mountAt[d] = at ? atol(at) : 300;
		if (d) { const char *c = getenv(("CARD" + n).c_str()); t->card_type[d - 1] = c ? atoi(c) : 0; }
		if (!diskIn[d]) continue;
		if (!strncmp(diskIn[d], "new:", 4)) disks[d].assign(atol(diskIn[d] + 4) << 10, 0);
		else if (!strncmp(diskIn[d], "newff:", 6)) disks[d].assign(atol(diskIn[d] + 6) << 10, 0xFF);
		else { FILE *f2 = fopen(diskIn[d], "rb"); if (!f2) { perror(diskIn[d]); return 1; } disks[d].resize(1 << 20); disks[d].resize(fread(disks[d].data(), 1, disks[d].size(), f2)); fclose(f2); }
	}
	const char *rtcText = getenv("RTC"); // time of the MiSTer as YYMMDDhhmmss (BCD digits), sent RTCAT ms after the start
	long rtcAt = getenv("RTCAT") ? atol(getenv("RTCAT")) : 0;
	t->reset = 1; t->rom_load = 1;
	for (int i = 0; i < 100; i++) step();
	int gap = getenv("LOADGAP") ? atoi(getenv("LOADGAP")) : 4; // clocks between bytes; the sender looks at rom_busy only every 4 bytes
	for (size_t i = 0; i < romSize; i++) { // through the loader, as hps_io does
		t->rom_addr = i; t->rom_data = rom[i]; t->rom_wr = 1; step();
		t->rom_wr = 0;
		for (int j = 1; j < gap; j++) step();
		if ((i & 3) == 3) while (t->rom_busy) step();
	}
	for (int i = 0; i < 200; i++) step();
	for (int i = 0; i < 24; i++) step();
	for (size_t i = 0; i < romSize; i++) if (mem[i] != rom[i]) { fprintf(stderr, "ROM loader error at %zx\n", i); return 1; }
	t->rom_load = 0;
	for (int i = 0; i < 100; i++) step();
	t->reset = 0;

	const unsigned long perMs = 39322; // 39.3216 MHz
	long total = atol(argv[3]);
	unsigned long start = tick;
	uint64_t keys = getenv("KEYS0") ? strtoull(getenv("KEYS0"), nullptr, 16) : 0; // keys held from the start
	std::string base = argv[2];
	if (base.size() > 4) base.resize(base.size() - 4);
	for (long ms = 0; ms < total; ms++) {
		auto r = events.equal_range(ms);
		for (auto i = r.first; i != r.second; ++i) {
			int k = i->second.first;
			if (k >= 100) { // reset button; with the flap open for a hard reset
				if (!i->second.second) continue;
				t->flap_open = k == 101;
				t->reset = 1;
				for (int j = 0; j < 100; j++) step();
				t->reset = 0;
				for (int j = 0; j < 65535; j++) step();
				t->flap_open = 0;
			}
			else if (i->second.second) keys |= 1ull << k; else keys &= ~(1ull << k);
		}
		t->keys = keys;
		if (rtcText && ms == rtcAt) {
			uint64_t v = strtoull(rtcText, nullptr, 16);
			t->rtc[0] = (uint32_t)v; t->rtc[1] = (uint32_t)(v >> 32); t->rtc[2] ^= 1;
			t->rtc_on = 1;
		}
		for (int d = 0; d < 4; d++) if (diskIn[d] && ms == mountAt[d]) { // the MiSTer mounts a file
			t->img_size = disks[d].size(); t->img_readonly = 0; t->img_mounted = 1 << d;
			step(); step();
			t->img_mounted = 0;
		}
		t->ram_save = saveAt && ms >= saveAt;
		if (ms == serAt) serSend = true;
		if (getenv("PCHIST") && ms == atol(getenv("PCHIST"))) histOn = true;
		if (getenv("IOLOG") && ms == atol(getenv("IOLOG"))) ioLog = true;
		while (tick - start < (unsigned long)(ms + 1) * perMs) step();
		if (shots && ms % shots == shots - 1) png((base + "-" + std::to_string(ms + 1) + ".png").c_str(), shown.data(), W, H);
	}
	png(argv[2], shown.data(), W, H);
	if (spkEdges) printf("speaker: %lu edges in %.1f ms, %.0f Hz\n", spkEdges, (spkLast - spkFirst) / 39321.6, spkEdges / 2.0 / ((spkLast - spkFirst) / 39321600.0));
	else printf("speaker: silent\n");
	if (getenv("SER")) printf("serial: %zu bytes from the Z88, %zu of %zu sent to it\n", serGot, serPos, serIn.size());
	for (int d = 0; d < 4; d++) if (diskIn[d]) {
		std::vector<unsigned char> &disk = disks[d];
		size_t n = 0, bad = 0, base2 = d ? (size_t)d << 20 : 0x080000, mask = d ? disk.size() - 1 : ((size_t)ramK << 10) - 1;
		for (size_t i = 0; i < disk.size() && i < (d ? 1024u << 10 : 512u << 10); i++, n++) if (disk[i] != mem[base2 + (i & mask)]) bad++;
		printf("disk %d: %lu blocks read, %lu written, core busy at the end: %d; %zu of %zu bytes differ from the memory now\n", d, diskReads[d], diskWrites[d], t->ram_busy, bad, n);
		std::string n2 = d ? std::to_string(d) : "";
		if (getenv(("DISK" + n2 + "OUT").c_str())) { FILE *o = fopen(getenv(("DISK" + n2 + "OUT").c_str()), "wb"); fwrite(disk.data(), 1, disk.size(), o); fclose(o); }
	}
	if (getenv("MEMDUMP")) { // the whole 4 MB memory, as the core addresses it (internal RAM at 0x080000)
		FILE *o = fopen(getenv("MEMDUMP"), "wb");
		fwrite(mem.data(), 1, mem.size(), o);
		fclose(o);
	}
	if (getenv("LCD")) { // the LCD strip as text: '#' on, '+' grey, '.' off
		FILE *o = fopen(getenv("LCD"), "w");
		for (int y = 148; y < 212; y++) {
			for (int x = 0; x < W; x++) {
				unsigned char *p = &shown[(y * W + x) * 3];
				fputc(p[0] == 0x46 ? '#' : p[0] == 0x90 ? '+' : '.', o);
			}
			fputc('\n', o);
		}
		fclose(o);
	}
	if (histOn) {
		std::multimap<unsigned long, unsigned> top;
		for (auto &e : pcHist) top.insert({e.second, e.first});
		int n = 0;
		for (auto i = top.rbegin(); i != top.rend() && n < (getenv("PCTOP") ? atoi(getenv("PCTOP")) : 40); ++i, n++) printf("%02X:%04X %lu\n", i->second >> 16, i->second & 0xFFFF, i->first);
	}
	printf("PC=%04X SP=%04X halt=%d snooze=%d\n", (unsigned)(t->rootp->z88__DOT__cpu_regs[2] & 0xFFFF), (unsigned)(t->rootp->z88__DOT__cpu_regs[1] >> 16), !t->rootp->z88__DOT__halt_n, t->rootp->z88__DOT__snooze);
	printf("%ld ms, %lu frames, LCD %s\n", total, frames, t->lcd_on ? "on" : "off");
	return 0;
}
