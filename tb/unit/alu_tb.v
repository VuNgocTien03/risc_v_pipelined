// =============================================================================
// alu_tb — Unit test cho ALU (kiểm tra cả 10 phép toán + cờ zero)
// =============================================================================
`timescale 1ns/1ps
module alu_tb;
    reg  [31:0] a, b;
    reg  [3:0]  ctrl;
    wire [31:0] y;
    wire        zero;
    integer     errors = 0;

    alu dut (.a(a), .b(b), .alucontrol(ctrl), .result(y), .zero(zero));

    task chk;
        input [31:0]  exp;
        input [255:0] nm;
        begin
            #1;
            if (y !== exp) begin
                errors = errors + 1;
                $display("  FAIL %0s: got %h exp %h", nm, y, exp);
            end else
                $display("  ok   %0s = %h", nm, y);
        end
    endtask

    initial begin
        a=32'd5;          b=32'd3;          ctrl=4'b0000; chk(32'd8,        "add");
        a=32'd5;          b=32'd3;          ctrl=4'b0001; chk(32'd2,        "sub");
        a=32'hFFFF_FF00;  b=32'h0FF0_0FF0;  ctrl=4'b0010; chk(32'h0FF0_0F00,"and");
        a=32'hFF00_FF00;  b=32'h00FF_00FF;  ctrl=4'b0011; chk(32'hFFFF_FFFF,"or");
        a=32'hAAAA_AAAA;  b=32'hFFFF_FFFF;  ctrl=4'b0100; chk(32'h5555_5555,"xor");
        a=32'h0000_0001;  b=32'd4;          ctrl=4'b0101; chk(32'h0000_0010,"sll");
        a=32'h8000_0000;  b=32'd4;          ctrl=4'b0110; chk(32'h0800_0000,"srl");
        a=32'h8000_0000;  b=32'd4;          ctrl=4'b0111; chk(32'hF800_0000,"sra");
        a=32'hFFFF_FFFF;  b=32'd1;          ctrl=4'b1000; chk(32'd1,        "slt(-1<1)");
        a=32'd5;          b=32'd3;          ctrl=4'b1000; chk(32'd0,        "slt(5<3)");
        a=32'd1;          b=32'hFFFF_FFFF;  ctrl=4'b1001; chk(32'd1,        "sltu(1<max)");
        a=32'hFFFF_FFFF;  b=32'd1;          ctrl=4'b1001; chk(32'd0,        "sltu(max<1)");

        // Cờ zero
        a=32'd5; b=32'd5; ctrl=4'b0001; #1;
        if (zero !== 1'b1) begin errors=errors+1; $display("  FAIL zero flag (5-5)"); end
        else $display("  ok   zero flag (5-5)=1");
        a=32'd5; b=32'd3; ctrl=4'b0001; #1;
        if (zero !== 1'b0) begin errors=errors+1; $display("  FAIL zero flag (5-3)"); end
        else $display("  ok   zero flag (5-3)=0");

        if (errors==0) $display("=== alu_tb: ALL TESTS PASSED ===");
        else           $display("=== alu_tb: %0d FAILURE(S) ===", errors);
        $finish;
    end
endmodule
