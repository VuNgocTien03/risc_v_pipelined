// =============================================================================
// alu_decoder - Derives the 4-bit ALUControl
//
//   ALUOp = 00 -> add  (loads/stores/jalr address calculation)
//   ALUOp = 01 -> sub  (branch comparison helper)
//   ALUOp = 10 -> decode funct3 (+ funct7[5]/opcode[5] for add/sub & srl/sra)
//
//   RtypeSub distinguishes R-type SUB from ADD/ADDI. It must only assert SUB
//   for a true R-type subtract (op[5] = 1 AND funct7[5] = 1), so that addi is
//   never turned into a subtract.
// =============================================================================
module alu_decoder (
    input  wire       opb5,     // opcode[5]
    input  wire [2:0] funct3,
    input  wire       funct7b5, // funct7[5]  (instr[30])
    input  wire [1:0] ALUOp,
    output reg  [3:0] ALUControl
);
    wire RtypeSub = funct7b5 & opb5;

    always @(*) begin
        case (ALUOp)
            2'b00: ALUControl = 4'b0000; // add
            2'b01: ALUControl = 4'b0001; // sub
            default: begin               // ALUOp = 10
                case (funct3)
                    3'b000: ALUControl = RtypeSub ? 4'b0001 : 4'b0000; // sub : add
                    3'b001: ALUControl = 4'b0101;                      // sll
                    3'b010: ALUControl = 4'b1000;                      // slt
                    3'b011: ALUControl = 4'b1001;                      // sltu
                    3'b100: ALUControl = 4'b0100;                      // xor
                    3'b101: ALUControl = funct7b5 ? 4'b0111 : 4'b0110; // sra : srl
                    3'b110: ALUControl = 4'b0011;                      // or
                    3'b111: ALUControl = 4'b0010;                      // and
                    default: ALUControl = 4'bxxxx;
                endcase
            end
        endcase
    end
endmodule
