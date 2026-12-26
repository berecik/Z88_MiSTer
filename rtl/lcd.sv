// Z88 LCD: reads the screen file and the fonts as the BLINK does and draws 640x64 pixels into a frame buffer.
// One memory read per slot: for every pixel row and every character col 2 bytes of the screen file and 1 font byte.
// License: GPL-3.0 or later.
//
// Screen file: 8 lines of 256 bytes; a col is 2 bytes (character, attributes); 108 cells are read per line.
// Attributes: bit 5 hires, 4 reverse, 3 flash, 2 grey, 1 underline (hires: character bit 9), 0 character bit 8.
// hires+reverse+flash = lores cursor, hires+reverse+grey = null (no width). Lores cells are 6 pixels wide, hires 8.
module lcd
(
	input             clk, reset,
	input             slot_req,     // the parent takes mem_req and mem_addr in this clock
	input             slot_ack,     // mem_q holds the answer to the request of this slot
	input      [21:0] lores0, lores1, hires0, hires1, sbf,
	input             flash_empty,  // flashing characters are blank now
	input             cursor_inv,   // the cursor is shown reversed now
	output reg        mem_req,
	output reg [21:0] mem_addr,
	input       [7:0] mem_q,
	output reg        fb_we,
	output reg [15:0] fb_addr,      // {y, x}
	output reg  [1:0] fb_data       // 0 = off, 1 = on, 2 = grey
);
localparam CHAR = 0, ATTR = 1, FONT = 2, FILL = 3;
reg  [1:0] state;
reg  [5:0] y;
reg  [9:0] x;              // next free pixel in the row
reg  [6:0] col;
reg  [7:0] ch, at;

wire       hrs = mem_q[5], rev = mem_q[4], fls = mem_q[3], gry = mem_q[2];
wire       is_cursor = hrs & rev & fls;
wire       is_null   = hrs & rev & ~fls & gry;
wire       is_lores  = ~hrs | is_cursor;
wire [8:0] lores_code = {mem_q[0], ch};
wire [9:0] hires_code = {mem_q[1:0], ch};
wire [3:0] width      = is_lores ? 4'd6 : 4'd8;
wire       fits       = x + width <= 640;

// drawing of one col row, one pixel per clock
reg  [7:0] shift;
reg  [3:0] draw_left;
reg  [9:0] draw_x;
reg  [1:0] ink;
reg  [9:0] fill_x;
reg        filling, pending;

wire [21:0] col_addr = sbf + {y[5:3], col, 1'b0};

always @(posedge clk) begin
	fb_we <= 0;
	if (draw_left != 0) begin
		fb_we     <= 1;
		fb_addr   <= {y, draw_x};
		fb_data   <= shift[7] ? ink : 2'd0;
		shift     <= {shift[6:0], 1'b0};
		draw_x    <= draw_x + 1'd1;
		draw_left <= draw_left - 1'd1;
	end
	else if (filling) begin
		fb_we   <= 1;
		fb_addr <= {y, fill_x};
		fb_data <= 0;
		fill_x  <= fill_x + 1'd1;
		if (fill_x == 639) begin
			filling <= 0;
			y       <= y + 1'd1;
			x       <= 0;
			col    <= 0;
			state   <= CHAR;
		end
	end

	if (slot_req) pending <= mem_req;    // a request of the current state goes out now
	if (slot_ack && pending) begin
		case (state)
			CHAR: begin
				ch    <= mem_q;
				state <= ATTR;
			end
			ATTR: begin
				at <= mem_q;
				if (is_null || !fits) begin
					col  <= col + 1'd1;
					state <= (col == 107 || x >= 640) ? FILL : CHAR;
				end
				else state <= FONT;
			end
			FONT: begin
				// "at" holds the attributes now
				draw_x <= x;
				ink    <= (at[2] && !(at[5] & at[4] & at[3])) ? 2'd2 : 2'd1;
				if (!at[5] || (at[5] & at[4] & at[3])) begin    // lores or cursor: bits 5-0
					draw_left <= 6;
					x         <= x + 10'd6;
					if (at[5])                      shift <= {(cursor_inv ? ~mem_q[5:0] : mem_q[5:0]), 2'b00};
					else if (at[3] && flash_empty)  shift <= 0;
					else if (at[1] && y[2:0] == 7)  shift <= {{6{~at[4]}}, 2'b00};    // underline
					else                            shift <= {(at[4] ? ~mem_q[5:0] : mem_q[5:0]), 2'b00};
				end
				else begin
					draw_left <= 8;
					x         <= x + 10'd8;
					shift     <= (at[3] && flash_empty) ? 8'd0 : at[4] ? ~mem_q : mem_q;
				end
				col  <= col + 1'd1;
				state <= col == 107 ? FILL : CHAR;
			end
			default: ;
		endcase
	end
	if (state == FILL && !filling && draw_left == 0) begin    // the rest of the row is blank
		if (x >= 640) begin
			y     <= y + 1'd1;
			x     <= 0;
			col  <= 0;
			state <= CHAR;
		end
		else begin
			filling <= 1;
			fill_x  <= x;
		end
	end

	// the request for the next slot
	case (state)
		CHAR: begin mem_req <= 1; mem_addr <= col_addr; end
		ATTR: begin mem_req <= 1; mem_addr <= col_addr + 1'd1; end
		FONT: begin
			mem_req <= 1;
			if (!at[5] || (at[5] & at[4] & at[3]))
				mem_addr <= ({at[0], ch} >= 9'h1C0) ? lores0 + {ch[5:0], y[2:0]} : lores1 + {at[0], ch, y[2:0]};
			else
				mem_addr <= ({at[1:0], ch} >= 10'h300) ? hires1 + {ch, y[2:0]} : hires0 + {at[1:0], ch, y[2:0]};
		end
		FILL: mem_req <= 0;
	endcase

	if (reset) begin
		state     <= CHAR;
		y         <= 0;
		x         <= 0;
		col      <= 0;
		draw_left <= 0;
		filling   <= 0;
		mem_req   <= 0;
		pending   <= 0;
	end
end
endmodule
