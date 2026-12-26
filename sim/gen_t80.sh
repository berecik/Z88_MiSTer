#!/bin/sh
# gen_t80.sh: converts T80 (VHDL) to Verilog for the simulator
cd "$(dirname "$0")/.." && mkdir -p sim/gen && docker run --rm -u $(id -u):$(id -g) -v $PWD:/w -w /w/sim/gen hdlc/ghdl sh -c 'R=../../rtl/T80; ghdl -a --std=08 -fsynopsys $R/T80_Pack.vhd $R/T80_ALU.vhd $R/T80_MCode.vhd $R/T80_Reg.vhd $R/T80.vhd $R/T80pa.vhd && ghdl synth --latches --std=08 -fsynopsys --out=verilog T80pa' > sim/gen/t80pa.v 2> sim/gen/ghdl.log
