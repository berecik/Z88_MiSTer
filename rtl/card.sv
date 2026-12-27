// One card in a slot of the Z88: what its chip does with the bytes the processor writes. License: GPL-3.0 or later.
//
// Types: 0 EPROM (read only; a write with "pgm" high programs the byte), 1 RAM, 2 AMD flash (29F010B, 29F040B,
// 29F080B, chosen by the size of the card), 3 Intel flash (28F004S5, 28F008SA).
// The memory of the card is in the SDRAM; this module only follows the commands and says what to do:
//   prog    this write programs a byte: memory = memory AND data (a chip can only clear bits)
//   erase   fill "erase_banks" banks of 16 KB, starting at bank "erase_bank", with FF
//   id_mode a read does not give the memory but "id_data" (chip identification or status register)
// Programming and erasing are done at once, so the status always says "ready".
module card
(
	input             clk, reset,
	input       [1:0] ctype,
	input       [5:0] mask,          // number of banks - 1: 07 = 128 KB, 1F = 512 KB, 3F = 1 MB
	input             vpp,           // programming voltage is on (Intel flash needs it; only slot 3 has it)
	input             pgm,       // EPROM programming mode of the BLINK (only slot 3)

	input             wr,            // one pulse for each byte the processor writes to the card
	input      [19:0] addr,
	input       [7:0] data,
	output            prog,          // with "wr"
	output reg        erase = 0,     // one pulse
	output reg  [5:0] erase_bank,
	output reg  [6:0] erase_banks,

	input       [7:0] rd_addr,       // low byte of the address being read
	output            id_mode,
	output      [7:0] id_data
);

localparam READ = 0, UNLOCK1 = 1, UNLOCK2 = 2, ID = 3, PROG = 4, ERASE0 = 5, ERASE1 = 6, ERASE2 = 7, STATUS = 8, ERASE_OK = 9;
reg [3:0] state = READ;
reg [7:0] status = 8'h80;         // Intel: bit 7 ready, 5 erase error, 4 pgm error, 3 no programming voltage

wire amd = ctype == 2, intel = ctype == 3;
wire is_555 = addr[10:0] == 11'h555, is_2aa = addr[10:0] == 11'h2AA;
// AMD 29F010B has sectors of 16 KB, the others of 64 KB
wire small_sectors = amd && mask == 6'h07;

assign prog = wr && ((ctype == 0 && pgm) || (amd && state == PROG) || (intel && state == PROG && vpp));

assign id_mode = (amd && state == ID) || (intel && (state == ID || state == STATUS));
wire [7:0] amd_id   = mask == 6'h07 ? 8'h20 : mask == 6'h1F ? 8'hA4 : 8'hD5;
wire [7:0] intel_id = mask == 6'h1F ? 8'hA7 : 8'hA2;
assign id_data = state == STATUS ? status :
                 rd_addr == 0 ? (amd ? 8'h01 : 8'h89) :
                 rd_addr == 1 ? (amd ? amd_id : intel_id) : 8'h00;

always @(posedge clk) begin
	erase <= 0;
	if (reset) begin
		state  <= READ;
		status <= 8'h80;
	end
	else if (wr && amd) begin
		case (state)
			READ, ID: begin
				if (data == 8'hF0) state <= READ;
				else if (is_555 && data == 8'hAA) state <= UNLOCK1;     // the identification stays until F0
			end
			UNLOCK1: state <= is_2aa && data == 8'h55 ? UNLOCK2 : READ;
			UNLOCK2: begin
				state <= READ;
				if (is_555) case (data)
					8'h90: state <= ID;
					8'hA0: state <= PROG;
					8'h80: state <= ERASE0;
					default: ;
				endcase
			end
			PROG:   state <= READ;
			ERASE0: state <= is_555 && data == 8'hAA ? ERASE1 : READ;
			ERASE1: state <= is_2aa && data == 8'h55 ? ERASE2 : READ;
			ERASE2: begin
				state <= READ;
				if (data == 8'h30) begin               // one sector
					erase       <= 1;
					erase_bank  <= small_sectors ? addr[19:14] & mask : {addr[19:16], 2'b00} & mask;
					erase_banks <= small_sectors ? 7'd1 : 7'd4;
				end
				else if (is_555 && data == 8'h10) begin  // the whole chip
					erase       <= 1;
					erase_bank  <= 0;
					erase_banks <= {1'b0, mask} + 1'd1;
				end
			end
			default: state <= READ;
		endcase
	end
	else if (wr && intel) begin
		case (state)
			PROG: begin
				state <= STATUS;
				if (!vpp) status <= status | 8'h18;
			end
			ERASE_OK: begin
				state <= STATUS;
				if (data != 8'hD0) status <= status | 8'h30;        // wrong command sequence
				else if (!vpp)     status <= status | 8'h28;
				else begin
					erase       <= 1;
					erase_bank  <= {addr[19:16], 2'b00} & mask;      // blocks of 64 KB
					erase_banks <= 7'd4;
				end
			end
			default: case (data)
				8'h90:        state  <= ID;
				8'h40, 8'h10: state  <= PROG;
				8'h20:        state  <= ERASE_OK;
				8'h70:        state  <= STATUS;
				8'h50:        status <= 8'h80;
				8'hFF:        state  <= READ;
				default: ;
			endcase
		endcase
	end
end

endmodule
