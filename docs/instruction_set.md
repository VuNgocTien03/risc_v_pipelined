# Tập lệnh được hỗ trợ (RV32I)

Core hiện thực **toàn bộ tập lệnh số nguyên cơ bản RV32I** liệt kê trong
*Digital Design and Computer Architecture, RISC-V Edition* (Harris & Harris),
Chương 7 và Phụ lục B.

Tài liệu này liệt kê **đầy đủ từng lệnh** kèm:
- mã hóa (`opcode`, `funct3`, `funct7`),
- ngữ nghĩa thực thi,
- cấu hình điều khiển mà `main_decoder.v` / `alu_decoder.v` sinh ra.

Ký hiệu: `rd` đích, `rs1`/`rs2` nguồn, `imm` số tức thời (đã mở rộng dấu),
`M[..]` bộ nhớ dữ liệu, `PC` con trỏ lệnh. Toán tử so sánh `<ₛ` = signed,
`<ᵤ` = unsigned.

---

## 1. Định dạng lệnh (6 kiểu)

| Kiểu | Trường | Dùng cho |
|------|--------|----------|
| **R** | funct7 · rs2 · rs1 · funct3 · rd · op | lệnh thanh ghi–thanh ghi |
| **I** | imm[11:0] · rs1 · funct3 · rd · op | ALU tức thời, load, `jalr` |
| **S** | imm[11:5] · rs2 · rs1 · funct3 · imm[4:0] · op | store |
| **B** | imm[12·10:5] · rs2 · rs1 · funct3 · imm[4:1·11] · op | rẽ nhánh |
| **U** | imm[31:12] · rd · op | `lui`, `auipc` |
| **J** | imm[20·10:1·11·19:12] · rd · op | `jal` |

Bộ mở rộng số tức thời (`extend.v`) chọn định dạng qua `ImmSrc`:
`000`=I, `001`=S, `010`=B, `011`=J, `100`=U.

---

## 2. R-type — `op = 0110011` (ALUOp = 10, ALUSrc = 0, ImmSrc = –)

Thực hiện `rd = rs1 (op) rs2`. `funct3` + `funct7[5]` chọn phép toán.

| Lệnh | funct3 | funct7 | Phép toán | ALUControl |
|------|--------|--------|-----------|------------|
| `add`  | 000 | 0000000 | rd = rs1 + rs2 | 0000 |
| `sub`  | 000 | 0100000 | rd = rs1 − rs2 | 0001 |
| `sll`  | 001 | 0000000 | rd = rs1 << rs2[4:0] | 0101 |
| `slt`  | 010 | 0000000 | rd = (rs1 <ₛ rs2) ? 1 : 0 | 1000 |
| `sltu` | 011 | 0000000 | rd = (rs1 <ᵤ rs2) ? 1 : 0 | 1001 |
| `xor`  | 100 | 0000000 | rd = rs1 ^ rs2 | 0100 |
| `srl`  | 101 | 0000000 | rd = rs1 >> rs2[4:0] (logic) | 0110 |
| `sra`  | 101 | 0100000 | rd = rs1 >>> rs2[4:0] (số học) | 0111 |
| `or`   | 110 | 0000000 | rd = rs1 \| rs2 | 0011 |
| `and`  | 111 | 0000000 | rd = rs1 & rs2 | 0010 |

---

## 3. I-type ALU — `op = 0010011` (ALUOp = 10, ALUSrc = 1, ImmSrc = I)

Thực hiện `rd = rs1 (op) imm`. Cùng `funct3` như R-type.

| Lệnh | funct3 | funct7 | Phép toán | ALUControl |
|------|--------|--------|-----------|------------|
| `addi`  | 000 | – | rd = rs1 + imm | 0000 |
| `slti`  | 010 | – | rd = (rs1 <ₛ imm) ? 1 : 0 | 1000 |
| `sltiu` | 011 | – | rd = (rs1 <ᵤ imm) ? 1 : 0 | 1001 |
| `xori`  | 100 | – | rd = rs1 ^ imm | 0100 |
| `ori`   | 110 | – | rd = rs1 \| imm | 0011 |
| `andi`  | 111 | – | rd = rs1 & imm | 0010 |
| `slli`  | 001 | 0000000 | rd = rs1 << shamt | 0101 |
| `srli`  | 101 | 0000000 | rd = rs1 >> shamt (logic) | 0110 |
| `srai`  | 101 | 0100000 | rd = rs1 >>> shamt (số học) | 0111 |

> `shamt` = imm[4:0]. Với lệnh dịch, `funct7[5]` (= imm[10]) phân biệt
> `srai` với `srli`.

---

## 4. Load — `op = 0000011` (ALUSrc = 1, ResultSrc = 01 (bộ nhớ), ImmSrc = I)

Địa chỉ = `rs1 + imm`. Việc chọn & mở rộng dưới-word thực hiện ở tầng Memory.

| Lệnh | funct3 | Phép toán |
|------|--------|-----------|
| `lb`  | 000 | rd = SignExt( M[addr][7:0] ) |
| `lh`  | 001 | rd = SignExt( M[addr][15:0] ) |
| `lw`  | 010 | rd = M[addr][31:0] |
| `lbu` | 100 | rd = ZeroExt( M[addr][7:0] ) |
| `lhu` | 101 | rd = ZeroExt( M[addr][15:0] ) |

---

## 5. Store — `op = 0100011` (ALUSrc = 1, MemWrite = 1, ImmSrc = S)

Địa chỉ = `rs1 + imm`. Byte strobe sinh ở tầng Memory từ `funct3` và `addr[1:0]`.

| Lệnh | funct3 | Phép toán |
|------|--------|-----------|
| `sb` | 000 | M[addr][7:0]  = rs2[7:0] |
| `sh` | 001 | M[addr][15:0] = rs2[15:0] |
| `sw` | 010 | M[addr][31:0] = rs2 |

---

## 6. Branch — `op = 1100011` (Branch = 1, ImmSrc = B)

Đích = `PC + imm`. Điều kiện được đánh giá trong `branch_unit.v`.

| Lệnh | funct3 | Rẽ nhánh khi |
|------|--------|--------------|
| `beq`  | 000 | rs1 == rs2 |
| `bne`  | 001 | rs1 != rs2 |
| `blt`  | 100 | rs1 <ₛ rs2 (signed) |
| `bge`  | 101 | rs1 ≥ₛ rs2 (signed) |
| `bltu` | 110 | rs1 <ᵤ rs2 (unsigned) |
| `bgeu` | 111 | rs1 ≥ᵤ rs2 (unsigned) |

---

## 7. Jump

| Lệnh | op | funct3 | ImmSrc | Phép toán |
|------|----|--------|--------|-----------|
| `jal`  | 1101111 | – | J | rd = PC+4 ; PC = PC + imm |
| `jalr` | 1100111 | 000 | I | rd = PC+4 ; PC = (rs1 + imm) & ~1 |

`ResultSrc = 10` để ghi `PC+4` vào `rd`.

---

## 8. Upper-immediate

| Lệnh | op | Phép toán | ExecSrc |
|------|----|-----------|---------|
| `lui`   | 0110111 | rd = imm (imm[31:12] << 12) | 01 |
| `auipc` | 0010111 | rd = PC + imm | 10 |

---

## 9. Bảng tổng hợp opcode

| op (7 bit) | Kiểu | Nhóm lệnh |
|------------|------|-----------|
| `0110011` | R | add/sub/sll/slt/sltu/xor/srl/sra/or/and |
| `0010011` | I | addi/slti/sltiu/xori/ori/andi/slli/srli/srai |
| `0000011` | I | lb/lh/lw/lbu/lhu |
| `0100011` | S | sb/sh/sw |
| `1100011` | B | beq/bne/blt/bge/bltu/bgeu |
| `1101111` | J | jal |
| `1100111` | I | jalr |
| `0110111` | U | lui |
| `0010111` | U | auipc |

→ **37 lệnh RV32I** (40 nếu tính cả `fence`/`ecall`/`ebreak` ở mục dưới).

---

## 10. Lệnh hệ thống / đồng bộ (chưa hiện thực)

Sách liệt kê các lệnh sau trong RV32I nhưng **không** hiện thực ở vi xử lý đơn
giản của Chương 7 (cần CSR, ngắt, hệ điều hành):

| Lệnh | op | Ý nghĩa |
|------|----|---------|
| `fence`  | 0001111 | đồng bộ truy cập bộ nhớ/IO |
| `ecall`  | 1110011 | gọi môi trường (system call) |
| `ebreak` | 1110011 | breakpoint cho trình gỡ lỗi |

Cùng với phần mở rộng (CSR `csrrw/csrrs/...`, bộ mở rộng **M** `mul/div/...`),
các opcode này nằm ngoài phạm vi RV32I cơ bản của sách. Cấu hình **mặc định**
của `main_decoder.v` khiến mọi opcode không được hỗ trợ hành xử như một **NOP**
(không ghi thanh ghi, không ghi bộ nhớ), nên CPU không treo khi gặp chúng.
