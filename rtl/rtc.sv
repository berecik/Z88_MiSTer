// Clock of the MiSTer as a Z88 date. License: GPL-3.0 or later.
//
// OZ keeps the time as seconds: a 48-bit base in the RAM plus the hardware timer of the BLINK
// (minutes * 60 + seconds). The date part is the Julian Day Number, so "now" = JDN * 86400 + seconds of the day.
// This module turns the time sent by the MiSTer (BCD, local time, years 2000-2099) into that number and then
// counts seconds by itself. z88.sv gives "now - hardware timer" to OZ in place of the base it has in the RAM.
module rtc
(
	input             clk,        // 39.3216 MHz
	input      [64:0] rtc,        // from hps_io: [64] changes with every new time; BCD sec, min, hour, day, month, year
	output reg [47:0] now,
	output reg        valid = 0   // a time has arrived
);

function [6:0] bcd(input [7:0] v);
	bcd = v[7:4] * 4'd10 + v[3:0];
endfunction

wire [6:0] sec = bcd(rtc[7:0]), min = bcd(rtc[15:8]), hour = bcd(rtc[23:16]);
wire [6:0] day = bcd(rtc[31:24]), month = bcd(rtc[39:32]), year = bcd(rtc[47:40]);

// days before each month in a year that is not a leap year
function [8:0] days_before(input [6:0] m);
	case (m)
		      1: days_before = 0;
		      2: days_before = 31;
		      3: days_before = 59;
		      4: days_before = 90;
		      5: days_before = 120;
		      6: days_before = 151;
		      7: days_before = 181;
		      8: days_before = 212;
		      9: days_before = 243;
		     10: days_before = 273;
		     11: days_before = 304;
		default: days_before = 334;
	endcase
endfunction

reg        seen = 0;
reg  [2:0] step = 0;
reg [21:0] jdn;
reg [16:0] daysec;
reg [47:0] start;
reg [25:0] div = 0;

always @(posedge clk) begin
	div <= div + 1'd1;
	if (div == 26'd39321599) begin
		div <= 0;
		now <= now + 1'd1;
	end

	seen <= rtc[64];
	if (seen != rtc[64]) step <= 1;
	case (step)
		1: begin
			// 1 January 2000 is day 2451545; every fourth year from 2000 to 2096 is a leap year
			jdn    <= 22'd2451544 + year * 9'd365 + ((year + 2'd3) >> 2) + days_before(month) + day + (year[1:0] == 0 && month > 2);
			daysec <= hour * 12'd3600 + min * 6'd60 + sec;
			step   <= 2;
		end
		2: begin
			start <= jdn * 17'd86400;
			step  <= 3;
		end
		3: begin
			now   <= start + daysec;
			div   <= 0;
			valid <= month != 0;       // all zeros: the MiSTer sent no time
			step  <= 0;
		end
		default: ;
	endcase
end

endmodule
