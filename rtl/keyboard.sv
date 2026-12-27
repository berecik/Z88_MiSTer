// Z88 keyboard: PC keys (PS/2 set 2) to the 8x8 matrix. Keys are mapped by position; the British Z88 layout has the
// same characters as a US PC keyboard. Special keys: F1 = HELP, F2 = INDEX, F3 = MENU, Ctrl = DIAMOND, Alt = SQUARE,
// ` = the pound key, Backspace and Delete = DEL.
// F4 shows or hides the key panel. License: GPL-3.0 or later.
module keyboard
(
	input             clk, reset,
	input      [10:0] ps2_key,   // [10] toggle, [9] pressed, [8] extended, [7:0] code
	output reg [63:0] keys,      // keys[row*8 + column] = 1 when pressed
	output            help       // the key panel is shown (F4 switches it)
);
// {valid, row, column}: row = address line A8-A15, column = data bit
reg [6:0] t;
`define K(r, c) t = {1'b1, 3'd``r, 3'd``c}
always @* begin
	t = 0;
	case (ps2_key[8:0])
		'h03E: `K(0, 0);  // 8
		'h03D: `K(0, 1);  // 7
		'h031: `K(0, 2);  // N
		'h033: `K(0, 3);  // H
		'h035: `K(0, 4);  // Y
		'h036: `K(0, 5);  // 6
		'h05A, 'h15A: `K(0, 6);  // Enter
		'h066, 'h171: `K(0, 7);  // Backspace, Delete: DEL
		'h043: `K(1, 0);  // I
		'h03C: `K(1, 1);  // U
		'h032: `K(1, 2);  // B
		'h034: `K(1, 3);  // G
		'h02C: `K(1, 4);  // T
		'h02E: `K(1, 5);  // 5
		'h175: `K(1, 6);  // up
		'h05D: `K(1, 7);  // backslash
		'h044: `K(2, 0);  // O
		'h03B: `K(2, 1);  // J
		'h02A: `K(2, 2);  // V
		'h02B: `K(2, 3);  // F
		'h02D: `K(2, 4);  // R
		'h025: `K(2, 5);  // 4
		'h172: `K(2, 6);  // down
		'h055: `K(2, 7);  // =
		'h046: `K(3, 0);  // 9
		'h042: `K(3, 1);  // K
		'h021: `K(3, 2);  // C
		'h023: `K(3, 3);  // D
		'h024: `K(3, 4);  // E
		'h026: `K(3, 5);  // 3
		'h174: `K(3, 6);  // right
		'h04E: `K(3, 7);  // -
		'h04D: `K(4, 0);  // P
		'h03A: `K(4, 1);  // M
		'h022: `K(4, 2);  // X
		'h01B: `K(4, 3);  // S
		'h01D: `K(4, 4);  // W
		'h01E: `K(4, 5);  // 2
		'h16B: `K(4, 6);  // left
		'h05B: `K(4, 7);  // ]
		'h045: `K(5, 0);  // 0
		'h04B: `K(5, 1);  // L
		'h01A: `K(5, 2);  // Z
		'h01C: `K(5, 3);  // A
		'h015: `K(5, 4);  // Q
		'h016: `K(5, 5);  // 1
		'h029: `K(5, 6);  // space
		'h054: `K(5, 7);  // [
		'h052: `K(6, 0);  // '
		'h04C: `K(6, 1);  // ;
		'h041: `K(6, 2);  // ,
		'h004: `K(6, 3);  // F3: MENU
		'h014, 'h114: `K(6, 4);  // Ctrl: DIAMOND
		'h00D: `K(6, 5);  // Tab
		'h012: `K(6, 6);  // left Shift
		'h005: `K(6, 7);  // F1: HELP
		'h00E: `K(7, 0);  // `: pound
		'h04A: `K(7, 1);  // /
		'h049: `K(7, 2);  // .
		'h058: `K(7, 3);  // Caps Lock
		'h006: `K(7, 4);  // F2: INDEX
		'h076: `K(7, 5);  // Esc
		'h011, 'h111: `K(7, 6);  // Alt: SQUARE
		'h059: `K(7, 7);  // right Shift
		default: ;
	endcase
end

reg old_toggle;
reg help_off = 0;    // registers start at 0 on the FPGA
assign help = ~help_off;
always @(posedge clk) begin
	old_toggle <= ps2_key[10];
	if (old_toggle != ps2_key[10] && t[6]) keys[t[5:0]] <= ps2_key[9];
	if (old_toggle != ps2_key[10] && ps2_key[9:0] == 10'h20C) help_off <= ~help_off;    // F4 pressed
	if (reset) keys <= 0;
end
endmodule
