# Kết quả triển khai vật lý (Physical Implementation) — RISC-V Pipelined

Tài liệu tổng hợp các thông số của mạch sau khi chạy hoàn chỉnh luồng OpenLane
(synthesis → place → CTS → route → signoff). Số liệu lấy từ run **`riscv_final`**
(`json/runs/riscv_final/final/metrics.json`).

## 1. Thông tin chung

| Hạng mục | Giá trị |
|---|---|
| Tên thiết kế | `riscv` |
| PDK | sky130A (SkyWater 130 nm) |
| Thư viện cell chuẩn | `sky130_fd_sc_hd` (high density) |
| Cổng clock | `clk` |
| Chu kỳ clock mục tiêu | 25 ns (40 MHz) |
| Die area | 450 × 450 µm = 0.2025 mm² |

## 2. Thời gian (Timing / STA, multi-corner)

| Chỉ số | Giá trị | Đánh giá |
|---|---|---|
| Worst Setup Slack (WS) | **+2.81 ns** | PASS |
| Worst Hold Slack (WHS) | **+0.124 ns** | PASS |
| Total Negative Slack (TNS) setup | 0 | Không vi phạm |
| Total Negative Slack (TNS) hold | 0 | Không vi phạm |
| Worst clock skew (setup) | 0.505 ns |  |
| Worst clock skew (hold) | −0.462 ns |  |

**Tần số tối đa (Fmax):** với chu kỳ 25 ns và setup slack +2.81 ns →
chu kỳ tối thiểu ≈ 22.19 ns → **Fmax ≈ 45 MHz**.

> STA được kiểm tra trên đầy đủ các corner (tt/ss/ff × min/nom/max,
> −40 °C/25 °C/100 °C, 1.60/1.80/1.95 V). Cả setup và hold đều PASS ở mọi corner.

## 3. Diện tích & số lượng cell

| Chỉ số | Giá trị |
|---|---|
| Tổng số instance | 25 423 |
| Diện tích cell (instance area) | 146 679 µm² |
| Core area | 187 402 µm² |
| Die area | 202 500 µm² |
| Utilization (mật độ cell) | 78.27 % |
| Số macro | 0 (full standard-cell) |

### Phân loại cell

| Loại | Số lượng |
|---|---|
| Sequential (flip-flop / register) | 1 557 |
| Multi-input combinational | 4 358 |
| Inverter | 633 |
| Clock buffer | 155 |
| Clock inverter | 1 156 |
| Buffer | 40 |
| Timing repair buffer | 2 196 |
| Hold buffer | 1 200 |
| Fill cell | 7 029 |
| Tap cell | 2 623 |
| Antenna / diode cell | 12 705 (+ 12 antenna diode) |

## 4. Công suất (Power)

| Thành phần | Giá trị |
|---|---|
| **Tổng công suất** | **12.55 mW** |
| Internal | 6.54 mW |
| Switching | 6.01 mW |
| Leakage | 0.12 µW |

## 5. Routing

| Chỉ số | Giá trị |
|---|---|
| Tổng số net | 10 027 (2 special net) |
| Tổng chiều dài dây | 462 916 µm (~463 mm) |
| Dây dài nhất | 1 341 µm |
| Số via | 103 696 |
| DRC errors sau routing | **0** (hội tụ sau 8 vòng lặp) |
| Antenna violation | **0** |

## 6. Kết quả signoff (DRC / LVS / kiểm tra)

| Kiểm tra | Kết quả |
|---|---|
| Magic DRC | **0 lỗi** ✅ |
| KLayout DRC | **0 lỗi** ✅ |
| LVS (Netgen) | **0 lỗi** ✅ |
| XOR difference | **0** ✅ |
| Disconnected pins | 0 |
| Power grid violation | 0 |
| IR drop trung bình (VPWR) | ~1.8 mV |
| IR drop worst | ~0.74 mV |

## 7. Cảnh báo còn lại (không chặn signoff)

Các vi phạm này thuộc dạng "soft" (max transition/cap/fanout), không vi phạm
DRC/LVS và không ảnh hưởng tính đúng đắn chức năng, nhưng nên lưu ý:

| Loại | Số lượng |
|---|---|
| Max slew violation (corner xấu nhất ss_100C) | 718 |
| Max capacitance violation | 5 |
| Max fanout violation | 1 083 |

> Các vi phạm fanout/slew chủ yếu nằm trên mạng reset/control phân nhánh rộng;
> có thể giảm bằng cách chèn buffer tree hoặc siết constraint nếu cần tối ưu thêm.

## 8. Tóm tắt

Thiết kế RISC-V pipelined đã **hoàn tất signoff sạch** trên sky130A:
- Timing đạt (setup +2.81 ns, hold +0.124 ns) ở mọi corner, **Fmax ≈ 45 MHz**.
- **DRC = 0, LVS = 0, XOR = 0** → GDSII hợp lệ, sẵn sàng tape-out.
- Diện tích 0.2025 mm², ~25.4k cell (1 557 FF), công suất ~12.6 mW @ 40 MHz.
