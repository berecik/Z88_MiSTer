// Video output: a 640x360 picture (x3 = 1920x1080). With the key panel: the 640x64 LCD near the top and the panel
// below it. Without the panel: the LCD in the middle.
// 832 x 394 pixels at 19.6608 MHz: 23.63 kHz, 59.98 Hz. License: GPL-3.0 or later.
// The panel is 80x16 characters of 8x16; tools/make_help.py makes help_text.hex (colour[9:7], character[6:0])
// and help_font.hex.
module video
(
	input             clk,
	output reg        ce_pix = 0,
	input             lcd_on,
	input             help,         // show the key panel
	input      [39:0] debug,        // debug strip at the top: 40 squares, bit 39 on the left; green = 1
	input             debug_on,
	output     [15:0] fb_addr,      // {y, x}; the data arrives one clock later
	input       [1:0] fb_data,      // 0 = off, 1 = on, 2 = grey
	output reg  [7:0] r, g, b,
	output reg        hblank, vblank, hsync, vsync
);
localparam HELP_TOP = 100;
reg        help_q;
wire [8:0] lcd_top = help_q ? 9'd24 : 9'd148;

reg [9:0] h = 0;
reg [8:0] v = 0;
always @(posedge clk) ce_pix <= ~ce_pix;

wire [8:0] lcd_y = v - lcd_top;
assign fb_addr = {lcd_y[5:0], h};
wire in_lcd = h < 640 && v >= lcd_top && v < lcd_top + 9'd64;

// key panel: the character of the next column is fetched in advance
reg [9:0] text[0:2047];
reg [7:0] font[0:2047];
initial begin
	$readmemh("rtl/help_text.hex", text);
	$readmemh("rtl/help_font.hex", font);
end
wire [8:0] help_y  = v - 9'd100;  // HELP_TOP
wire       in_help = h < 640 && v >= HELP_TOP && v < HELP_TOP + 256;
wire [6:0] column  = h >= 640 ? 7'd0 : h[9:3] + 7'd1;
reg  [9:0] char_q;
reg  [7:0] glyph, glyph_row;
reg  [2:0] ink, ink_next;
always @(posedge clk) begin
	char_q   <= text[{help_y[7:4], column}];
	glyph    <= font[{char_q[6:0], help_y[3:0]}];
	ink_next <= char_q[9:7];
end

always @(posedge clk) if (ce_pix) begin
	h <= h + 1'd1;
	if (h == 831) begin
		h <= 0;
		v <= v == 393 ? 9'd0 : v + 1'd1;
		if (v == 393) help_q <= help;    // changes only between frames
	end
	if (h >= 640 || h[2:0] == 7) begin glyph_row <= glyph; ink <= ink_next; end
	// the frame buffer has already answered for this h (its address is stable for two clocks)
	hblank <= h >= 640;
	vblank <= v >= 360;
	hsync  <= h >= 688 && h < 752;
	vsync  <= v >= 370 && v < 374;
	{r, g, b} <= 24'h202428;                       // case
	if (in_lcd) begin
		if (!lcd_on)  {r, g, b} <= 24'hA8B0A0;      // LCD switched off
		else case (fb_data)
			2'd1:    {r, g, b} <= 24'h461B7D;
			2'd2:    {r, g, b} <= 24'h90B0A7;
			default: {r, g, b} <= 24'hD2E0B9;
		endcase
	end
	else if (debug_on && h < 640 && v >= 8 && v < 20 && h[3:0] < 12) {r, g, b} <= debug[6'd39 - h[9:4]] ? 24'h40FF40 : 24'hC02020;
	else if (in_help && help_q && glyph_row[~h[2:0]]) case (ink)
		1: {r, g, b} <= 24'hFFE040;
		2: {r, g, b} <= 24'h60FF60;
		3: {r, g, b} <= 24'hFF8070;
		4: {r, g, b} <= 24'h60E0FF;
		5: {r, g, b} <= 24'h909090;
		default: {r, g, b} <= 24'hE0E0E0;
	endcase
end
endmodule
