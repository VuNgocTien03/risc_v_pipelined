// =============================================================================
// extend - Immediate sign/zero extension unit
//
//   Builds the 32-bit immediate from the instruction bits [31:7] according to
//   the instruction format selected by ImmSrc:
//     000 : I-type  (addi, andi, lw, jalr, ...)
//     001 : S-type  (sw, sh, sb)
//     010 : B-type  (branches)
//     011 : J-type  (jal)
//     100 : U-type  (lui, auipc)
// =============================================================================
module extend (
    input  wire [31:7] instr,
    input  wire [2:0]  immsrc,
    output reg  [31:0] immext
);
    always @(*) begin
        case (immsrc)
            // I-type
            3'b000: immext = {{20{instr[31]}}, instr[31:20]};
            // S-type
            3'b001: immext = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            // B-type (branch offset, multiple of 2)
            3'b010: immext = {{20{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0};
            // J-type (jal offset, multiple of 2)
            3'b011: immext = {{12{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'b0};
            // U-type (lui / auipc upper immediate)
            3'b100: immext = {instr[31:12], 12'b0};
            default: immext = 32'bx;
        endcase
    end
endmodule
