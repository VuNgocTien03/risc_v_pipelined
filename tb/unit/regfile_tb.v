// =============================================================================
// regfile_tb — Unit test cho register file
//   Kiểm tra: ghi/đọc, x0 luôn = 0, hai cổng đọc đồng thời, ghi ở sườn xuống.
// =============================================================================
`timescale 1ns/1ps
module regfile_tb;
    reg         clk, we3;
    reg  [4:0]  a1, a2, a3;
    reg  [31:0] wd3;
    wire [31:0] rd1, rd2;
    integer     errors = 0;

    regfile dut (.clk(clk), .we3(we3), .a1(a1), .a2(a2), .a3(a3),
                 .wd3(wd3), .rd1(rd1), .rd2(rd2));

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task wr;                      // ghi 1 thanh ghi (ghi xảy ra ở sườn xuống)
        input [4:0]  r;
        input [31:0] v;
        begin
            we3 = 1'b1; a3 = r; wd3 = v;
            @(negedge clk); #1;
            we3 = 1'b0;
        end
    endtask

    task rd_chk;                  // đọc qua cổng 1 và so sánh
        input [4:0]   r;
        input [31:0]  exp;
        input [255:0] nm;
        begin
            a1 = r; #1;
            if (rd1 !== exp) begin
                errors = errors + 1;
                $display("  FAIL %0s: got %h exp %h", nm, rd1, exp);
            end else
                $display("  ok   %0s = %h", nm, rd1);
        end
    endtask

    initial begin
        we3=0; a1=0; a2=0; a3=0; wd3=0;
        @(negedge clk);

        wr(5'd5,  32'hDEAD_BEEF); rd_chk(5'd5,  32'hDEAD_BEEF, "write/read x5");
        wr(5'd10, 32'h1234_5678); rd_chk(5'd10, 32'h1234_5678, "write/read x10");

        // x0 luôn bằng 0 dù có cố ghi
        wr(5'd0, 32'hFFFF_FFFF);  rd_chk(5'd0, 32'h0, "x0 hardwired 0");

        // Đọc hai cổng đồng thời
        a1=5'd5; a2=5'd10; #1;
        if (rd1 !== 32'hDEAD_BEEF || rd2 !== 32'h1234_5678) begin
            errors=errors+1; $display("  FAIL dual read: rd1=%h rd2=%h", rd1, rd2);
        end else $display("  ok   dual read");

        if (errors==0) $display("=== regfile_tb: ALL TESTS PASSED ===");
        else           $display("=== regfile_tb: %0d FAILURE(S) ===", errors);
        $finish;
    end
endmodule
