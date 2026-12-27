// Cambridge Z88: Z80 processor, BLINK gate array, memory map. License: GPL-3.0 or later.
// Written from the Z88 Developers' Notes; behaviour compared with OZvm and MAME.
//
// clk = 39.3216 MHz = 12 x the processor clock. The counter "ph" (0-11) divides one processor clock into two memory
// slots of 6 clocks: the request of the processor goes out in ph 6 and its answer is taken in ph 0; the request of the
// LCD goes out in ph 0 and its answer is taken in ph 6. The memory must answer within 5 clocks after the request.
module z88
(
	input             clk, reset,
	output            ce_pix,           // 19.6608 MHz
	// memory sizes: mask of the bank number inside the internal ROM and RAM (07 = 128 KB, 1F = 512 KB)
	input       [4:0] rom_mask, ram_mask,
	// cards in slots 1-3: type of the chip (0 EPROM, 1 RAM, 2 AMD flash, 3 Intel flash); the card is there when its
	// file is mounted (disks 1-3)
	input       [1:0] card_type[1:3],
	// memory, 4 MB: [21:20] slot, [19:0] address in the slot (slot 0: ROM in the lower half, RAM in the upper half)
	output reg        mem_req, mem_we,
	output reg [21:0] mem_addr,
	output reg  [7:0] mem_wdata,
	input       [7:0] mem_rdata,
	output reg        mem_refresh,      // a free slot: the memory may refresh itself
	// loading of the internal ROM (the processor is held in reset meanwhile)
	input             rom_load, rom_wr,
	input      [18:0] rom_addr,
	input       [7:0] rom_data,
	output            rom_busy,
	// keyboard matrix: keys[row*8 + column] = 1 when pressed (row = address line A8-A15, column = data bit)
	input      [63:0] keys,
	input             help,             // show the key panel under the LCD
	input       [8:0] debug,            // [8] show the debug strip, [7:0] signals of the parent
	input             flap_open,
	// clock of the MiSTer: rtc_on = give it to OZ; rtc_oz43 = the date of OZ is at 20:040B (OZ 4.3 and later), not 21:00AB
	input      [64:0] rtc,
	input             rtc_on, rtc_oz43,
	input             battery_low,
	// internal RAM (disk 0 of hps_io) and cards (disks 1-3) in files on the SD card; ram_save starts a save
	input       [3:0] img_mounted,
	input             img_readonly,
	input      [63:0] img_size,
	output     [31:0] sd_lba,
	output      [3:0] sd_rd, sd_wr,
	input       [3:0] sd_ack,
	input       [8:0] sd_buff_addr,
	input       [7:0] sd_buff_dout,
	output      [7:0] sd_buff_din,
	input             sd_buff_wr,
	input             ram_save,
	output            ram_busy,
	// serial port
	input             rxd, cts, dcd,
	output            txd, rts,
	// LCD and sound
	output      [7:0] r, g, b,
	output            hblank, vblank, hsync, vsync,
	output            speaker,
	output            lcd_on
);

reg [3:0] ph /*verilator public_flat_rd*/ = 0;
always @(posedge clk) ph <= ph == 11 ? 4'd0 : ph + 1'd1;

// ---------------------------------------------------------------------------------------------- processor
wire [15:0] a /*verilator public_flat_rd*/;
wire  [7:0] cpu_do /*verilator public_flat_rd*/;
wire        m1_n /*verilator public_flat_rd*/, mreq_n /*verilator public_flat_rd*/, iorq_n /*verilator public_flat_rd*/, rd_n /*verilator public_flat_rd*/, wr_n /*verilator public_flat_rd*/, rfsh_n, halt_n /*verilator public_flat_rd*/;
wire [211:0] cpu_regs /*verilator public_flat_rd*/;
wire  [7:0] reg_i = cpu_regs[39:32];
reg   [7:0] cpu_mem_q /*verilator public_flat_rd*/;
wire        ram_loading, ram_copy, card_flap;
wire        flap = flap_open | card_flap;
wire  [3:1] card_present;
wire  [5:0] card_mask[1:3];
reg         paused = 0;           // the memory slot of the processor belongs to the RAM file
wire        cpu_reset = reset | rom_load | ram_loading;
wire        snooze /*verilator public_flat_rd*/, int_n /*verilator public_flat_rd*/, nmi_n;
wire  [7:0] cpu_di /*verilator public_flat_rd*/;

T80pa cpu
(
	.RESET_n(~cpu_reset), .CLK(clk), .CEN_p(ph == 11 && !snooze && !cpu_hold), .CEN_n(ph == 5 && !snooze && !cpu_hold),
	.WAIT_n(1'b1), .INT_n(int_n), .NMI_n(nmi_n), .BUSRQ_n(1'b1),
	.M1_n(m1_n), .MREQ_n(mreq_n), .IORQ_n(iorq_n), .RD_n(rd_n), .WR_n(wr_n), .RFSH_n(rfsh_n),
	.HALT_n(halt_n), .BUSAK_n(), .OUT0(1'b0), .A(a), .DI(cpu_di), .DO(cpu_do),
	.REG(cpu_regs), .DIRSet(1'b0), .DIR(212'd0)
);

// ---------------------------------------------------------------------------------------------- BLINK registers
reg  [7:0] sr[4];             // D0-D3: bank of each segment
reg  [7:0] com, int_r, epr;   // B0, B1, B3
reg  [2:0] tmk, tsta;         // B5
reg  [6:2] sta;               // B1 read: A19, FLAP, UART (computed), BTL, KEY
reg [12:0] pb0;               // 70: LORES0, units of 512 bytes
reg  [9:0] pb1;               // 71: LORES1, units of 4 KB
reg  [8:0] pb2;               // 72: HIRES0, units of 8 KB
reg [10:0] pb3;               // 73: HIRES1, units of 2 KB
reg [10:0] sbr;               // 74: screen file, units of 2 KB
reg  [7:0] tim0, tim2, tim3;  // D0, D2, D3
reg  [5:0] tim1;              // D1
reg  [4:0] tim4;              // D4

wire com_srun = com[7], com_sbit = com[6], com_restim = com[4], com_rams = com[2], com_lcdon = com[0];
wire int_kwait = int_r[7], int_uart = int_r[4], int_key = int_r[2], int_time = int_r[1], int_gint = int_r[0];
assign lcd_on = com_lcdon;

wire       io    = ~iorq_n & m1_n;
wire       io_rd = io & ~rd_n;
wire       io_wr = io & ~wr_n;
reg        io_wr_old;
wire       io_wr_start = io_wr & ~io_wr_old;
wire [7:0] port  = a[7:0];

// keyboard: the rows with a low address line are read together; a pressed key gives 0
function [7:0] key_columns(input [7:0] rows_n);
	key_columns = 0;
	for (int i = 0; i < 8; i++) if (!rows_n[i]) key_columns = key_columns | keys[i*8 +: 8];
endfunction
wire       kbd_read    = io_rd && port == 8'hB2;
wire [7:0] kbd_columns = key_columns(a[15:8]);
wire       coma        = ~halt_n;                       // HALT: the keyboard rows are chosen by register I
wire       key_wake    = |key_columns(reg_i);

// serial port
wire [7:0] uart_rxd, uart_rxe, uit;
wire       uart_irq;
reg        io_rd_old;
wire       io_e = io_wr_start && port[7:3] == 5'b11100;
uart uart (
	.clk(clk), .reset(cpu_reset),
	.din(cpu_do), .frame(a[10:8]),
	.wr_rxc(io_e && port[2:0] == 2), .wr_txd(io_e && port[2:0] == 3), .wr_txc(io_e && port[2:0] == 4),
	.wr_umk(io_e && port[2:0] == 5), .wr_uak(io_e && port[2:0] == 6),
	.rd_rxd(io_rd && !io_rd_old && port == 8'hE0),
	.rxd_q(uart_rxd), .rxe(uart_rxe), .uit(uit), .irq(uart_irq),
	.rxd(rxd), .cts(cts), .dcd(dcd), .txd(txd), .rts(rts)
);

reg        flap_old;

// interrupts
wire       sta_time = int_time && (tsta & tmk) != 0;
wire       sta_uart = int_uart && uart_irq;
wire [7:0] sta_r    = {flap, sta[6:5], sta_uart, sta[3:2], 1'b0, sta_time};
wire       int_wake = (int_r[6:2] & sta_r[6:2]) != 0 || sta_time;    // an enabled source is active
wire       int_any  = int_gint && int_wake;
assign     int_n    = ~int_any;
assign     nmi_n    = 1'b1;
// snooze: a keyboard read with INT.KWAIT stops the processor clock until a key of the chosen rows goes down or an
// enabled interrupt source becomes active (OZ clears GINT for a snooze, so GINT does not count here)
assign     snooze   = kbd_read && int_kwait && kbd_columns == 0 && !int_wake && !cpu_reset;

// 5 ms tick of the real-time clock
reg [17:0] tick_div;
wire       tick5 = tick_div == 196607;
reg  [7:0] flash_cnt;         // 5 ms units, 0-199
reg        flash_empty;       // flashing characters are blank
wire       cursor_inv = flash_cnt < 120;

always @(posedge clk) begin
	io_wr_old <= io_wr;
	io_rd_old <= io_rd;
	tick_div  <= tick5 ? 18'd0 : tick_div + 1'd1;

	if (tick5) begin
		flash_cnt <= flash_cnt == 199 ? 8'd0 : flash_cnt + 1'd1;
		if (flash_cnt == 199) flash_empty <= ~flash_empty;
	end

	// real-time clock: TIM0 counts 5 ms (0-199), a tick on every odd value; TIM1 seconds; TIM2-TIM4 minutes
	if (com_restim) {tim4, tim3, tim2, tim1, tim0} <= 0;
	else if (tick5) begin
		tim0 <= tim0 == 199 ? 8'd0 : tim0 + 1'd1;
		if (!tim0[0]) tsta[0] <= 1;                      // the new value is odd
		if (tim0 == 127) begin                           // TIM0 bit 7 rises: one second
			tsta[1] <= 1;
			if (tim1 == 31) tsta[2] <= 1;                 // TIM1 bit 5 rises: one minute
			if (tim1 == 59) begin
				tim1 <= 0;
				{tim4, tim3, tim2} <= {tim4, tim3, tim2} + 1'd1;
			end
			else tim1 <= tim1 + 1'd1;
		end
	end

	// level interrupts, kept until acknowledged
	if (int_key && ((coma && key_wake) || (kbd_read && int_kwait && kbd_columns != 0))) sta[2] <= 1;
	if (battery_low) sta[3] <= 1;
	flap_old <= flap;
	if (flap && !flap_old) sta[5] <= 1;

	if (io_wr_start) begin
		case (port)
			8'h70: pb0 <= {a[12:8], cpu_do};
			8'h71: pb1 <= {a[9:8], cpu_do};
			8'h72: pb2 <= {a[8], cpu_do};
			8'h73: pb3 <= {a[10:8], cpu_do};
			8'h74: sbr <= {a[10:8], cpu_do};
			8'hB0: com <= cpu_do;
			8'hB1: int_r <= cpu_do;
			8'hB3: epr <= cpu_do;
			8'hB4: tsta <= tsta & ~cpu_do[2:0];
			8'hB5: tmk <= cpu_do[2:0];
			8'hB6: sta <= sta & ~cpu_do[6:2];
			8'hD0, 8'hD1, 8'hD2, 8'hD3: sr[port[1:0]] <= cpu_do;
			default: ;
		endcase
	end

	if (cpu_reset) begin
		sr[0] <= 0; sr[1] <= 0; sr[2] <= 0; sr[3] <= 0;
		com   <= 0;
		int_r <= 8'h23;       // FLAP, TIME, GINT
		tmk   <= 3'b001;
		tsta  <= 0;
		sta   <= 0;
		{pb0, pb1, pb2, pb3, sbr} <= 0;
		epr   <= 0;
	end
end

reg [7:0] io_q;
always @* begin
	case (port)
		8'hB1: io_q = sta_r;
		8'hB2: io_q = ~kbd_columns;
		8'hB5: io_q = {5'd0, tsta};
		8'hD0: io_q = tim0;
		8'hD1: io_q = {2'd0, tim1};
		8'hD2: io_q = tim2;
		8'hD3: io_q = tim3;
		8'hD4: io_q = {3'd0, tim4};
		8'hE0: io_q = uart_rxd;
		8'hE1: io_q = uart_rxe;
		8'hE5: io_q = uit;
		default: io_q = 8'h00;
	endcase
end
// IORQ with M1 is an interrupt acknowledge (the bus floats: FF). Right after reset the T80 holds IORQ low during its
// first opcode fetch, together with MREQ; that is a memory read.
assign cpu_di = (~iorq_n & mreq_n) ? (m1_n ? io_q : 8'hFF) : cpu_mem_q;

// speaker: SBIT, the 3200 Hz tone or the TxD line
reg [12:0] tone_div;
reg        tone;
always @(posedge clk) begin
	tone_div <= tone_div == 6143 ? 13'd0 : tone_div + 1'd1;
	if (tone_div == 6143) tone <= ~tone;
end
assign speaker = com_srun ? (com_sbit ? txd : tone) : com_sbit;

// ---------------------------------------------------------------------------------------------- memory map
// Z88 address (bank, offset) -> memory address; "present" = something answers there, "writable" = RAM.
// A card smaller than 1 MB repeats through its slot.
function [23:0] map(input [7:0] bank, input [13:0] offset);
	reg [1:0] slot;
	slot = bank[7:6];
	if (slot == 0) map = {1'b1, bank[5], 2'b00, bank[5], bank[4:0] & (bank[5] ? ram_mask : rom_mask), offset};
	else           map = {card_present[slot], card_present[slot] && card_type[slot] == 1, slot, bank[5:0] & card_mask[slot], offset};
endfunction

// processor: segment 0 is split into 8 KB halves
wire  [7:0] cpu_bank /*verilator public_flat_rd*/ = a[15:14] != 0 ? sr[a[15:14]] : a[13] ? {sr[0][7:1], 1'b0} : com_rams ? 8'h20 : 8'h00;
wire [13:0] cpu_offset = a[15:13] == 3'b001 ? {sr[0][0], a[12:0]} : a[13:0];
wire [23:0] cpu_map    = map(cpu_bank, cpu_offset);

// LCD
wire        lcd_req;
wire [21:0] lcd_addr;
wire [23:0] lcd_map = map(lcd_addr[21:14], lcd_addr[13:0]);
reg   [7:0] lcd_q;

reg         cpu_present /*verilator public_flat_rd*/, lcd_present;

// Date from the MiSTer. OZ computes the time as a 48-bit base in the RAM + the hardware timer in seconds. When OZ
// reads the 6 bytes of the base, it gets "time of the MiSTer - hardware timer", so its clock shows the time of the
// MiSTer. The RAM itself is not changed. The value stands still for 13 ms after a read, so that the 6 bytes that
// OZ reads one after another belong to the same number.
wire [47:0] rtc_now;
wire        rtc_valid;
rtc rtc_conv(.clk(clk), .rtc(rtc), .now(rtc_now), .valid(rtc_valid));

wire [21:0] date_addr = rtc_oz43 ? 22'h08040B : 22'h0840AB;
wire [21:0] date_idx  = cpu_map[21:0] - date_addr;
wire        date_sel  = rtc_on && rtc_valid && cpu_map[23] && date_idx < 6;
reg         date_hit;
reg   [2:0] date_byte;
reg  [47:0] date_base;
reg  [26:0] timer_sec;
reg  [18:0] date_hold = 0;
always @(posedge clk) begin
	timer_sec <= {tim4, tim3, tim2} * 6'd60 + tim1;
	if (date_hit && ph == 0 && !mreq_n && !rd_n) date_hold <= '1;
	else if (date_hold != 0) date_hold <= date_hold - 1'd1;
	else date_base <= rtc_now - timer_sec;
end

// Files: while the internal RAM loads (Z88 in reset), a card loads or anything is saved (processor stopped between
// two of its clocks), the memory slot of the processor is used for the copy.
wire        file_req, file_we;
wire [21:0] file_addr;
wire  [7:0] file_wdata;
reg         file_taken = 0, file_ack = 0;
reg   [3:0] written = 0;
ramfile ramfile
(
	.clk(clk), .img_mounted(img_mounted), .img_readonly(img_readonly), .img_size(img_size),
	.sd_lba(sd_lba), .sd_rd(sd_rd), .sd_wr(sd_wr), .sd_ack(sd_ack),
	.sd_buff_addr(sd_buff_addr), .sd_buff_dout(sd_buff_dout), .sd_buff_din(sd_buff_din), .sd_buff_wr(sd_buff_wr),
	.save(ram_save), .is_ram({card_type[3] == 1, card_type[2] == 1, card_type[1] == 1}), .written(written), .loading(ram_loading), .busy(ram_copy),
	.flap(card_flap), .present(card_present), .bank_mask(card_mask),
	.m_req(file_req), .m_we(file_we), .m_addr(file_addr), .m_wdata(file_wdata), .m_rdata(mem_rdata), .m_ack(file_ack)
);
assign ram_busy = ram_loading | ram_copy;
always @(posedge clk) if (ph == 5) paused <= ram_busy;

// Cards: the chip of each card follows the bytes written to it. "cpu_wr" is the first memory slot of a write.
reg         rmw = 0, erasing = 0, id_hit;
reg  [21:0] rmw_addr, erase_addr;
reg   [7:0] rmw_d, rmw_q, id_q;
reg  [20:0] erase_left;
reg         wr_seen = 0;
wire  [1:0] cpu_slot = cpu_bank[7:6];
wire        cpu_wr   = ph == 6 && !mreq_n && !wr_n && !wr_seen && !paused && !rom_load && !rmw && !erasing;
wire  [3:1] card_prog, card_erase, card_id;
wire  [5:0] card_erase_bank[1:3];
wire  [6:0] card_erase_banks[1:3];
wire  [7:0] card_id_data[1:3];
generate
	genvar s;
	for (s = 1; s <= 3; s = s + 1) begin : cards
		card card
		(
			.clk(clk), .reset(cpu_reset | ~card_present[s]), .ctype(card_type[s]), .mask(card_mask[s]),
			.vpp(s == 3 && com[1]), .pgm(s == 3 && com[3]),
			.wr(cpu_wr && cpu_slot == s), .addr({cpu_bank[5:0], cpu_offset}), .data(cpu_do),
			.prog(card_prog[s]), .erase(card_erase[s]), .erase_bank(card_erase_bank[s]), .erase_banks(card_erase_banks[s]),
			.rd_addr(cpu_offset[7:0]), .id_mode(card_id[s]), .id_data(card_id_data[s])
		);
	end
endgenerate
// programming a byte: read it, then write "old AND new", with the processor stopped for one of its clocks;
// erasing: write FF over the sector with the processor stopped (20 ms for 64 KB)
wire        cpu_hold = (paused | rmw | erasing) && !cpu_reset;

// SDRAM refresh: the LCD may ask for memory in every one of its slots, so every 16th LCD slot is kept for a refresh
// (205 thousand a second; the chip needs 128 thousand). The LCD does not see that slot at all.
reg   [3:0] refresh_cnt = 0;
wire        lcd_turn = refresh_cnt != 0;
reg         lcd_turn_q;

// ROM loader: a small queue, because the bytes may come faster than one per slot. With 8 or more bytes waiting the
// LCD slot writes too (the LCD is in reset then); "rom_busy" asks the sender to pause.
reg  [26:0] rom_fifo[16];     // {address, data}
reg   [3:0] rom_wp = 0, rom_rp = 0;
wire  [3:0] rom_count = rom_wp - rom_rp;
wire [26:0] rom_head  = rom_fifo[rom_rp];
assign      rom_busy  = rom_count >= 6;

integer n;
always @(posedge clk) begin
	mem_req     <= 0;
	mem_we      <= 0;
	mem_refresh <= 0;
	written     <= 0;
	for (n = 1; n <= 3; n = n + 1) if (card_erase[n]) begin
		erasing    <= 1;
		erase_addr <= {n[1:0], card_erase_bank[n], 14'd0};
		erase_left <= {card_erase_banks[n], 14'd0};
	end
	if (rom_wr) begin
		rom_fifo[rom_wp] <= {rom_addr, rom_data};
		rom_wp           <= rom_wp + 1'd1;
	end

	if (ph == 6) begin              // processor slot
		cpu_present <= cpu_map[23];
		date_hit    <= date_sel;
		date_byte   <= date_idx[2:0];
		file_taken <= 0;
		wr_seen    <= !mreq_n && !wr_n;
		id_hit     <= cpu_slot != 0 && card_id[cpu_slot];
		id_q       <= card_id_data[cpu_slot];
		if (rom_load) begin
			if (rom_count != 0) begin
				mem_req   <= 1;
				mem_we    <= 1;
				mem_addr  <= {3'b000, rom_head[26:8]};
				mem_wdata <= rom_head[7:0];
				rom_rp    <= rom_rp + 1'd1;
			end
		end
		else if (rmw) begin
			mem_req   <= 1;
			mem_we    <= 1;
			mem_addr  <= rmw_addr;
			mem_wdata <= rmw_q;
			rmw       <= 0;
			written[rmw_addr[21:20]] <= 1;
		end
		else if (erasing) begin
			mem_req    <= 1;
			mem_we     <= 1;
			mem_addr   <= erase_addr;
			mem_wdata  <= 8'hFF;
			erase_addr <= erase_addr + 1'd1;
			erase_left <= erase_left - 1'd1;
			if (erase_left == 1) erasing <= 0;
			written[erase_addr[21:20]] <= 1;
		end
		else if (paused) begin
			if (file_req && !file_ack) begin
				mem_req    <= 1;
				mem_we     <= file_we;
				mem_addr   <= file_addr;
				mem_wdata  <= file_wdata;
				file_taken <= 1;
			end
		end
		else if (!mreq_n && !rd_n) begin
			mem_req  <= cpu_map[23];
			mem_addr <= cpu_map[21:0];
		end
		else if (!mreq_n && !wr_n) begin
			mem_req   <= cpu_map[22];
			mem_we    <= cpu_map[22];
			mem_addr  <= cpu_map[21:0];
			mem_wdata <= cpu_do;
			if (cpu_map[22]) written[cpu_slot] <= 1;
			if (cpu_wr && cpu_slot != 0 && card_prog[cpu_slot]) begin   // read the old byte first
				mem_req  <= 1;
				mem_we   <= 0;
				rmw      <= 1;
				rmw_addr <= cpu_map[21:0];
				rmw_d    <= cpu_do;
			end
		end
	end
	if (ph == 0) begin              // LCD slot
		if (rmw) rmw_q <= mem_rdata & rmw_d;
		if (!mreq_n && !rd_n && !paused) cpu_mem_q <= id_hit ? id_q : date_hit ? date_base[date_byte*8 +: 8] : cpu_present ? mem_rdata : 8'hFF;
		lcd_present <= lcd_map[23];
		if (rom_load && rom_count >= 8) begin
			mem_req   <= 1;
			mem_we    <= 1;
			mem_addr  <= {3'b000, rom_head[26:8]};
			mem_wdata <= rom_head[7:0];
			rom_rp    <= rom_rp + 1'd1;
		end
		else if (lcd_turn) begin
			mem_req     <= lcd_req & lcd_map[23];
			mem_addr    <= lcd_map[21:0];
			mem_refresh <= ~(lcd_req & lcd_map[23]);
		end
		else mem_refresh <= 1;
		refresh_cnt <= refresh_cnt + 1'd1;
	end
	if (ph == 6) lcd_q <= lcd_present ? mem_rdata : 8'hFF;
	if (ph == 0) lcd_turn_q <= lcd_turn;
	file_ack <= ph == 0 && file_taken;
end

// debug: the first byte the processor reads after reset
reg [7:0] first_byte;
reg       first_done;
always @(posedge clk) begin
	if (cpu_reset) first_done <= 0;
	else if (ph == 1 && !mreq_n && !rd_n && !first_done) begin first_byte <= cpu_mem_q; first_done <= 1; end
end

// ---------------------------------------------------------------------------------------------- LCD
wire        fb_we;
wire [15:0] fb_waddr, fb_raddr;
wire  [1:0] fb_wdata;
reg   [1:0] fb_rdata;
reg   [1:0] fb[65536];        // 640 x 64 pixels: 0 = off, 1 = on, 2 = grey; address = {y, x}
always @(posedge clk) begin
	if (fb_we) fb[fb_waddr] <= fb_wdata;
	fb_rdata <= fb[fb_raddr];
end

lcd lcd
(
	.clk(clk), .reset(cpu_reset), .slot_req(ph == 0 && lcd_turn), .slot_ack(ph == 7 && lcd_turn_q),
	.lores0({pb0, 9'd0}), .lores1({pb1, 12'd0}), .hires0({pb2, 13'd0}), .hires1({pb3, 11'd0}), .sbf({sbr, 11'd0}),
	.flash_empty(flash_empty), .cursor_inv(cursor_inv),
	.mem_req(lcd_req), .mem_addr(lcd_addr), .mem_q(lcd_q),
	.fb_we(fb_we), .fb_addr(fb_waddr), .fb_data(fb_wdata)
);

video video
(
	.clk(clk), .ce_pix(ce_pix), .lcd_on(com_lcdon), .help(help),
	.debug({debug[7:0], com_lcdon, coma, snooze, int_gint, com_rams, 3'd0, first_byte, cpu_regs[79:64]}), .debug_on(debug[8]),
	.fb_addr(fb_raddr), .fb_data(fb_rdata),
	.r(r), .g(g), .b(b), .hblank(hblank), .vblank(vblank), .hsync(hsync), .vsync(vsync)
);
endmodule
