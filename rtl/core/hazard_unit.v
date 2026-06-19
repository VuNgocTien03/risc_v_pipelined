// =============================================================================
// hazard_unit - Forwarding, stalling and flushing logic
//
//   Forwarding (to the Execute-stage ALU operands):
//     ForwardAE / ForwardBE = 10 -> forward from the MEM stage (ALU result)
//                           = 01 -> forward from the WB  stage (final result)
//                           = 00 -> use the value read from the register file
//
//   Load-use stall:
//     A load (ResultSrcE[0] = 1) whose destination feeds the instruction in
//     Decode forces a one-cycle bubble: hold Fetch and Decode, flush Execute.
//
//   Control hazard:
//     A taken branch / jump (PCSrcE = 1) flushes the wrongly fetched
//     instructions in Decode and Execute.
// =============================================================================
module hazard_unit (
    input  wire [4:0] Rs1D,
    input  wire [4:0] Rs2D,
    input  wire [4:0] Rs1E,
    input  wire [4:0] Rs2E,
    input  wire [4:0] RdE,
    input  wire [4:0] RdM,
    input  wire [4:0] RdW,
    input  wire       RegWriteM,
    input  wire       RegWriteW,
    input  wire [1:0] ResultSrcE,
    input  wire       PCSrcE,
    output wire [1:0] ForwardAE,
    output wire [1:0] ForwardBE,
    output wire       StallF,
    output wire       StallD,
    output wire       FlushD,
    output wire       FlushE
);
    // ---- Operand forwarding -------------------------------------------------
    assign ForwardAE =
        (RegWriteM && (RdM != 5'b0) && (RdM == Rs1E)) ? 2'b10 :
        (RegWriteW && (RdW != 5'b0) && (RdW == Rs1E)) ? 2'b01 : 2'b00;

    assign ForwardBE =
        (RegWriteM && (RdM != 5'b0) && (RdM == Rs2E)) ? 2'b10 :
        (RegWriteW && (RdW != 5'b0) && (RdW == Rs2E)) ? 2'b01 : 2'b00;

    // ---- Load-use stall -----------------------------------------------------
    wire lwStall = ResultSrcE[0] &
                   (((Rs1D == RdE) | (Rs2D == RdE)) & (RdE != 5'b0));

    assign StallF = lwStall;
    assign StallD = lwStall;

    // ---- Flushes ------------------------------------------------------------
    assign FlushD = PCSrcE;
    assign FlushE = lwStall | PCSrcE;
endmodule
