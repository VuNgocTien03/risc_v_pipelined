// =============================================================================
// controller_tb — Unit test cho bộ điều khiển (main_decoder + alu_decoder)
//   Kiểm tra các opcode chính sinh ra đúng tín hiệu điều khiển.
// =============================================================================
`timescale 1ns/1ps
module controller_tb;
    reg  [6:0] op;
    reg  [2:0] funct3;
    reg        funct7b5;
    wire       RegWrite, ALUSrc, MemWrite, Branch, Jump, Jalr;
    wire [2:0] ImmSrc;
    wire [1:0] ResultSrc, ExecSrc;
    wire [3:0] ALUControl;
    integer    errors = 0;

    controller dut (
        .op(op), .funct3(funct3), .funct7b5(funct7b5),
        .RegWrite(RegWrite), .ImmSrc(ImmSrc), .ALUSrc(ALUSrc), .MemWrite(MemWrite),
        .ResultSrc(ResultSrc), .Branch(Branch), .ALUControl(ALUControl),
        .Jump(Jump), .Jalr(Jalr), .ExecSrc(ExecSrc)
    );

    task chk;
        input [31:0]  got;
        input [31:0]  exp;
        input [255:0] nm;
        begin
            if (got !== exp) begin
                errors = errors + 1;
                $display("  FAIL %0s: got %0d exp %0d", nm, got, exp);
            end else
                $display("  ok   %0s", nm);
        end
    endtask

    initial begin
        funct3 = 3'b000; funct7b5 = 1'b0;

        // ---- lw -------------------------------------------------------------
        op = 7'b0000011; #1;
        chk(RegWrite,1,"lw.RegWrite"); chk(ALUSrc,1,"lw.ALUSrc");
        chk(MemWrite,0,"lw.MemWrite"); chk(ResultSrc,2'b01,"lw.ResultSrc=mem");

        // ---- sw -------------------------------------------------------------
        op = 7'b0100011; #1;
        chk(RegWrite,0,"sw.RegWrite"); chk(MemWrite,1,"sw.MemWrite");
        chk(ALUSrc,1,"sw.ALUSrc"); chk(ImmSrc,3'b001,"sw.ImmSrc=S");

        // ---- R-type ---------------------------------------------------------
        op = 7'b0110011; #1;
        chk(RegWrite,1,"R.RegWrite"); chk(ALUSrc,0,"R.ALUSrc=reg");
        chk(ResultSrc,2'b00,"R.ResultSrc=ALU");
        // add: funct3=000, funct7b5=0, op[5]=1 -> ALUControl=add
        chk(ALUControl,4'b0000,"R.add ALUControl");
        funct7b5 = 1'b1; #1;
        chk(ALUControl,4'b0001,"R.sub ALUControl"); funct7b5 = 1'b0;

        // ---- I-type ALU -----------------------------------------------------
        op = 7'b0010011; #1;
        chk(RegWrite,1,"I.RegWrite"); chk(ALUSrc,1,"I.ALUSrc=imm");
        chk(ImmSrc,3'b000,"I.ImmSrc=I");

        // ---- branch ---------------------------------------------------------
        op = 7'b1100011; #1;
        chk(Branch,1,"beq.Branch"); chk(RegWrite,0,"beq.RegWrite");
        chk(ImmSrc,3'b010,"beq.ImmSrc=B");

        // ---- jal ------------------------------------------------------------
        op = 7'b1101111; #1;
        chk(Jump,1,"jal.Jump"); chk(RegWrite,1,"jal.RegWrite");
        chk(ResultSrc,2'b10,"jal.ResultSrc=PC+4"); chk(ImmSrc,3'b011,"jal.ImmSrc=J");

        // ---- jalr -----------------------------------------------------------
        op = 7'b1100111; #1;
        chk(Jump,1,"jalr.Jump"); chk(Jalr,1,"jalr.Jalr");
        chk(RegWrite,1,"jalr.RegWrite"); chk(ResultSrc,2'b10,"jalr.ResultSrc=PC+4");

        // ---- lui ------------------------------------------------------------
        op = 7'b0110111; #1;
        chk(RegWrite,1,"lui.RegWrite"); chk(ExecSrc,2'b01,"lui.ExecSrc=imm");
        chk(ImmSrc,3'b100,"lui.ImmSrc=U");

        // ---- auipc ----------------------------------------------------------
        op = 7'b0010111; #1;
        chk(RegWrite,1,"auipc.RegWrite"); chk(ExecSrc,2'b10,"auipc.ExecSrc=PC+imm");

        // ---- opcode không hợp lệ -> NOP -------------------------------------
        op = 7'b0000000; #1;
        chk(RegWrite,0,"NOP.RegWrite"); chk(MemWrite,0,"NOP.MemWrite");

        if (errors==0) $display("=== controller_tb: ALL TESTS PASSED ===");
        else           $display("=== controller_tb: %0d FAILURE(S) ===", errors);
        $finish;
    end
endmodule
