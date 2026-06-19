// =============================================================================
// alu - 32-bit Arithmetic Logic Unit
//
//   ALUControl encoding:
//     0000 : add        0001 : sub
//     0010 : and        0011 : or
//     0100 : xor        0101 : sll  (shift left logical)
//     0110 : srl        0111 : sra  (shift right arithmetic)
//     1000 : slt        1001 : sltu
//
//   The 'zero' flag is asserted when result == 0 (used by some branch logic /
//   debug; branch decisions are taken in the branch_unit).
// =============================================================================
module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  alucontrol,
    output reg  [31:0] result,
    output wire        zero
);
    always @(*) begin
        case (alucontrol)
            4'b0000: result = a + b;                              // add
            4'b0001: result = a - b;                              // sub
            4'b0010: result = a & b;                              // and
            4'b0011: result = a | b;                              // or
            4'b0100: result = a ^ b;                              // xor
            4'b0101: result = a << b[4:0];                        // sll
            4'b0110: result = a >> b[4:0];                        // srl
            4'b0111: result = $signed(a) >>> b[4:0];              // sra
            4'b1000: result = {31'b0, ($signed(a) < $signed(b))}; // slt
            4'b1001: result = {31'b0, (a < b)};                   // sltu
            default: result = 32'bx;
        endcase
    end

    assign zero = (result == 32'b0);
endmodule
