# Chạy OpenLane2 cho hệ thống RISC-V

Tài liệu này ghi lại cấu hình OpenLane2, các lỗi gặp phải khi đưa toàn bộ
`top` (core + imem + dmem) qua flow và cách khắc phục.

## File cấu hình

Có hai config:

- `json/config.json` — toàn SoC `top` (core + imem + dmem). **Lưu ý:** với bộ
  nhớ behavioral rỗng, netlist bị tối ưu thành rỗng (xem lỗi #5). Chỉ hữu ích
  để chạy thử flow, không cho ra chip có ý nghĩa.
- `json/config_core.json` — **hardening riêng core `riscv`** (khuyến nghị), bộ
  nhớ là I/O ngoài. Cho ra layout có ý nghĩa.

```bash
# chạy từ thư mục gốc project
openlane --design-dir . json/config_core.json --run-tag riscv_core   # core (khuyến nghị)
openlane --design-dir . json/config.json      --run-tag riscv        # toàn SoC (degenerate)
```

Các trường chính:

| Trường | Giá trị | Ý nghĩa |
|--------|---------|---------|
| `DESIGN_NAME` | `top` | module top-level (SoC: core + memory) |
| `VERILOG_FILES` | danh sách `dir::../rtl/...` | liệt kê đầy đủ 20 file RTL, thứ tự bottom-up |
| `CLOCK_PORT` | `clk` | cổng clock |
| `CLOCK_PERIOD` | `20` ns | 50 MHz, đặt rộng để dễ đóng timing |
| `VERILOG_DEFINES` | `["SYNTHESIS"]` | bật guard bỏ `$readmemh` khi tổng hợp |

---

## Các lỗi đã gặp & cách khắc phục

### 1. `PermissionError: ... is not located any path readable to OpenLane`

**Triệu chứng**

```
PermissionError: '.../json/../rtl/**/*.v' is not located any path
readable to OpenLane
```

**Nguyên nhân** — OpenLane2 mặc định lấy *design directory* = thư mục chứa
file config (`json/`), và chỉ cho phép đọc file nằm trong đó. RTL ở `../rtl`
nằm ngoài nên bị chặn.

**Khắc phục** — chỉ định design-dir là gốc project khi chạy:

```bash
openlane --design-dir . json/config.json --run-tag riscv
```

Khi đó `rtl/` nằm trong vùng đọc được; `dir::../rtl/...` (resolve tương đối
với file config) vẫn trỏ đúng tới RTL.

> Cách thay thế: đặt `config.json` ngay tại gốc project và đổi đường dẫn thành
> `dir::rtl/...`, khi đó không cần flag `--design-dir`.

---

### 2. `Can not open file 'program.mem' for $readmemh`

**Triệu chứng** (bước *Generate JSON Header* / Yosys)

```
rtl/memory/imem.v:18: ERROR: Can not open file `program.mem` for $readmemh.
```

**Nguyên nhân** — `imem.v` nạp ROM bằng `$readmemh(MEM_FILE, RAM)` với đường
dẫn tương đối. Yosys chạy trong thư mục riêng của từng step nên không tìm thấy
`program.mem`. Việc nạp nội dung bộ nhớ từ file vốn cũng không có ý nghĩa khi
tổng hợp ra phần cứng.

**Khắc phục** — bọc `$readmemh` để chỉ dùng cho mô phỏng, định nghĩa macro
`SYNTHESIS` khi chạy synth.

`rtl/memory/imem.v`:

```verilog
`ifndef SYNTHESIS
    initial begin
        $readmemh(MEM_FILE, RAM);
    end
`endif
```

`json/config.json`:

```json
"VERILOG_DEFINES": ["SYNTHESIS"],
```

Mô phỏng (icarus/verilator chạy testbench) **không** định nghĩa `SYNTHESIS`
nên vẫn nạp `program.mem` như cũ — không ảnh hưởng tới flow verify.

---

### 3. `ERROR: Multiple edge sensitive events found for this signal!`

**Triệu chứng** (bước Yosys `PROC_DFF`)

```
Creating register for signal `\execute_stage.\ResultSrcM' ...
ERROR: Multiple edge sensitive events found for this signal!
```

> Lưu ý: thông báo trỏ vào `execute_stage.ResultSrcM` nhưng đó **không** phải
> nơi gây lỗi — Yosys báo nhầm tín hiệu. Thủ phạm thật là các block khác.

**Nguyên nhân** — pipeline register dùng async reset kết hợp flush kiểu:

```verilog
always @(posedge clk or posedge reset) begin
    if (reset || FlushE) begin   // <-- vấn đề
        ...
    end else ...
end
```

Pass `proc_arst` của Yosys chỉ nhận ra async reset khi nhánh điều kiện
top-level **đúng bằng** tín hiệu reset (`if (reset)`). Khi điều kiện là
`reset || FlushE`, nó không tách được reset bất đồng bộ, để lại đồng thời cả
`posedge clk` lẫn `posedge reset` → "nhiều sự kiện cạnh" cho cùng một tín hiệu.

Hai block mắc lỗi:
- `rtl/stages/decode_stage.v` — ID/EX register (`reset || FlushE`)
- `rtl/stages/fetch_stage.v` — IF/ID register (`reset || FlushD`)

(`fetch_stage` PC register, `execute_stage`, `memory_stage` dùng `if (reset)`
thuần nên không lỗi.)

**Khắc phục** — giữ `if (reset)` là nhánh top-level duy nhất, đưa flush thành
nhánh đồng bộ `else if`:

```verilog
always @(posedge clk or posedge reset) begin
    if (reset) begin
        // giá trị reset (NOP)
    end else if (FlushE) begin   // flush đồng bộ -> chèn NOP
        // cùng giá trị NOP
    end else begin
        // nạp bình thường
    end
end
```

Hành vi không đổi (reset và flush đều ra NOP, flush ưu tiên hơn stall), nhưng
Yosys suy ra đúng `$adff` (FF có async reset). Kết quả sau khi sửa: 36 `$adff`,
`Number of processes: 0`, flatten sạch.

---

### 4. `[PPL-0024] Number of IO pins (67) exceeds maximum number of available positions (52)`

**Triệu chứng** (bước *I/O Placement* — OpenROAD)

```
[PPL-0024] Number of IO pins (67) exceeds maximum number of available
positions (52). Increase the die perimeter from 171.20um to 227.80um.
```

**Nguyên nhân** — `top` có 67 chân (`clk` + `reset` + `MemAddrM[32]` +
`MemWriteDataM[32]` + `MemWriteEnM`). Vì phần lớn bộ nhớ behavioral bị tối ưu
mất nên logic còn lại rất nhỏ; sizing theo utilization (`FP_CORE_UTIL`) cho ra
die chỉ ~171µm, không đủ chu vi để xếp 67 chân (chỉ chứa được 52). Đây là ràng
buộc **hình học theo số chân**, độc lập với diện tích logic.

**Khắc phục** — đặt die area tuyệt đối đủ lớn thay cho sizing tương đối:

`json/config.json`:

```json
"FP_SIZING": "absolute",
"DIE_AREA": [0, 0, 280, 280],
"CORE_AREA": [10, 10, 270, 270],
```

Die 280µm → chu vi ~1120µm, thừa chỗ cho 67 chân (với khoảng cách tối thiểu
3µm chỉ cần ~201µm). Cách dùng die tuyệt đối ổn định hơn vì số chân cố định,
không bị dao động theo diện tích logic.

> Cách thay thế: giữ `FP_SIZING: relative` nhưng giảm `FP_CORE_UTIL` (vd xuống
> ~15–20) để die nở ra. Kém ổn định hơn vì phụ thuộc diện tích logic.

---

### 5. `2 critical disconnected pins found` (clk, reset) — netlist rỗng

**Triệu chứng** (bước *Disconnected Pins Checker*)

```
Found 2 disconnected pin(s), of which 2 are critical.   ->  clk, reset
[OpenROAD.CTS] [CTS-0041] Net "clk" has 0 sinks. Skipping...
[OpenROAD.CTS] [CTS-0083] No clock nets have been found.
```

Kiểm tra report synthesis (`.../30-yosys-synthesis/reports/stat.rpt`):

```
Number of cells: 65
  sky130_fd_sc_hd__conb_1   65      <- toàn cell tie hằng số, 0 flip-flop
```

**Nguyên nhân** — khi hardening **toàn SoC `top`**, output duy nhất là
`MemAddrM`/`MemWriteDataM`/`MemWriteEnM`. Vì `imem` đã bỏ `$readmemh` (lỗi #2)
và `dmem` cũng rỗng, Yosys coi giá trị đọc từ bộ nhớ là undefined → lan truyền
hằng số → **xóa sạch PC register và toàn bộ pipeline**. Kết quả là netlist rỗng
(chỉ còn tie cell), nên `clk`/`reset` không còn sink → disconnected.

Đây là hệ quả tất yếu của việc tổng hợp SoC với bộ nhớ behavioral rỗng: không
có nội dung lệnh thì toàn bộ datapath bị tối ưu mất.

**Khắc phục** — hardening **riêng core `riscv`** thay vì cả SoC. Core có
`clk`/`reset` điều khiển FF thật, datapath thật, và bộ nhớ là các cổng I/O bên
ngoài (`InstrF`, `PCF`, `MemAddrM`, `ReadDataM`, ...) — đúng theo kiến trúc dự
án (memory nằm ngoài core).

Dùng config riêng `json/config_core.json`:

```json
"DESIGN_NAME": "riscv",
"VERILOG_FILES": [ ... 17 file RTL, KHÔNG gồm imem/dmem/top ... ],
"FP_SIZING": "absolute",
"DIE_AREA": [0, 0, 400, 400],
"CORE_AREA": [15, 15, 385, 385]
```

```bash
openlane --design-dir . json/config_core.json --run-tag riscv_core
```

Kết quả synthesis core: ~7000 cell, **1557 flip-flop** (regfile 1024 FF +
pipeline registers + PC), 0 memory, 167 chân — logic thật, không bị tối ưu rỗng.
Die 400µm đủ rộng cho cả logic lẫn 167 chân.

---

## Vấn đề còn lại: bộ nhớ behavioral (chỉ liên quan config toàn SoC)

Sau khi qua được 3 lỗi trên, hệ thống **tổng hợp được** nhưng `imem`/`dmem` là
RAM/ROM behavioral:

- `imem` 4 KiB, `dmem` 16 KiB, regfile 32×32 → tổng ~164,864 bit nhớ.
- Bỏ init xong, chúng được suy ra thành memory/flip-flop bằng standard cell:
  `dmem` ~ 131,072 FF → khối logic khổng lồ, floorplan/placement rất nặng hoặc
  fail.

**Hướng đi đúng cho layout thật:**
1. Hardening **riêng core `riscv`** (`DESIGN_NAME = riscv`, không gồm memory),
   đặt bộ nhớ ngoài; hoặc
2. Thay `imem`/`dmem` bằng **SRAM macro** (OpenRAM / sky130 sram) và đưa vào
   flow dưới dạng macro.

Config hiện tại đủ để chạy thử end-to-end với bộ nhớ nhỏ, nhưng chưa phù hợp
để ra GDS chất lượng cho bộ nhớ lớn.

---

## Lỗi: CheckAntennas FAIL (Pin violations: 25, Net violations: 21)

Sau detail routing, bước `OpenROAD.CheckAntennas` báo fail. Bước repair antenna
mặc định (chèn diode + reroute trong global routing) chạy nhưng **không đủ**: vẫn
còn ~21 net / 25 pin vi phạm, phần lớn trên **met3** và tại các **pin** (dây truy
cập pin dài, nhiều bus 32-bit).

**Cách sửa** — thêm vào `json/config_core.json` để chèn diode chủ động và tăng nỗ
lực sửa antenna trong global routing:

```json
"RUN_HEURISTIC_DIODE_INSERTION": true,  // chèn diode theo heuristic trước route
"HEURISTIC_ANTENNA_THRESHOLD": 90,      // ngưỡng chiều dài dây kích hoạt diode
"DIODE_ON_PORTS": "in",                 // chèn diode ngay tại input port (sửa vi phạm pin)
"GRT_REPAIR_ANTENNAS": true,            // bật repair antenna trong global routing
"GRT_ANTENNA_ITERS": 10,                // tăng số vòng lặp sửa (mặc định 3)
"GRT_ANTENNA_MARGIN": 15                // biên an toàn (mặc định 10)
```

Nếu vẫn còn vài vi phạm nhỏ: nới rộng `DIODE_ON_PORTS` thành `"both"`, hoặc giảm
mật độ placement (`PL_TARGET_DENSITY_PCT` thấp hơn) để router có chỗ né dây dài.

---

## Lỗi: CheckAntennas còn 1 vi phạm sót (~1.1×) — vét nốt

Sau khi áp các biến diode/antenna ở trên, số vi phạm giảm còn **1 net / 1 pin**,
nhưng net này nhảy lung tung giữa các lần chạy (`_00018_`, `InstrD[20]`,
`InstrD[21]`…) và luôn ở mức rất sát ngưỡng (P/R ≈ 1.1× trên met2/met3).

**Cách vét nốt** — chèn diode mạnh tay hơn:

```json
"HEURISTIC_ANTENNA_THRESHOLD": 40,   // hạ tiếp ngưỡng → diode cho cả dây ngắn
"DIODE_ON_PORTS": "both"             // chèn diode ở cả input lẫn output port
```

Lưu ý: một vi phạm đơn lẻ ở mức ~1.1× về cơ bản **chấp nhận được** với flow học
tập (chỉ vượt biên an toàn rất nhỏ, không phải lỗi vật lý nghiêm trọng). Nếu vẫn
muốn 0 vi phạm tuyệt đối mà cứ "đuổi bắt" mãi, có thể chèn diode thủ công cạnh
chân đích hoặc tăng `GRT_ANTENNA_MARGIN` cao hơn nữa.

---

## Lỗi: CheckAntennas còn 3 vi phạm met1/met3 — diệt sạch về 0 (run 2026-06-11)

Sau khi áp diode mạnh tay (threshold 40, `DIODE_ON_PORTS both`, iters 15, margin
20), `OpenROAD.CheckAntennas` (bước **46-openroad-checkantennas-1**, lần check
*sau* repair — không phải bước 39) vẫn còn **3 net / 3 pin**, phần lớn trên
**met1** ngay tại chân input gate (`/A1`), P/R cao nhất ~1.63×.

### Hướng SAI đã thử — hạ density

Hạ `PL_TARGET_DENSITY_PCT` xuống 45 để "cho router chỗ né dây dài" → **phản tác
dụng**:
- 45% bất khả thi với die 450 (cells đã chiếm ~50% util) → global placement chết
  `GPL-0302 Use a higher -density`. Phải nới `DIE_AREA` lên 500–520 mới chạy được.
- Nhưng density thấp + die to → cells **giãn xa nhau → dây dài hơn → antenna to
  hơn**. Kết quả gom 3 vi phạm nhẹ (max 1.63×) thành **1 vi phạm nặng 2.05×**.

→ Giảm density **không phải** hướng đúng cho antenna met1.

### Cách sửa ĐÚNG — ép router bỏ met1

Trả `DIE_AREA` về `[0,0,450,450]`, bỏ override density, và thêm:

```json
"GRT_ANTENNA_MARGIN": 30,
"GRT_LAYER_ADJUSTMENTS": "0.5,0,0,0,0"   // giảm 50% tài nguyên met1
```

`GRT_LAYER_ADJUSTMENTS` (5 giá trị cho met1..met5) hạ capacity met1 → router đẩy
các đoạn dây dài lên **met2/met3**, cắt đứt antenna met1 tại chân gate. Kết hợp
margin 30. Kết quả: **0 net / 0 pin**, flow complete, xuất `final/gds/riscv.gds`.

Còn lại chỉ là **warning** MaxSlew/MaxCap (không chặn flow).

---

## Lỗi: STA post-PnR FAIL setup ở góc chậm (SS) — WNS −1.53ns, 223 path

Bước `OpenROAD.STAPostPNR` (step 55) báo setup vi phạm: pass ở góc TT (+6ns
slack) nhưng **fail ở góc SS** (`nom/max_ss_100C_1v60`): WNS −1.53ns, TNS
−71.7ns, 223 path.

### Chẩn đoán — chìa khoá

Mở `runs/<tag>/55-openroad-stapostpnr/<corner>/violator_list.rpt`:

```
[setup reg-reg] _13397_/Q -> _12561_/D : -1.528788
[setup reg-reg] _13397_/Q -> _12556_/D : -1.452783
... (toàn bộ 223 path đều bắt đầu từ _13397_/Q)
```

**Mọi path vi phạm đều xuất phát từ cùng 1 flip-flop** `_13397_/Q` = net
**`RdW[3]`** (bit địa chỉ thanh ghi đích tầng Writeback).

Nguyên nhân nằm ở `rtl/components/regfile.v`: register file **ghi ở `negedge
clk`** (thủ thuật sách giáo khoa để Decode đọc thấy giá trị vừa ghi trong cùng
chu kỳ). Hệ quả: đường `RdW` (chốt ở **posedge**) → bộ giải mã ghi → `rf[]` (ghi
ở **negedge**) chỉ có **nửa chu kỳ = 10ns** để lan truyền. Logic giải mã sâu
(~11.5ns ở góc SS) vượt 10ns → âm 1.53ns. Vì là đường **nửa chu kỳ** nên nó cực
nhạy với derating của góc chậm (pass TT, fail SS).

### Cách sửa

**1. Tối ưu flow (đã áp dụng, không đổi RTL, không cần verify lại)** — config gốc
dùng `SYNTH_STRATEGY: "AREA 0"` (tối ưu diện tích) và tắt pass sửa timing sau
route. Đổi sang hướng tốc độ:

```json
"SYNTH_STRATEGY": "DELAY 0",            // synth tối ưu độ trễ thay vì diện tích
"SYNTH_SIZING": true,                   // bật gate sizing khi synth
"RUN_POST_GRT_RESIZER_TIMING": true,    // bật pass sửa timing sau global route (mặc định off)
"PL_RESIZER_SETUP_SLACK_MARGIN": 0.2,   // resizer nhắm dư slack để chịu derate SS
"GRT_RESIZER_SETUP_SLACK_MARGIN": 0.1
```

Thường thu lại được ~1ns. Có thể đủ đóng SS, hoặc còn sát.

**2. Sửa RTL (giải pháp triệt để)** — bỏ ràng buộc nửa chu kỳ: cho regfile **ghi
ở `posedge`** thay vì `negedge`, để đường giải mã ghi có **trọn 20ns**:

```verilog
always @(posedge clk)
    if (we3 && (a3 != 5'b0))
        rf[a3] <= wd3;
```

Đổi vậy thì mất tính "write-first" (Decode không còn tự thấy giá trị vừa ghi
cùng chu kỳ) → phải xử lý hazard WB→Decode bằng **forwarding trong hazard_unit
hoặc stall 1 chu kỳ**. Đây là cách pipeline thật làm; cần verify lại RTL.

**3. Nới clock (phương án chữa cháy)** — vì là đường nửa chu kỳ, mỗi 1ns muốn bù
cần nới chu kỳ ~2ns. Để đóng SS với biên an toàn, đặt:

```json
"CLOCK_PERIOD": 24
```

(Hi sinh Fmax: 50MHz → ~42MHz.) Chỉ dùng nếu (1) và (2) chưa khả thi.

---

## Lỗi: STA post-PnR vẫn FAIL setup ở SS — WNS −2.11ns, 190 path (run 2026-06-11)

Chạy lại `config_core.json` (đã có sẵn các biến của giải pháp #1: `SYNTH_STRATEGY
DELAY 0`, `SYNTH_SIZING`, `RUN_POST_GRT_RESIZER_TIMING`, resizer margins) trên
OpenLane **v2.3.10**. Lệnh chạy (config nằm trong `json/` nên design-dir mặc
định = `json/`, **không cần** cờ `--design-dir`):

```bash
openlane json/config_core.json --run-tag riscv_core
```

Flow chạy hết **76 step, ra GDS**. Các checker **SẠCH**: Magic/KLayout DRC = 0,
LVS = 0, Antenna = 0 net/0 pin (7 diode), **Hold = 0 ở mọi góc** (CTS/route đã
sửa), detail-route DRC hội tụ về 0. **Nhưng setup vẫn FAIL ở góc SS.**

### Số liệu (step 56 `OpenROAD.STAPostPNR`)

| Hạng mục | Góc SS | Ghi chú |
|----------|--------|---------|
| Setup WNS | **−2.11ns** (max_ss), −1.23 (nom_ss), −0.30 (min_ss) | TT/FF dư +5…+6.8ns |
| Setup TNS / #path | −89.9ns / **190 path** (127 max_ss + 57 nom_ss + 6 min_ss) | |
| Max Slew | 607 (max_ss), 405 (nom_ss), 297 (min_ss), 38/18 (tt) | 0 ở FF |
| Max Fanout | 1343 (mọi góc) | net điều khiển/bus rộng thiếu buffer |
| Max Cap | 1 (mọi góc) | không đáng kể |

> Pre-PnR (step 12) setup đã PASS mọi góc (SS +1.79ns) nhờ `DELAY 0`. Nhưng RC
> sau routing ở góc SS lại đẩy âm → bottleneck **dời** sang đường khác.

### Chẩn đoán — bottleneck ĐÃ DỜI sang vòng forwarding

Mở `runs/<tag>/56-openroad-stapostpnr/max_ss_100C_1v60/violator_list.rpt`:

```
[setup reg-reg] _14500_/Q -> _13702_/D : -2.109289
[setup reg-reg] _14500_/Q -> _13703_/D : -2.051696
... (toàn bộ 127 path ở max_ss đều bắt đầu từ _14500_/Q)
```

**Mọi path vi phạm đều xuất phát từ cùng 1 FF** `_14500_/Q` = net
**`ResultSrcW[1]`** (bit chọn nguồn kết quả tầng Writeback — xác nhận qua
`ANTENNA__14500__Q (.DIODE(\ResultSrcW[1]))` trong netlist).

Khác với lỗi trước (đường **nửa chu kỳ** qua regfile `negedge`), đây là đường
**trọn chu kỳ posedge→posedge (20ns)** chạy qua **vòng forwarding WB→Execute qua
ALU**:

```
ResultSrcW[1] ─► mux WB (writeback_stage.v:20) ─► ResultW
   └─► mux forwarding ForwardBE (.d1=ResultW, execute_stage.v:66) ─► WriteDataE
        └─► mux SrcBE ─► ALU (execute_stage.v:81) ─► … ─► reg ID/EX (posedge)
```

- Data arrival = **23.7ns > 20ns** → âm 2.11ns ở SS. Logic thuần ~21ns.
- Bị **slew lớn (1.0–1.2ns)** trên net fanout cao làm phình delay từng cell —
  cũng chính là nguồn của 607 Max-Slew + 1343 Max-Fanout. Resizer chưa buffer đủ.
- Chỉ fail ở SS (TT/FF pass dư nhiều) → đặc trưng đường datapath sâu, nhạy derate.

`regfile.v` vẫn ghi ở `negedge` (chưa áp giải pháp #2 của mục trước), nhưng đường
regfile **không còn** là tới hạn (hold sạch, `DELAY 0` đã gỡ). Bottleneck nay là
vòng forwarding+ALU.

### Cách sửa (ưu tiên cho flow học tập: 1 + 2)

**1. Nới clock (nhanh, không sửa RTL, không verify lại)** — đường trọn chu kỳ:
thiếu 1ns bù ~1ns. WNS −2.11 → đặt dư biên cho derate SS:

```json
"CLOCK_PERIOD": 24
```

(Fmax 50MHz → ~42MHz.)

**2. Cải thiện buffering để gỡ slew/fanout (chỉ chỉnh flow)** — phần lớn delay bị
phình do slew xấu; ép buffer net fanout cao và cho resizer chỗ phóng cell:

```json
"MAX_FANOUT_CONSTRAINT": 8,          // ép buffer net fanout cao (gỡ 1343 fanout viol)
"PL_TARGET_DENSITY_PCT": 55,         // hạ mật độ (util đang 0.69) cho resizer chỗ upsize
"PL_RESIZER_SETUP_SLACK_MARGIN": 0.3 // nhắm dư slack hơn để chịu derate SS
```

Gỡ phần lớn 607 slew + 1343 fanout → hồi ~0.5–1ns (thường chưa đủ trọn 2.1ns,
nên kết hợp với (1)).

**3. Sửa RTL (triệt để)** — rút ngắn độ sâu vòng forwarding WB→ALU
(`execute_stage.v:62–81`): đây là chuỗi tổ hợp dài cố hữu của pipeline (mux WB →
mux forwarding → ALU trong cùng 1 chu kỳ). Giảm độ sâu logic ALU/đường chọn, hoặc
đổi vi kiến trúc forwarding. Tốn công và **cần verify lại RTL**.
