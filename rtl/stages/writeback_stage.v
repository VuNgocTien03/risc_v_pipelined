// =============================================================================
// STAGE 5 : WRITEBACK (WB)
//
//   Selects the value written back to the register file:
//     ResultSrc = 00 -> ALU / execute result (R/I-type, lui, auipc)
//                 01 -> data-memory read      (loads)
//                 10 -> PC + 4                (jal / jalr return address)
//
//   The result is also forwarded back to Decode (register file write port)
//   and to Execute (WB forwarding source).
// =============================================================================
module writeback_stage (
    input  wire [1:0]  ResultSrcW,
    input  wire [31:0] ALUResultW,
    input  wire [31:0] ReadDataW,
    input  wire [31:0] PCPlus4W,
    output wire [31:0] ResultW
);
    mux3 #(32) result_mux (
        .d0 (ALUResultW),
        .d1 (ReadDataW),
        .d2 (PCPlus4W),
        .s  (ResultSrcW),
        .y  (ResultW)
    );
endmodule
