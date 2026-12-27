RTL = ../rtl/z88.sv ../rtl/rtc.sv ../rtl/ramfile.sv ../rtl/card.sv ../rtl/uart.sv ../rtl/lcd.sv ../rtl/video.sv
VFLAGS = --cc --exe --build -j 8 -O3 --x-assign fast --x-initial fast -Wno-fatal -Wno-lint -Wno-style -CFLAGS "-O3 -march=native -std=c++20" -LDFLAGS "-lz" --top-module z88
obj_dir/test_start: $(RTL) gen/t80pa.v test_start.cpp ../rtl/help_text.hex ../rtl/help_font.hex
	ln -sfn ../rtl rtl
	verilator $(VFLAGS) -Mdir obj_dir -o test_start $(RTL) gen/t80pa.v test_start.cpp
gen/t80pa.v:
	./gen_t80.sh
clean:
	rm -rf obj_dir
obj_sdram/test_sdram: $(RTL) ../rtl/sdram.sv sdram_model.sv gen/t80pa.v test_sdram.cpp
	ln -sfn ../rtl rtl
	verilator $(subst --top-module z88,--top-module z88_sdram,$(VFLAGS)) -Mdir obj_sdram -o test_sdram $(RTL) ../rtl/sdram.sv sdram_model.sv gen/t80pa.v test_sdram.cpp
