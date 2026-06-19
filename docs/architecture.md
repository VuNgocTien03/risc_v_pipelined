# RISC-V Pipelined — Kiến trúc

Bộ xử lý RISC-V (RV32I) pipelined 5 tầng, thực thi tuần tự (in-order), bám theo
Chương 7 ("Microarchitecture") của *Digital Design and Computer Architecture,
RISC-V Edition* (Harris & Harris). Vi kiến trúc tương ứng với datapath pipelined
trong sách (Hình 7.47–7.58) và được mở rộng để hỗ trợ **toàn bộ tập lệnh số
nguyên cơ bản RV32I**.

---

## 1. Tổng quan pipeline

```
  IF              ID              EX               MEM             WB
+-------+      +--------+      +---------+      +---------+      +--------+
| Fetch | -->  | Decode | -->  | Execute | -->  | Memory  | -->  | Write- |
|       |      |        |      |         |      |         |      | back   |
+-------+      +--------+      +---------+      +---------+      +--------+
   |  IF/ID         | ID/EX        |  EX/MEM        |  MEM/WB        |
  thanh ghi      thanh ghi      thanh ghi        thanh ghi
```

Mỗi tầng là một module Verilog trong `rtl/stages/`. Các thanh ghi pipeline nằm
ở *đầu ra* của mỗi tầng (nên `fetch_stage` chứa thanh ghi IF/ID, `decode_stage`
chứa ID/EX, v.v.). Quy ước hậu tố trên tên tín hiệu:
`...F` = Fetch, `...D` = Decode, `...E` = Execute, `...M` = Memory, `...W` = Writeback.

| Tầng | Module | Nhiệm vụ |
|------|--------|----------|
| 1 IF  | `fetch_stage.v`     | Thanh ghi PC, PC+4, mux chọn PC kế tiếp, thanh ghi IF/ID |
| 2 ID  | `decode_stage.v`    | Đọc register file, mở rộng immediate, giải mã điều khiển, thanh ghi ID/EX |
| 3 EX  | `execute_stage.v`   | Các mux forwarding, ALU, quyết định rẽ nhánh, tính địa chỉ đích, thanh ghi EX/MEM |
| 4 MEM | `memory_stage.v`    | Truy cập bộ nhớ dữ liệu, căn chỉnh load/store, thanh ghi MEM/WB |
| 5 WB  | `writeback_stage.v` | Mux chọn kết quả ghi về register file |

Các khối hỗ trợ: `controller.v` (`main_decoder` + `alu_decoder`),
`hazard_unit.v`, và `riscv.v` đóng vai trò kết nối tất cả lại với nhau.

---

## 2. Tín hiệu điều khiển

Được sinh ra ở tầng Decode bởi `controller`, sau đó được đẩy theo pipeline
xuống tầng nào cần dùng.

| Tín hiệu | Ý nghĩa |
|----------|---------|
| `RegWrite` | ghi vào register file (WB) |
| `ImmSrc[2:0]` | định dạng immediate: 000 I, 001 S, 010 B, 011 J, 100 U |
| `ALUSrc` | toán hạng B của ALU = immediate (1) hoặc rs2 (0) |
| `MemWrite` | ghi bộ nhớ dữ liệu (MEM) |
| `ResultSrc[1:0]` | kết quả ghi về (WB): 00 ALU/Exec, 01 bộ nhớ, 10 PC+4 |
| `Branch` | lệnh rẽ nhánh có điều kiện |
| `ALUControl[3:0]` | phép toán ALU (xem §3) |
| `Jump` | lệnh nhảy không điều kiện (jal/jalr) |
| `Jalr` | đích nhảy = rs1+imm (nếu không thì PC+imm) |
| `ExecSrc[1:0]` | kết quả tầng EX: 00 ALU, 01 immediate (lui), 10 PC+imm (auipc) |

### Xử lý lui / auipc / jalr
- **lui**: `ExecSrc=01` đưa thẳng U-immediate ra làm kết quả.
- **auipc**: `ExecSrc=10` đưa `PC+imm` (đầu ra bộ cộng địa chỉ nhánh) ra làm kết quả.
- **jalr**: ALU tính `rs1+imm`; giá trị này trở thành đích nhảy
  (`PCTargetE`, đã xóa bit 0), còn `PC+4` được ghi về làm địa chỉ trả về.

---

## 3. Các phép toán ALU (`ALUControl`)

| Mã | Phép | Mã | Phép |
|----|------|----|------|
| 0000 | add | 0101 | sll |
| 0001 | sub | 0110 | srl |
| 0010 | and | 0111 | sra |
| 0011 | or  | 1000 | slt |
| 0100 | xor | 1001 | sltu |

So sánh rẽ nhánh (beq/bne/blt/bge/bltu/bgeu) được đánh giá trong
`branch_unit.v` trực tiếp từ các toán hạng thanh ghi đã forwarding và `funct3`.

---

## 4. Hazard (`hazard_unit.v`)

**Hazard dữ liệu — forwarding về tầng EX:**
- `ForwardAE/BE = 10` → forward kết quả ALU từ thanh ghi EX/MEM (tầng MEM).
- `ForwardAE/BE = 01` → forward kết quả từ tầng WB.
- `= 00` → dùng giá trị đọc từ register file.

**Hazard load-use — chèn 1 chu kỳ stall:** khi một lệnh load đang ở tầng EX
(`ResultSrcE[0]=1`) có thanh ghi đích bị lệnh ở tầng Decode đọc,
`StallF`/`StallD` giữ tầng Fetch và Decode, còn `FlushE` chèn một bong bóng (bubble).

**Hazard điều khiển — flush khi rẽ hướng:** rẽ nhánh được chấp nhận hoặc bất kỳ
lệnh nhảy nào sẽ kích `PCSrcE`, làm flush hai lệnh đã nạp sai
(`FlushD`, `FlushE`). Rẽ nhánh được giải quyết ở tầng EX (phạt 2 chu kỳ).

**Căn chỉnh ghi/đọc register file:** register file được ghi ở **sườn xuống**
của clock, nhờ đó một lần Writeback trong nửa đầu chu kỳ sẽ được lệnh Decode
đọc thấy ở nửa sau (đúng cách sách trình bày). Các phụ thuộc gần hơn được xử lý
bằng forwarding.

---

## 5. Giao tiếp bộ nhớ

Bộ nhớ lệnh và bộ nhớ dữ liệu đều nằm **ngoài** core (`rtl/memory/`, được khởi
tạo trong `rtl/soc/top.v`) để sau này có thể ánh xạ (memory-map) các ngoại vi.

- `imem`: ROM định địa chỉ theo word, khởi tạo bằng `$readmemh`.
- `dmem`: RAM định địa chỉ theo word, có byte-enable. Tầng Memory sinh ra các
  tín hiệu byte strobe và dữ liệu đã dịch cho `sb/sh/sw`, đồng thời mở rộng dấu/
  mở rộng 0 cho các lệnh load `lb/lh/lw/lbu/lhu`.

Để thêm ngoại vi: chèn một bộ giải mã địa chỉ trong `top.v` để định tuyến
`MemAddrM` tới `dmem` hoặc tới thanh ghi của ngoại vi, rồi mux `ReadDataM` trả
về theo vùng địa chỉ đã giải mã.

---

## 6. Những điểm đơn giản hóa / việc cần làm tiếp

- Chưa có CSR, `ecall`/`ebreak`, `fence`, hay ngắt (interrupt).
- Chưa có phần mở rộng M (mul/div) — `alu_decoder` và `ExecSrc` rất dễ mở rộng.
- Truy cập lệch (misaligned) chưa được bắt lỗi (chỉ có logic căn chỉnh).
- Bộ nhớ dạng behavioral chỉ là mô hình mô phỏng; cần thay bằng macro trước khi layout.
- Chưa được verify — xem `tb/` và `sim/` để biết phần khung (scaffold).
