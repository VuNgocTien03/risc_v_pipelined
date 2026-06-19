# -----------------------------------------------------------------------------
# Makefile mô phỏng (Icarus Verilog + lint Verilator).
# Các target chạy lệnh TỪ THƯ MỤC GỐC dự án để đường dẫn tương đối trong
# testbench (test/program.mem, sim/top.vcd) luôn đúng. Dùng từ thư mục gốc:
#     make -C sim            # biên dịch + chạy (icarus)
#     make -C sim lint       # lint bằng verilator
#     make -C sim wave       # mở waveform bằng gtkwave
#     make -C sim clean
# -----------------------------------------------------------------------------
ROOT  := ..
FLIST := rtl/rtl.f
TB    := tb/tb_top.v
VVP   := sim/top.vvp
VCD   := sim/top.vcd

.PHONY: all build run units all-tests lint wave clean

all: run

# Chạy toàn bộ unit test của từng khối
units:
	cd $(ROOT) && bash sim/run_units.sh

# Unit test + integration test
all-tests: units run

build:
	cd $(ROOT) && iverilog -g2012 -o $(VVP) -f $(FLIST) $(TB)

run: build
	cd $(ROOT) && vvp $(VVP)

lint:
	cd $(ROOT) && verilator --lint-only -Wall -f $(FLIST) --top-module top

wave:
	cd $(ROOT) && gtkwave $(VCD) &

clean:
	cd $(ROOT) && rm -f sim/*.vvp $(VCD)
