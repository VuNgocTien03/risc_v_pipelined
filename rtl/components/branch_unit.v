// =============================================================================
// branch_unit - Branch condition evaluator
//
//   Decides whether a conditional branch is taken, using the (forwarded)
//   register operands a = rs1, b = rs2 and the funct3 field:
//     000 beq  : a == b
//     001 bne  : a != b
//     100 blt  : signed   a <  b
//     101 bge  : signed   a >= b
//     110 bltu : unsigned a <  b
//     111 bgeu : unsigned a >= b
// =============================================================================
module branch_unit (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [2:0]  funct3,
    output reg         taken
);
    always @(*) begin
        case (funct3)
            3'b000: taken = (a == b);                  // beq
            3'b001: taken = (a != b);                  // bne
            3'b100: taken = ($signed(a) <  $signed(b));// blt
            3'b101: taken = ($signed(a) >= $signed(b));// bge
            3'b110: taken = (a <  b);                  // bltu
            3'b111: taken = (a >= b);                  // bgeu
            default: taken = 1'b0;
        endcase
    end
endmodule
