// Memory of the Z88 kept in files on the SD card. License: GPL-3.0 or later.
//
// Disk 0 is the internal RAM (at most 512 KB), disks 1-3 are the cards in slots 1-3 (at most 1 MB each). The MiSTer
// mounts games/Z88/boot.vhd and boot1.vhd-boot3.vhd at start, or files chosen in the menu.
// - Internal RAM: when its file is mounted it is copied into the RAM while the Z88 is held in reset; the reset that
//   follows is a soft reset for OZ, so the files stay.
// - A card: the card flap is opened, the file is copied into the slot (or the slot is emptied), the flap is closed.
//   OZ looks at its cards again when the flap closes, as on a real Z88.
// - A RAM card: OZ takes RAM cards into use only at a reset, so it is loaded like the internal RAM, with the Z88
//   held in reset and the flap closed (an open flap at reset would be a hard reset).
// - At the start of the core the MiSTer mounts several files one after another. The Z88 stays in reset from the
//   first of them until 0.3 s after the last, and no flap is used: OZ must not run on half of its memory. The flap
//   is used only when the Z88 has been running for 3 seconds.
// - On "save" every file that can be written and whose memory has changed is written back while the processor
//   stands still, so each file is one moment of the memory.
module ramfile
(
	input             clk,
	// from hps_io, disks 0-3
	input       [3:0] img_mounted,
	input             img_readonly,
	input      [63:0] img_size,
	output reg [31:0] sd_lba,
	output reg  [3:0] sd_rd = 0, sd_wr = 0,
	input       [3:0] sd_ack,
	input       [8:0] sd_buff_addr,
	input       [7:0] sd_buff_dout,
	output      [7:0] sd_buff_din,
	input             sd_buff_wr,

	input             save,            // start saving (the rising edge counts)
	input       [3:1] is_ram,          // the card in this slot is a RAM card
	input       [3:0] written,         // one pulse when the processor changes the memory of that disk
	output            loading,         // hold the Z88 in reset: the internal RAM is being loaded
	output            busy,            // hold the processor: a copy is going on
	output reg        flap = 0,        // the card flap is open
	output reg  [3:1] present = 0,     // a card is in the slot
	output reg  [5:0] bank_mask[1:3],  // its size: number of banks of 16 KB - 1
	// memory: one byte per request; "m_ack" comes when it is done and m_rdata is valid
	output reg        m_req = 0,
	output            m_we,
	output     [21:0] m_addr,
	output      [7:0] m_wdata,
	input       [7:0] m_rdata,
	input             m_ack
);

// one block of 512 bytes, between the MiSTer and the memory: the MiSTer has it while "sd_ack" is high
reg  [7:0] block[512];
reg  [8:0] pos;
reg  [7:0] block_q, byte_q;
reg        block_we;
wire       ack = sd_ack != 0;
wire [8:0] block_addr = ack ? sd_buff_addr : pos;
always @(posedge clk) begin
	if (ack ? sd_buff_wr : block_we) block[block_addr] <= ack ? sd_buff_dout : byte_q;
	block_q <= block[block_addr];
end
assign sd_buff_din = block_q;

localparam IDLE = 0, L_ASK = 1, L_GET = 2, L_COPY = 3, S_COPY = 4, S_ASK = 5, S_PUT = 6, NEXT = 7, FLAP_OPEN = 8,
           FLAP_CLOSE = 9, S_START = 10;
localparam FLAP_TIME = 22'd3932160;   // 0.1 s: long enough for OZ to see the flap

reg  [3:0] state = IDLE;
reg [11:0] blocks[4];        // size of each file in blocks of 512 bytes; 0 = no file
reg [11:0] new_blocks[4];
reg  [3:0] readonly = 0, new_readonly, dirty = 0, mount_wait = 0, mount_old = 0, save_wait = 0;
reg  [1:0] disk;
reg [10:0] blk;
reg        is_save = 0, save_old = 0, ack_seen;
reg  [1:0] wait_q;           // the block memory answers one clock after "pos" changes
reg [21:0] timer;
reg        use_flap = 0, hold_reset = 0;
wire [1:0] pick = mount_wait[1] ? 2'd1 : mount_wait[2] ? 2'd2 : mount_wait[3] ? 2'd3 : 2'd0;   // cards first
reg [23:0] settle;           // time in IDLE since the last mount, while the reset is held
reg [26:0] uptime = 0;       // time the Z88 has been running; stops at 3 s

initial begin
	blocks[0] = 0; blocks[1] = 0; blocks[2] = 0; blocks[3] = 0;
end

wire copying   = state != IDLE && state != FLAP_OPEN && state != FLAP_CLOSE;
wire   by_reset = !use_flap;
assign loading = hold_reset;
assign busy    = copying;
assign m_we    = !is_save;
assign m_addr  = disk == 0 ? {3'b001, blk[9:0], pos} : {disk, blk, pos};
assign m_wdata = block_q;

// size of a file in blocks: at most 1 MB, whole blocks only
wire [11:0] size_blocks = img_size[63:20] != 0 ? 12'd2048 : {1'b0, img_size[19:9]};

integer i;
always @(posedge clk) begin
	block_we  <= 0;
	mount_old <= img_mounted;
	save_old  <= save;
	dirty     <= dirty | written;
	for (i = 0; i < 4; i = i + 1) if (img_mounted[i] && !mount_old[i]) begin
		mount_wait[i]   <= 1;
		new_blocks[i]   <= i == 0 && size_blocks > 1024 ? 12'd1024 : size_blocks;
		new_readonly[i] <= img_readonly;
	end
	if (save && !save_old) save_wait <= dirty & ~readonly;

	case (state)
		IDLE: begin
			blk    <= 0;
			pos    <= 0;
			wait_q <= 0;
			if (hold_reset) begin
				settle <= settle + 1'd1;
				uptime <= 0;
				if (settle == 24'd11796480) hold_reset <= 0;            // 0.3 s without a new file
			end
			else if (uptime != 27'd117964800) uptime <= uptime + 1'd1;  // 3 s
			if (mount_wait != 0) begin
				is_save <= 0;
				disk    <= pick;
				timer   <= FLAP_TIME;
				state   <= FLAP_OPEN;
				settle  <= 0;
				if (pick != 0 && !is_ram[pick] && uptime == 27'd117964800 && !hold_reset) use_flap <= 1;
				else begin
					use_flap   <= 0;
					hold_reset <= 1;
				end
			end
			else if (save_wait != 0 && !hold_reset) begin
				is_save <= 1;
				disk    <= save_wait[0] ? 2'd0 : save_wait[1] ? 2'd1 : save_wait[2] ? 2'd2 : 2'd3;
				state   <= S_START;
			end
		end

		// a new file: take its size; a card needs the flap open first
		FLAP_OPEN: begin
			if (!by_reset) flap <= 1;
			timer <= timer - 1'd1;
			if (by_reset || timer == 0) begin
				mount_wait[disk] <= 0;
				blocks[disk]     <= new_blocks[disk];
				readonly[disk]   <= new_readonly[disk];
				dirty[disk]      <= 0;
				save_wait[disk]  <= 0;
				if (disk != 0) begin
					present[disk]   <= new_blocks[disk] >= 64;           // at least 32 KB
					bank_mask[disk] <= new_blocks[disk][11:5] - 1'd1;
				end
				timer <= FLAP_TIME;
				state <= new_blocks[disk] != 0 ? L_ASK : FLAP_CLOSE;
			end
		end
		FLAP_CLOSE: begin
			timer <= timer - 1'd1;
			if (by_reset || timer == 0) begin
				flap  <= 0;
				state <= IDLE;
			end
		end

		// load: ask the MiSTer for a block, then write its 512 bytes into the memory
		L_ASK: begin
			sd_lba      <= blk;
			sd_rd[disk] <= 1;
			ack_seen    <= 0;
			state       <= L_GET;
		end
		L_GET: begin
			if (ack) begin sd_rd <= 0; ack_seen <= 1; end
			if (ack_seen && !ack) begin wait_q <= 0; state <= L_COPY; end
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
		S_START: begin
			if (blocks[disk] == 0) begin
				save_wait[disk] <= 0;
				state           <= IDLE;
			end
			else state <= S_COPY;
		end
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
			sd_lba      <= blk;
			sd_wr[disk] <= 1;
			ack_seen    <= 0;
			state       <= S_PUT;
		end
		S_PUT: begin
			if (ack) begin sd_wr <= 0; ack_seen <= 1; end
			if (ack_seen && !ack) state <= NEXT;
		end

		NEXT: begin
			blk    <= blk + 1'd1;
			wait_q <= 0;
			pos    <= 0;
			if ({1'b0, blk} + 1'd1 == blocks[disk]) begin
				if (is_save) begin
					save_wait[disk] <= 0;
					dirty[disk]     <= 0;
					state           <= IDLE;
				end
				else state <= FLAP_CLOSE;
			end
			else state <= is_save ? S_COPY : L_ASK;
		end
		default: state <= IDLE;
	endcase
end

endmodule
