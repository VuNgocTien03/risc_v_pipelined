// =============================================================================
// main_decoder - Generates the main control signals from the 7-bit opcode
//
//   Outputs (all are Decode-stage signals, later pipelined down the stages):
//     RegWrite   : write the register file
//     ImmSrc     : immediate format select (see extend.v)
//     ALUSrc     : ALU 2nd operand = immediate (1) or register rs2 (0)
//     MemWrite   : write data memory
//     ResultSrc  : writeback result select  00=ALU/Exec 01=Mem 10=PC+4
//     Branch     : instruction is a conditional branch
//     ALUOp      : tells alu_decoder how to derive ALUControl
//     Jump       : unconditional jump (jal/jalr)
//     Jalr       : jump target = rs1 + imm (jalr) instead of PC + imm
//     ExecSrc    : execute-stage result select 00=ALU 01=Imm(lui) 10=PC+imm(auipc)
// =============================================================================
module main_decoder (
    input  wire [6:0] op,
    output reg        RegWrite,
    output reg [2:0]  ImmSrc,
    output reg        ALUSrc,
    output reg        MemWrite,
    output reg [1:0]  ResultSrc,
    output reg        Branch,
    output reg [1:0]  ALUOp,
    output reg        Jump,
    output reg        Jalr,
    output reg [1:0]  ExecSrc
);
    always @(*) begin
        // Safe defaults => behaves as a NOP (no architectural state change).
        RegWrite  = 1'b0;
        ImmSrc    = 3'b000;
        ALUSrc    = 1'b0;
        MemWrite  = 1'b0;
        ResultSrc = 2'b00;
        Branch    = 1'b0;
        ALUOp     = 2'b00;
        Jump      = 1'b0;
        Jalr      = 1'b0;
        ExecSrc   = 2'b00;

        case (op)
            // ---- Loads: lw/lh/lb/lhu/lbu --------------------------------
            7'b0000011: begin
                RegWrite  = 1'b1;
                ImmSrc    = 3'b000;   // I-type
                ALUSrc    = 1'b1;
                ResultSrc = 2'b01;    // from memory
                ALUOp     = 2'b00;    // add (base + offset)
            end
            // ---- Stores: sw/sh/sb ---------------------------------------
            7'b0100011: begin
                ImmSrc    = 3'b001;   // S-type
                ALUSrc    = 1'b1;
                MemWrite  = 1'b1;
                ALUOp     = 2'b00;    // add (base + offset)
            end
            // ---- R-type ALU ---------------------------------------------
            7'b0110011: begin
                RegWrite  = 1'b1;
                ALUSrc    = 1'b0;
                ResultSrc = 2'b00;
                ALUOp     = 2'b10;    // funct3/funct7 decoded
            end
            // ---- I-type ALU (addi, andi, ...) ---------------------------
            7'b0010011: begin
                RegWrite  = 1'b1;
                ImmSrc    = 3'b000;   // I-type
                ALUSrc    = 1'b1;
                ResultSrc = 2'b00;
                ALUOp     = 2'b10;    // funct3/funct7 decoded
            end
            // ---- Branches -----------------------------------------------
            7'b1100011: begin
                ImmSrc = 3'b010;      // B-type
                ALUSrc = 1'b0;
                Branch = 1'b1;
                ALUOp  = 2'b01;       // sub (unused by branch_unit, kept tidy)
            end
            // ---- jal ----------------------------------------------------
            7'b1101111: begin
                RegWrite  = 1'b1;
                ImmSrc    = 3'b011;   // J-type
                ResultSrc = 2'b10;    // PC+4 (return address)
                Jump      = 1'b1;
            end
            // ---- jalr ---------------------------------------------------
            7'b1100111: begin
                RegWrite  = 1'b1;
                ImmSrc    = 3'b000;   // I-type
                ALUSrc    = 1'b1;
                ResultSrc = 2'b10;    // PC+4 (return address)
                Jump      = 1'b1;
                Jalr      = 1'b1;     // target = rs1 + imm
                ALUOp     = 2'b00;    // add
            end
            // ---- lui ----------------------------------------------------
            7'b0110111: begin
                RegWrite = 1'b1;
                ImmSrc   = 3'b100;    // U-type
                ExecSrc  = 2'b01;     // result = immediate
            end
            // ---- auipc --------------------------------------------------
            7'b0010111: begin
                RegWrite = 1'b1;
                ImmSrc   = 3'b100;    // U-type
                ExecSrc  = 2'b10;     // result = PC + immediate
            end
            default: ; // keep NOP defaults
        endcase
    end
endmodule
