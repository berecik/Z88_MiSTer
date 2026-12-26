derive_pll_clocks
derive_clock_uncertainty

# core specific constraints

# T80: the CPU registers change only on CEN_p/CEN_n (every 6 clocks), so paths inside it have 2 clocks
set_multicycle_path -from {emu|z88|cpu|*} -to {emu|z88|cpu|*} -setup 2
set_multicycle_path -from {emu|z88|cpu|*} -to {emu|z88|cpu|*} -hold 1
