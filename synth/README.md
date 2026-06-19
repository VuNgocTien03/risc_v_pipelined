# Synthesis & Layout (placeholder)

Thư mục này dành cho luồng back-end (synthesis, place & route).

Gợi ý luồng mã nguồn mở:

- **Yosys** cho tổng hợp logic (`read_verilog -f ../rtl/rtl.f`, `synth -top top`).
- **OpenROAD / OpenLane** cho floorplan, placement, CTS, routing và xuất GDS.
- Nhắm tới một macro SRAM thật cho `imem`/`dmem` (các mảng behavioral hiện tại
  chỉ là mô hình mô phỏng, không tổng hợp trực tiếp ra macro bộ nhớ được).

Các bước nên làm trước khi layout:
1. Thay các mảng behavioral của `imem`/`dmem` bằng macro bộ nhớ công nghệ, hoặc
   tách chúng ra khỏi core đặt sau một bus.
2. Bổ sung đặc tả clock/reset (ràng buộc SDC).
3. Lint sạch bằng Verilator, sau đó mô phỏng mức cổng (gate-level) trên netlist
   đã tổng hợp.

> Chưa có gì được nối ở đây — hãy thêm script Yosys/OpenLane khi bước sang giai
> đoạn thiết kế vật lý.
