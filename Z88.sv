// Cambridge Z88 for MiSTer FPGA. License: GPL-3.0 or later.
module emu
(
	`include "sys/emu_ports.vh"
);
assign ADC_BUS  = 'Z;
assign USER_OUT = '1;
assign {SD_SCK, SD_MOSI, SD_CS} = 'Z;
assign {DDRAM_CLK, DDRAM_BURSTCNT, DDRAM_ADDR, DDRAM_DIN, DDRAM_BE, DDRAM_RD, DDRAM_WE} = '0;
assign {VGA_F1, VGA_SCALER, VGA_DISABLE, HDMI_FREEZE, HDMI_BLACKOUT, HDMI_BOB_DEINT} = '0;
assign VGA_SL = 0;
assign {LED_POWER, BUTTONS} = '0;
assign LED_DISK = {1'b1, ram_busy};
assign LED_USER = ioctl_download;

`include "build_id.v"
localparam CONF_STR = {
	"Z88;;",
	"-;",
	"F0,ROM,Load ROM;",
	"S0,VHD,Mount RAM file;",
	"P1,Cards in slots 1-3;",
	"P1S1,VHDEPR,Card in slot 1;",
	"P1O[9:8],Slot 1 chip,EPROM,RAM,Flash AMD,Flash Intel;",
	"P1-;",
	"P1S2,VHDEPR,Card in slot 2;",
	"P1O[11:10],Slot 2 chip,EPROM,RAM,Flash AMD,Flash Intel;",
	"P1-;",
	"P1S3,VHDEPR,Card in slot 3;",
	"P1O[13:12],Slot 3 chip,EPROM,RAM,Flash AMD,Flash Intel;",
	"R[7],Save RAM to the file now;",
	"R[15],Send files to the Z88;",
	"O[14],Serial lines,From MiSTer,Always ready;",
	"O[2:1],Internal RAM,512 KB,128 KB,32 KB;",
	"O[6],Clock,From MiSTer,Z88 only;",
	"O[3],Key panel (F4),On,Off;",
	"O[5],Debug strip,Off,On;",
	"-;",
	"R[0],Reset;",
	"R[4],Hard reset (erases the RAM);",
	"V,v",`BUILD_DATE
};

wire         clk_sys, pll_locked, ioctl_download, ioctl_wr;
wire   [1:0] buttons;
wire [127:0] status;
wire  [10:0] ps2_key;
wire  [64:0] rtc;
wire         img_readonly, sd_buff_wr;
wire   [3:0] img_mounted, sd_rd, sd_wr, sd_ack;
wire  [63:0] img_size;
wire  [31:0] sd_lba;
wire  [13:0] sd_buff_addr;
wire   [7:0] sd_buff_dout, sd_buff_din;
wire  [15:0] ioctl_index;
wire  [26:0] ioctl_addr;
wire   [7:0] ioctl_dout;

hps_io #(.CONF_STR(CONF_STR), .VDNUM(4)) hps_io
(
	.clk_sys(clk_sys), .HPS_BUS(HPS_BUS), .EXT_BUS(), .gamma_bus(),
	.buttons(buttons), .status(status), .status_menumask(16'd0),
	.ioctl_download(ioctl_download), .ioctl_wr(ioctl_wr), .ioctl_index(ioctl_index), .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout), .ioctl_wait(rom_busy),
	.ps2_key(ps2_key), .RTC(rtc),
	.img_mounted(img_mounted), .img_readonly(img_readonly), .img_size(img_size),
	.sd_lba('{sd_lba, sd_lba, sd_lba, sd_lba}), .sd_blk_cnt('{6'd0, 6'd0, 6'd0, 6'd0}), .sd_rd(sd_rd), .sd_wr(sd_wr), .sd_ack(sd_ack),
	.sd_buff_addr(sd_buff_addr), .sd_buff_dout(sd_buff_dout), .sd_buff_din('{sd_buff_din, sd_buff_din, sd_buff_din, sd_buff_din}), .sd_buff_wr(sd_buff_wr)
);

pll pll(.refclk(CLK_50M), .rst(1'b0), .outclk_0(clk_sys), .locked(pll_locked));  // 39.3216 MHz

// internal ROM: boot.rom of 128 KB or 512 KB
wire rom_load = ioctl_download && !ioctl_index[5:0];
reg  rom_big;
always @(posedge clk_sys) begin
	if (rom_load && ioctl_wr) begin
		if (ioctl_addr == 0) rom_big <= 0;
		if (ioctl_addr[18:17] != 0) rom_big <= 1;
	end
end

wire sdram_ready, rom_busy;
// Serial port: the UART of the MiSTer, /dev/ttyS1 on the Linux side (tools/z88link.py). Its control lines are active low.
// "Send files to the Z88": the core itself sends four bytes (ESC DEL Z 8, 9600 baud) to the program on the Linux side.
// It waits until the RAM is saved (the save starts when the menu opens and stops the Z88), and while the Z88 is
// stopped RTS says "not ready".
wire z88_rts, z88_txd;
wire ser_ready = status[14] | ~UART_CTS;
localparam [39:0] ASK = {1'b1, 8'h38, 1'b0, 1'b1, 8'h5A, 1'b0, 1'b1, 8'h7F, 1'b0, 1'b1, 8'h1B, 1'b0};   // sent from bit 0
reg        send_old = 0, send_wait = 0, ask_line = 1;
reg  [5:0] ask_n = 0;
reg [11:0] ask_cnt = 0;
always @(posedge clk_sys) begin
	send_old <= status[15];
	if (status[15] & ~send_old) send_wait <= 1;
	if (ask_n != 0) begin
		ask_cnt <= ask_cnt - 1'd1;
		if (ask_cnt == 0) begin
			ask_line <= ASK[6'd40 - ask_n];
			ask_n    <= ask_n - 1'd1;
		end
	end
	else begin
		if (ask_cnt != 0) ask_cnt <= ask_cnt - 1'd1;      // the last stop bit
		else begin
			ask_line <= 1;
			if (send_wait & ~ram_busy) begin
				send_wait <= 0;
				ask_n     <= 6'd40;
			end
		end
	end
end
assign UART_TXD = z88_txd & ask_line;
assign UART_DTR = 1'b0;
assign UART_RTS = ~(z88_rts & ~ram_busy);

wire reset = RESET | status[0] | status[4] | buttons[1] | rom_load | ~pll_locked | ~sdram_ready;

// hard reset: OZ erases the RAM when it finds the card flap open at reset; it stays open for 1.6 ms after the reset
reg [15:0] flap_cnt = 0;
always @(posedge clk_sys) begin
	if (status[4]) flap_cnt <= '1;
	else if (!reset && flap_cnt != 0) flap_cnt <= flap_cnt - 1'd1;
end
wire flap_open = flap_cnt != 0;

wire        mem_req, mem_we, mem_refresh;
wire [21:0] mem_addr;
wire  [7:0] mem_wdata, mem_rdata;
sdram sdram
(
	.clk(clk_sys), .init(~pll_locked), .ready(sdram_ready),
	.req(mem_req), .we(mem_we), .refresh(mem_refresh), .addr(mem_addr), .d(mem_wdata), .q(mem_rdata),
	.*
);

wire [63:0] keys;
wire        help;
keyboard keyboard(.clk(clk_sys), .reset(~pll_locked), .ps2_key(ps2_key), .keys(keys), .help(help));

wire ram_busy;
wire [7:0] r, g, b;
wire hblank, vblank, hsync, vsync, speaker, ce_pix;
z88 z88
(
	.clk(clk_sys), .reset(reset), .ce_pix(ce_pix),
	.rom_mask(rom_big ? 5'h1F : 5'h07), .ram_mask(status[2:1] == 0 ? 5'h1F : status[2:1] == 1 ? 5'h07 : 5'h01),
	.card_type('{status[9:8], status[11:10], status[13:12]}),
	.mem_req(mem_req), .mem_we(mem_we), .mem_addr(mem_addr), .mem_wdata(mem_wdata), .mem_rdata(mem_rdata), .mem_refresh(mem_refresh),
	.rom_load(rom_load), .rom_wr(rom_load & ioctl_wr & !ioctl_addr[26:19]), .rom_addr(ioctl_addr[18:0]), .rom_data(ioctl_dout), .rom_busy(rom_busy),
	.keys(keys), .help(help ^ status[3]),
	.debug({status[5], sdram_ready, reset, rom_load, rom_big, help, status[3], status[0], status[4]}), .flap_open(flap_open), .battery_low(1'b0),
	.rtc(rtc), .rtc_on(~status[6]), .rtc_oz43(rom_big),
	.img_mounted(img_mounted), .img_readonly(img_readonly), .img_size(img_size),
	.sd_lba(sd_lba), .sd_rd(sd_rd), .sd_wr(sd_wr), .sd_ack(sd_ack),
	.sd_buff_addr(sd_buff_addr[8:0]), .sd_buff_dout(sd_buff_dout), .sd_buff_din(sd_buff_din), .sd_buff_wr(sd_buff_wr),
	.ram_save(OSD_STATUS | status[7]), .ram_busy(ram_busy),
	.rxd(UART_RXD), .cts(ser_ready), .dcd(ser_ready), .txd(z88_txd), .rts(z88_rts),
	.r(r), .g(g), .b(b), .hblank(hblank), .vblank(vblank), .hsync(hsync), .vsync(vsync), .speaker(speaker), .lcd_on()
);

assign AUDIO_S   = 0;
assign AUDIO_MIX = 3;
assign AUDIO_L   = {1'b0, speaker, 14'd0};
assign AUDIO_R   = AUDIO_L;

// 640x360 picture, 16:9
assign CLK_VIDEO = clk_sys;
assign CE_PIXEL  = ce_pix;
assign VIDEO_ARX = 13'd16;
assign VIDEO_ARY = 13'd9;
assign {VGA_R, VGA_G, VGA_B} = {r, g, b};
assign VGA_HS = hsync;
assign VGA_VS = vsync;
assign VGA_DE = ~(hblank | vblank);
endmodule
