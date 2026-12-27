// Internal RAM of the Z88 kept in a file on the SD card. License: GPL-3.0 or later.
//
// The MiSTer mounts a file (games/Z88/boot.vhd at start, or one chosen in the menu). When it is mounted, the file is
// copied into the RAM while the Z88 is held in reset; the reset that follows is a soft reset for OZ, so the files stay.
// On "save" the RAM is copied back into the file while the processor stands still, so the file is one moment of
// the RAM. The file holds the RAM from its first byte; at most 512 KB are used.
module ramfile
(
	input             clk,
	// from hps_io, disk 0
	input             img_mounted, img_readonly,
	input      [63:0] img_size,
	output reg [31:0] sd_lba,
	output reg        sd_rd = 0, sd_wr = 0,
	input             sd_ack,
	input       [8:0] sd_buff_addr,
	input       [7:0] sd_buff_dout,
	output      [7:0] sd_buff_din,
	input             sd_buff_wr,

	input             save,          // start saving (a level is enough; looked at when idle)
	output            loading,       // hold the Z88 in reset
	output            saving,        // hold the processor
	output reg        mounted = 0,   // a file that can be written is there
	// memory: one byte per request; "m_ack" comes when it is done and m_rdata is valid
	output reg        m_req = 0,
	output            m_we,
	output     [18:0] m_addr,
	output      [7:0] m_wdata,
	input       [7:0] m_rdata,
	input             m_ack
);

// one block of 512 bytes, between the MiSTer and the memory
reg [7:0] block[512];
reg [8:0] pos;
reg [7:0] block_q, byte_q;
reg       block_we;
// the MiSTer has the block while "sd_ack" is high, the copy to or from the memory has it otherwise
wire [8:0] block_addr = sd_ack ? sd_buff_addr : pos;
always @(posedge clk) begin
	if (sd_ack ? sd_buff_wr : block_we) block[block_addr] <= sd_ack ? sd_buff_dout : byte_q;
	block_q <= block[block_addr];
end
assign sd_buff_din = block_q;

localparam IDLE = 0, L_ASK = 1, L_GET = 2, L_COPY = 3, S_COPY = 4, S_ASK = 5, S_PUT = 6, NEXT = 7;
reg  [2:0] state = IDLE;
reg [10:0] blocks = 0;       // size of the file in blocks, at most 1024
reg  [9:0] blk;
reg        is_save, readonly = 0, mount_old = 0, mount_wait = 0, save_old = 0, ack_seen;
reg  [1:0] wait_q;           // the block memory answers one clock after "pos" changes

assign loading = state != IDLE && !is_save;
assign saving  = state != IDLE &&  is_save;
assign m_we    = !is_save;
assign m_addr  = {blk, pos};
assign m_wdata = block_q;

always @(posedge clk) begin
	block_we  <= 0;
	mount_old <= img_mounted;
	save_old  <= save;
	if (img_mounted && !mount_old) mount_wait <= 1;
	case (state)
		IDLE: begin
			blk <= 0;
			pos <= 0;
			if (mount_wait) begin
				mount_wait <= 0;
				blocks   <= img_size[63:19] != 0 ? 11'd1024 : {1'b0, img_size[18:9]};
				readonly <= img_readonly;
				mounted  <= 0;
				if (img_size[63:9] != 0) begin is_save <= 0; state <= L_ASK; end
			end
			else if (save && !save_old && mounted) begin is_save <= 1; wait_q <= 0; state <= S_COPY; end
		end

		// load: ask the MiSTer for a block, then write its 512 bytes into the memory
		L_ASK: begin
			sd_lba   <= blk;
			sd_rd    <= 1;
			ack_seen <= 0;
			state    <= L_GET;
		end
		L_GET: begin
			if (sd_ack) begin sd_rd <= 0; ack_seen <= 1; end
			if (ack_seen && !sd_ack) begin wait_q <= 0; state <= L_COPY; end
		end
		L_COPY: begin
			if (wait_q != 2) wait_q <= wait_q + 1'd1;
			else if (!m_req) m_req <= 1;
			if (m_req && m_ack) begin
				m_req  <= 0;
				wait_q <= 0;
				pos    <= pos + 1'd1;
				if (pos == 511) state <= NEXT;
			end
		end

		// save: read 512 bytes from the memory, then give the block to the MiSTer
		S_COPY: begin
			if (wait_q != 2) wait_q <= wait_q + 1'd1;
			else if (!m_req) m_req <= 1;
			if (m_req && m_ack) begin
				m_req    <= 0;
				byte_q   <= m_rdata;
				block_we <= 1;
				wait_q   <= 3;
			end
			if (wait_q == 3) begin          // the byte is in the block now
				wait_q <= 0;
				pos    <= pos + 1'd1;
				if (pos == 511) state <= S_ASK;
			end
		end
		S_ASK: begin
			sd_lba   <= blk;
			sd_wr    <= 1;
			ack_seen <= 0;
			state    <= S_PUT;
		end
		S_PUT: begin
			if (sd_ack) begin sd_wr <= 0; ack_seen <= 1; end
			if (ack_seen && !sd_ack) state <= NEXT;
		end

		NEXT: begin
			blk    <= blk + 1'd1;
			wait_q <= 0;
			if (blk + 1'd1 == blocks) begin
				mounted <= !readonly;
				state   <= IDLE;
			end
			else state <= is_save ? S_COPY : L_ASK;
		end
	endcase
end

endmodule
