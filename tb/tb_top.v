// =============================================================================
// tb_top — Testbench tự kiểm tra (self-checking) cho RISC-V pipelined
//
//   Chạy chương trình trong test/program.mem (riscvtest của Harris & Harris) và
//   kiểm tra kết quả qua các lệnh store đã commit:
//     * THÀNH CÔNG nếu ghi 25 vào địa chỉ 100.
//     * Store 7 vào địa chỉ 96 là hợp lệ (bước trung gian).
//     * Bất kỳ store nào khác => THẤT BẠI.
//   Có cơ chế timeout phòng khi pipeline kẹt.
//
//   Đồng thời xuất file sóng sim/top.vcd để xem bằng GTKWave/Surfer.
//
//   Chạy (Icarus Verilog), từ thư mục gốc dự án:
//     iverilog -g2012 -o sim/top.vvp -f rtl/rtl.f tb/tb_top.v
//     vvp sim/top.vvp
//   hoặc:  make -C sim run
// =============================================================================
`timescale 1ns/1ps

module tb_top;
    reg         clk;
    reg         reset;
    wire [31:0] MemAddrM;
    wire [31:0] MemWriteDataM;
    wire        MemWriteEnM;

    // -------------------------------------------------------------------------
    // Thiết bị cần kiểm tra (DUT)
    // -------------------------------------------------------------------------
    top #(.IMEM_FILE("test/program.mem")) dut (
        .clk           (clk),
        .reset         (reset),
        .MemAddrM      (MemAddrM),
        .MemWriteDataM (MemWriteDataM),
        .MemWriteEnM   (MemWriteEnM)
    );

    // -------------------------------------------------------------------------
    // Clock 100 MHz và reset
    // -------------------------------------------------------------------------
    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        reset = 1'b1;
        #22 reset = 1'b0;
    end

    // -------------------------------------------------------------------------
    // Xuất waveform
    // -------------------------------------------------------------------------
    initial begin
        $dumpfile("sim/top.vcd");
        $dumpvars(0, tb_top);
    end

    // -------------------------------------------------------------------------
    // Kiểm tra kết quả trên mỗi lệnh store đã commit
    // -------------------------------------------------------------------------
    always @(negedge clk) begin
        if (MemWriteEnM) begin
            $display("[%0t] STORE  mem[%0d] <= %0d  (0x%08h)",
                     $time, MemAddrM, MemWriteDataM, MemWriteDataM);

            if (MemAddrM === 32'd100 && MemWriteDataM === 32'd25) begin
                $display("\n  ====================================");
                $display("    ✓ MO PHONG THANH CONG  (mem[100] = 25)");
                $display("  ====================================\n");
                $finish;
            end else if (MemAddrM !== 32'd96) begin
                $display("\n  ====================================");
                $display("    ✗ MO PHONG THAT BAI");
                $display("      store ngoai du kien: mem[%0d] = %0d",
                         MemAddrM, MemWriteDataM);
                $display("  ====================================\n");
                $finish;
            end
        end
    end

    // -------------------------------------------------------------------------
    // Timeout an toàn
    // -------------------------------------------------------------------------
    initial begin
        #1000;
        $display("\n  ====================================");
        $display("    ✗ MO PHONG THAT BAI — timeout (khong co store thanh cong)");
        $display("  ====================================\n");
        $finish;
    end
endmodule
