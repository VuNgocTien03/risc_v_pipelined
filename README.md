# RISC-V Pipelined (RV32I)

Bộ xử lý RISC-V pipelined 5 tầng viết bằng Verilog, xây dựng theo Chương 7 của
*Digital Design and Computer Architecture, RISC-V Edition* (Harris & Harris),
mở rộng để hỗ trợ **toàn bộ tập lệnh số nguyên cơ bản RV32I**.

Thiết kế được module hóa (mỗi tầng pipeline là một module) và để bộ nhớ nằm
ngoài core, nhờ vậy có thể phát triển thành SoC với các ngoại vi ánh xạ bộ nhớ,
rồi đưa qua mô phỏng/verify và layout vật lý.

## Cấu trúc thư mục

```
risc_v_pipelined/
├── README.md
├── docs/
│   ├── architecture.md         # vi kiến trúc, các tầng, hazard
│   ├── instruction_set.md      # các lệnh RV32I được hỗ trợ
│   └── simulation.md           # hướng dẫn chạy tb & xem waveform
├── rtl/
│   ├── rtl.f                   # danh sách file dùng cho sim / lint
│   ├── components/             # khối tái dùng (alu, regfile, mux, extend…)
│   ├── core/                   # controller, decoders, hazard unit, core riscv
│   ├── stages/                 # 5 tầng pipeline
│   │   ├── fetch_stage.v       #   1 IF
│   │   ├── decode_stage.v      #   2 ID
│   │   ├── execute_stage.v     #   3 EX
│   │   ├── memory_stage.v      #   4 MEM
│   │   └── writeback_stage.v   #   5 WB
│   ├── memory/                 # imem, dmem (behavioral)
│   └── soc/
│       └── top.v               # core + bộ nhớ (điểm móc cho ngoại vi)
├── tb/
│   ├── tb_top.v                # integration test (tự kiểm tra cả CPU)
│   └── unit/                   # unit test từng khối (alu, regfile, …)
├── sim/
│   ├── Makefile                # chạy icarus + lint verilator
│   └── run_units.sh            # chạy toàn bộ unit test
├── synth/
│   └── README.md               # ghi chú flow back-end (Yosys/OpenROAD)
└── test/
    └── program.mem             # chương trình demo (hex)
```

## Phân cấp module

```
top
├── riscv (core)
│   ├── fetch_stage
│   ├── controller ── main_decoder, alu_decoder
│   ├── decode_stage ── regfile, extend
│   ├── execute_stage ── alu, branch_unit, mux2/mux3, adder
│   ├── memory_stage
│   ├── writeback_stage ── mux3
│   └── hazard_unit
├── imem
└── dmem
```

## Bắt đầu nhanh (sau khi đã cài công cụ)

```bash
# Lint bằng Verilator
make -C sim lint

# Biên dịch + chạy chương trình demo bằng Icarus Verilog
make -C sim run
```

## Tình trạng

- [x] RTL cho cả 5 tầng + điều khiển + hazard unit
- [x] Hỗ trợ toàn bộ tập lệnh RV32I (xem `docs/instruction_set.md`)
- [x] Cấu trúc gọn gàng cho ngoại vi / verify / layout
- [x] Unit test cho từng khối (7 khối, đều pass) — `make -C sim units`
- [x] Integration test pass (riscvtest: ghi 25 vào địa chỉ 100) — xem `docs/simulation.md`
- [ ] Verify đầy đủ (riscv-tests / arch-test)
- [ ] Synthesis & layout (`synth/` mới là placeholder)

Xem [`docs/architecture.md`](docs/architecture.md) cho vi kiến trúc và
[`docs/simulation.md`](docs/simulation.md) cho cách chạy mô phỏng/waveform.
