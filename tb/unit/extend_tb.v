// =============================================================================
// extend_tb — Unit test cho bộ mở rộng immediate (5 định dạng I/S/B/J/U)
// =============================================================================
`timescale 1ns/1ps
module extend_tb;
    reg  [31:0] instr;
    reg  [2:0]  immsrc;
    wire [31:0] imm;
    integer     errors = 0;

    extend dut (.instr(instr[31:7]), .immsrc(immsrc), .immext(imm));

    task chk;
        input [31:0]  exp;
        input [255:0] nm;
        begin
            #1;
            if (imm !== exp) begin
                errors = errors + 1;
                $display("  FAIL %0s: got %h exp %h", nm, imm, exp);
            end else
                $display("  ok   %0s = %h", nm, imm);
        end
    endtask

    initial begin
        // I-type: imm = instr[31:20] (mở rộng dấu)
        instr = 32'hFFF0_0000; immsrc = 3'b000; chk(32'hFFFF_FFFF, "I-type (-1)");
        instr = 32'h7D00_0000; immsrc = 3'b000; chk(32'h0000_07D0, "I-type (2000)");

        // S-type: imm = {instr[31:25], instr[11:7]}
        instr = 32'h0000_0F80; immsrc = 3'b001; chk(32'h0000_001F, "S-type (31)");
        instr = 32'hFE00_0F80; immsrc = 3'b001; chk(32'hFFFF_FFFF, "S-type (-1)");

        // B-type: chỉ đặt instr[31]=1 -> imm = 0xFFFFF000
        instr = 32'h8000_0000; immsrc = 3'b010; chk(32'hFFFF_F000, "B-type (sign)");

        // J-type: chỉ đặt instr[31]=1 -> imm = 0xFFF00000
        instr = 32'h8000_0000; immsrc = 3'b011; chk(32'hFFF0_0000, "J-type (sign)");

        // U-type: imm = {instr[31:12], 12'b0}
        instr = 32'hABCD_EFFF; immsrc = 3'b100; chk(32'hABCD_E000, "U-type");

        if (errors==0) $display("=== extend_tb: ALL TESTS PASSED ===");
        else           $display("=== extend_tb: %0d FAILURE(S) ===", errors);
        $finish;
    end
endmodule
