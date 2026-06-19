# Hướng dẫn mô phỏng & xem waveform

Tài liệu này hướng dẫn chạy testbench `tb/tb_top.v` và mở file sóng để quan sát
hoạt động của pipeline.

> **Luôn chạy từ thư mục gốc của dự án** (nơi có thư mục `rtl/`, `tb/`, `sim/`).
> Testbench dùng đường dẫn tương đối `test/program.mem` và `sim/top.vcd`.

---

## 1. Công cụ cần cài

| Công cụ | Vai trò | Cài trên Debian/Ubuntu |
|---------|---------|------------------------|
| Icarus Verilog (`iverilog`, `vvp`) | biên dịch & chạy mô phỏng | `sudo apt install iverilog` |
| GTKWave (`gtkwave`) | xem waveform `.vcd` | `sudo apt install gtkwave` |
| Verilator (`verilator`) | lint kiểm tra cú pháp (tùy chọn) | `sudo apt install verilator` |

---

## 2. Chạy testbench

### Cách 1 — dùng Makefile (khuyến nghị)

```bash
make -C sim run        # integration test (chạy chương trình + tự kiểm tra)
make -C sim units      # unit test từng khối
make -C sim all-tests  # chạy cả unit test lẫn integration test
make -C sim lint       # lint bằng Verilator (tùy chọn)
make -C sim clean      # xóa file sinh ra
```

### Cách 2 — gõ lệnh thủ công (từ thư mục gốc)

```bash
iverilog -g2012 -o sim/top.vvp -f rtl/rtl.f tb/tb_top.v
vvp sim/top.vvp
```

### Kết quả mong đợi

```
[190000] STORE  mem[96] <= 7  (0x00000007)
[270000] STORE  mem[100] <= 25  (0x00000019)

  ====================================
    ✓ MO PHONG THANH CONG  (mem[100] = 25)
  ====================================
```

Testbench chạy chương trình `test/program.mem` (bài test riscvtest của
Harris & Harris). Đây là phép kiểm tra toàn diện: chương trình dùng đủ loại
lệnh và các phụ thuộc dữ liệu liên tiếp nên **kích hoạt cả forwarding, load-use
stall và flush khi nhảy**. Tiêu chí thành công là ghi giá trị `25` vào địa chỉ
bộ nhớ `100` (store `7` vào địa chỉ `96` là bước trung gian hợp lệ).

> **Cảnh báo vô hại:** dòng `WARNING: ... Not enough words in the file for the
> requested range [0:1023]` chỉ báo rằng bộ nhớ lệnh (1024 word) lớn hơn chương
> trình (20 lệnh) — không ảnh hưởng kết quả.

---

---

## 2b. Unit test từng khối

Ngoài integration test (chạy cả CPU), mỗi khối có logic đáng kể đều có một
testbench riêng tự kiểm tra trong `tb/unit/`:

| Testbench | Khối được test | Nội dung kiểm tra |
|-----------|----------------|-------------------|
| `alu_tb.v`          | `alu`          | 10 phép toán + cờ zero |
| `regfile_tb.v`      | `regfile`      | ghi/đọc, x0=0, đọc 2 cổng |
| `extend_tb.v`       | `extend`       | 5 định dạng immediate I/S/B/J/U |
| `branch_unit_tb.v`  | `branch_unit`  | 6 điều kiện rẽ nhánh |
| `alu_decoder_tb.v`  | `alu_decoder`  | ánh xạ ALUOp/funct → ALUControl |
| `controller_tb.v`   | `controller`   | opcode → tín hiệu điều khiển |
| `hazard_unit_tb.v`  | `hazard_unit`  | forwarding / stall / flush |

Chạy tất cả:

```bash
make -C sim units      # hoặc: bash sim/run_units.sh
```

Mỗi testbench in `=== <tên>_tb: ALL TESTS PASSED ===` khi đạt, kèm danh sách
từng phép kiểm tra. Script trả về mã thoát khác 0 nếu có khối nào fail (tiện cho
CI).

---

## 3. Xem waveform

Mỗi lần chạy sẽ tạo `sim/top.vcd`. Mở bằng GTKWave:

```bash
make -C sim wave        # hoặc: gtkwave sim/top.vcd
```

Trong GTKWave: chọn instance ở khung trái (ví dụ `tb_top → dut → core`), kéo các
tín hiệu cần xem vào khung sóng. Một số tín hiệu hữu ích để theo dõi pipeline:

| Tín hiệu (trong `dut.core`) | Ý nghĩa |
|-----------------------------|---------|
| `clk`, `reset`             | xung nhịp và reset |
| `u_fetch.PCF`              | địa chỉ lệnh đang nạp (PC) |
| `u_fetch.InstrD`           | lệnh ở tầng Decode |
| `u_execute.ALUResultM`     | kết quả ALU/Exec đi xuống MEM |
| `u_hazard.ForwardAE`, `ForwardBE` | điều khiển forwarding |
| `u_hazard.StallF`, `FlushE`, `PCSrcE` | stall / flush / rẽ hướng |
| `MemAddrM`, `MemWriteDataM`, `MemWriteEnM` | giao tiếp bộ nhớ dữ liệu |

> Mẹo: dùng định dạng hiển thị **hex** hoặc **decimal** cho các bus 32-bit
> (chuột phải lên tín hiệu → Data Format).

---

## 4. Chạy chương trình của riêng bạn

1. Dịch (assemble) chương trình RISC-V của bạn ra mã máy hex (mỗi dòng một word
   32-bit, định dạng hex — xem `test/program.mem` làm mẫu, và `test/riscvtest.s`
   để xem cách chú thích assembly tương ứng).
2. Thay nội dung `test/program.mem`, hoặc trỏ tới file khác qua tham số:
   ```verilog
   top #(.IMEM_FILE("test/chuong_trinh_cua_ban.mem")) dut ( ... );
   ```
3. Cập nhật logic kiểm tra trong `tb/tb_top.v` cho phù hợp tiêu chí của bạn
   (địa chỉ/giá trị store mong đợi), rồi chạy lại `make -C sim run`.

---

## 5. Lint (tùy chọn)

```bash
make -C sim lint
```

Verilator có thể báo vài **cảnh báo vô hại theo thiết kế**: bộ nhớ định địa chỉ
theo word nên bỏ qua các bit địa chỉ thấp/cao; `ResultSrcE[1]`, `InstrD[6:0]` và
cờ `zero` của ALU không được dùng tại những điểm đó. Đây không phải lỗi.
