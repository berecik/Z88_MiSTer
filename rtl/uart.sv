// Cambridge Z88 core for MiSTer
// The serial port of the BLINK: registers RXD, RXE, RXC, TXD, TXC, UIT/UMK, UAK (ports E0-E6).
// Written from the Developers' Notes (chapter "Manipulating the Blink registers").
// Speeds 75 to 38400 baud, separate for sending and receiving; clk is 39.3216 MHz = 4096 x 9600.
// Not built: UTEST (fast test clock), RSRD (the received byte goes straight to the data register).
//
// SPDX-License-Identifier: GPL-3.0-or-later

module uart (
	input            clk,
	input            reset,

	input      [7:0] din,
	input      [2:0] frame,         // address lines A10-A8 on a write to TXD: second stop, first stop, start bit
	input            wr_rxc, wr_txd, wr_txc, wr_umk, wr_uak,
	input            rd_rxd,        // one clock at the start of a read of RXD
	output     [7:0] rxd_q, rxe, uit,
	output           irq,           // an enabled interrupt source is active

	input            rxd, cts, dcd, // cts, dcd: 1 = asserted
	output           txd,
	output           rts            // the RTS bit as the BLINK makes it: (RDRF and ARTS) xor IRTS
);

reg  [7:0] rxc = 8'h85, txc = 8'h65, umk = 0;
wire       shtw = rxc[7], loop = rxc[6], hold = rxc[5], arts = rxc[4], irts = rxc[3];
wire       atx  = txc[4], itx = txc[3];

function [19:0] period(input [2:0] baud);
	case (baud)
		0: period = 20'd524287;    // 75
		1: period = 20'd131071;    // 300
		2: period = 20'd65535;     // 600
		3: period = 20'd32767;     // 1200
		4: period = 20'd16383;     // 2400
		5: period = 20'd4095;      // 9600
		6: period = 20'd2047;      // 19200
		7: period = 20'd1023;      // 38400
	endcase
endfunction

// lines from outside, synchronised
reg [1:0] rxd_s = 2'b11, cts_s = 0, dcd_s = 0;
always @(posedge clk) begin
	rxd_s <= {rxd_s[0], rxd};
	cts_s <= {cts_s[0], cts};
	dcd_s <= {dcd_s[0], dcd};
end
wire cts_in = loop ? rts : cts_s[1];

// transmitter: a holding register and a shift register
reg [10:0] tx_hold, tx_sh;
reg  [3:0] tx_n = 0;            // bits still to send
reg [19:0] tx_cnt;
reg        tdre = 1, tx_line = 1;
assign     txd = tx_line ^ itx;

// receiver
reg  [7:0] rx_sh, rx_data = 0;
reg  [3:0] rx_n;
reg [19:0] rx_cnt;
reg  [1:0] rx_state = 0;        // 0 waits for a start bit, 1 start, 2 data, 3 stop
reg        rx_high = 0;         // the line was high since the last frame
reg        rdrf = 0, fe = 0, par = 0;
wire       rx_in = loop ? tx_line : rxd_s[1];

reg        ctsi = 0, dcdi = 0;

assign rts   = (rdrf & arts) ^ irts;
assign rxd_q = rx_data;
assign rxe   = {2'b00, fe, rx_in, 2'b00, par, 1'b0};
assign uit   = {1'b0, dcdi, ctsi, tdre, 1'b0, rdrf, dcd_s[1], cts_in};
assign irq   = (uit & umk & 8'h74) != 0;

always @(posedge clk) begin
	// transmit
	if (tx_n != 0) begin
		if (tx_cnt == 0) begin
			tx_n   <= tx_n - 1'd1;
			tx_cnt <= period(txc[2:0]);
			if (tx_n == 1) tx_line <= 1;
			else begin
				tx_line <= tx_sh[1];
				tx_sh   <= {1'b1, tx_sh[10:1]};
			end
		end
		else tx_cnt <= tx_cnt - 1'd1;
	end
	else if (!tdre && (!atx || cts_in)) begin
		tx_sh   <= tx_hold;
		tx_line <= tx_hold[0];
		tx_n    <= shtw ? 4'd10 : 4'd11;
		tx_cnt  <= period(txc[2:0]);
		tdre    <= 1;
	end
	if (wr_txd) begin
		tx_hold <= {frame[2], frame[1], din, frame[0]};
		tdre    <= 0;
	end

	// receive: the middle of each bit
	if (rx_in) rx_high <= 1;
	case (rx_state)
		0: if (!rx_in && rx_high) begin
				rx_cnt   <= period(rxc[2:0]) >> 1;
				rx_state <= 1;
			end
		1: if (rx_cnt == 0) begin
				rx_cnt   <= period(rxc[2:0]);
				rx_n     <= 0;
				rx_state <= rx_in ? 2'd0 : 2'd2;
			end
			else rx_cnt <= rx_cnt - 1'd1;
		2: if (rx_cnt == 0) begin
				rx_cnt <= period(rxc[2:0]);
				rx_sh  <= {rx_in, rx_sh[7:1]};
				rx_n   <= rx_n + 1'd1;
				if (rx_n == 7) rx_state <= 3;
			end
			else rx_cnt <= rx_cnt - 1'd1;
		3: if (rx_cnt == 0) begin
				rx_data  <= rx_sh;
				rdrf     <= 1;
				fe       <= ~rx_in;
				par      <= rx_in;
				rx_high  <= rx_in;
				rx_state <= 0;
			end
			else rx_cnt <= rx_cnt - 1'd1;
	endcase
	if (rd_rxd) rdrf <= 0;

	// CTS and DCD interrupts are level interrupts: ICTS/IDCD = 1 asks for the low level
	if (wr_uak) {dcdi, ctsi} <= {dcdi, ctsi} & ~din[6:5];
	if (cts_in    != txc[5]) ctsi <= 1;
	if (dcd_s[1]  != txc[6]) dcdi <= 1;

	if (wr_rxc) rxc <= din;
	if (wr_txc) txc <= din;
	if (wr_umk) umk <= din;

	if (reset || hold) begin
		tx_n     <= 0;
		tx_line  <= 1;
		tdre     <= 1;
		rx_state <= 0;
		rdrf     <= 0;
		fe       <= 0;
	end
	if (reset) begin
		rxc  <= 8'h85;
		txc  <= 8'h65;
		umk  <= 0;
		ctsi <= 0;
		dcdi <= 0;
	end
end

endmodule
