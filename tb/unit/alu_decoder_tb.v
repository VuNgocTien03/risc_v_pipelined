// =============================================================================
// alu_decoder_tb — Unit test cho bộ giải mã ALU (ALUOp/funct3/funct7 -> ALUControl)
// =============================================================================
`timescale 1ns/1ps
module alu_decoder_tb;
    reg        opb5, funct7b5;
    reg  [2:0] funct3;
    reg  [1:0] aluop;
    wire [3:0] ctrl;
    integer    errors = 0;

    alu_decoder dut (.opb5(opb5), .funct3(funct3), .funct7b5(funct7b5),
                     .ALUOp(aluop), .ALUControl(ctrl));

    task chk;
        input [3:0]   exp;
        input [255:0] nm;
        begin
            #1;
            if (ctrl !== exp) begin
                errors = errors + 1;
                $display("  FAIL %0s: got %b exp %b", nm, ctrl, exp);
            end else
                $display("  ok   %0s = %b", nm, ctrl);
        end
    endtask

    initial begin
        // ALUOp = 00 -> add ; 01 -> sub
        aluop=2'b00; funct3=3'bxxx; opb5=1'bx; funct7b5=1'bx; chk(4'b0000, "ALUOp=00 add");
        aluop=2'b01; chk(4'b0001, "ALUOp=01 sub");

        // ALUOp = 10 (R/I-type), decode theo funct3 (+ funct7b5/opb5)
        aluop=2'b10;
        funct3=3'b000; opb5=1'b1; funct7b5=1'b0; chk(4'b0000, "add (R)");
        funct3=3'b000; opb5=1'b1; funct7b5=1'b1; chk(4'b0001, "sub (R)");
        funct3=3'b000; opb5=1'b0; funct7b5=1'b1; chk(4'b0000, "addi (khong thanh sub)");
        funct3=3'b001;                            chk(4'b0101, "sll");
        funct3=3'b010;                            chk(4'b1000, "slt");
        funct3=3'b011;                            chk(4'b1001, "sltu");
        funct3=3'b100;                            chk(4'b0100, "xor");
        funct3=3'b101; funct7b5=1'b0;             chk(4'b0110, "srl");
        funct3=3'b101; funct7b5=1'b1;             chk(4'b0111, "sra");
        funct3=3'b110;                            chk(4'b0011, "or");
        funct3=3'b111;                            chk(4'b0010, "and");

        if (errors==0) $display("=== alu_decoder_tb: ALL TESTS PASSED ===");
        else           $display("=== alu_decoder_tb: %0d FAILURE(S) ===", errors);
        $finish;
    end
endmodule
