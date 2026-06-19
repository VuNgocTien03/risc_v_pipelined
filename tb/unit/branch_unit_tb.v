// =============================================================================
// branch_unit_tb — Unit test cho bộ đánh giá điều kiện rẽ nhánh
//   funct3: 000 beq 001 bne 100 blt 101 bge 110 bltu 111 bgeu
// =============================================================================
`timescale 1ns/1ps
module branch_unit_tb;
    reg  [31:0] a, b;
    reg  [2:0]  f3;
    wire        taken;
    integer     errors = 0;

    branch_unit dut (.a(a), .b(b), .funct3(f3), .taken(taken));

    task chk;
        input         exp;
        input [255:0] nm;
        begin
            #1;
            if (taken !== exp) begin
                errors = errors + 1;
                $display("  FAIL %0s: got %b exp %b", nm, taken, exp);
            end else
                $display("  ok   %0s = %b", nm, taken);
        end
    endtask

    initial begin
        // beq
        a=32'd5; b=32'd5; f3=3'b000; chk(1'b1, "beq 5==5");
        a=32'd5; b=32'd6; f3=3'b000; chk(1'b0, "beq 5==6");
        // bne
        a=32'd5; b=32'd6; f3=3'b001; chk(1'b1, "bne 5!=6");
        a=32'd5; b=32'd5; f3=3'b001; chk(1'b0, "bne 5!=5");
        // blt (signed)
        a=32'hFFFF_FFFF; b=32'd1; f3=3'b100; chk(1'b1, "blt -1<1");
        a=32'd1; b=32'hFFFF_FFFF; f3=3'b100; chk(1'b0, "blt 1<-1");
        // bge (signed)
        a=32'd1; b=32'hFFFF_FFFF; f3=3'b101; chk(1'b1, "bge 1>=-1");
        a=32'hFFFF_FFFF; b=32'd1; f3=3'b101; chk(1'b0, "bge -1>=1");
        // bltu (unsigned)
        a=32'd1; b=32'hFFFF_FFFF; f3=3'b110; chk(1'b1, "bltu 1<max");
        a=32'hFFFF_FFFF; b=32'd1; f3=3'b110; chk(1'b0, "bltu max<1");
        // bgeu (unsigned)
        a=32'hFFFF_FFFF; b=32'd1; f3=3'b111; chk(1'b1, "bgeu max>=1");
        a=32'd1; b=32'hFFFF_FFFF; f3=3'b111; chk(1'b0, "bgeu 1>=max");

        if (errors==0) $display("=== branch_unit_tb: ALL TESTS PASSED ===");
        else           $display("=== branch_unit_tb: %0d FAILURE(S) ===", errors);
        $finish;
    end
endmodule
