// =============================================================================
// STAGE 1 : FETCH (IF)
//
//   * PC register (held on StallF)
//   * PC + 4 computation
//   * Next-PC selection: sequential (PC+4) or redirect target (PCTargetE)
//   * IF/ID pipeline register (held on StallD, cleared on FlushD)
//
//   The instruction memory is external (in the SoC top), accessed via PCF.
// =============================================================================
module fetch_stage (
    input  wire        clk,
    input  wire        reset,
    // hazard control
    input  wire        StallF,
    input  wire        StallD,
    input  wire        FlushD,
    // redirect from Execute
    input  wire        PCSrcE,
    input  wire [31:0] PCTargetE,
    // instruction memory interface
    output wire [31:0] PCF,
    input  wire [31:0] InstrF,
    // outputs to Decode stage
    output reg  [31:0] InstrD,
    output reg  [31:0] PCD,
    output reg  [31:0] PCPlus4D
);
    wire [31:0] PCNext;
    wire [31:0] PCPlus4F;
    reg  [31:0] PCF_r;

    // Next-PC mux: 0 = PC+4, 1 = branch/jump target
    mux2 #(32) pc_mux (
        .d0 (PCPlus4F),
        .d1 (PCTargetE),
        .s  (PCSrcE),
        .y  (PCNext)
    );

    adder pc_add4 (
        .a (PCF_r),
        .b (32'd4),
        .y (PCPlus4F)
    );

    assign PCF = PCF_r;

    // ---- Program counter (enable = ~StallF) --------------------------------
    always @(posedge clk or posedge reset)
        if (reset)        PCF_r <= 32'b0;
        else if (~StallF) PCF_r <= PCNext;

    // ---- IF/ID pipeline register (hold on StallD, flush on FlushD) ---------
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            InstrD   <= 32'b0;
            PCD      <= 32'b0;
            PCPlus4D <= 32'b0;
        end else if (FlushD) begin   // synchronous flush -> inject a NOP
            InstrD   <= 32'b0;
            PCD      <= 32'b0;
            PCPlus4D <= 32'b0;
        end else if (~StallD) begin
            InstrD   <= InstrF;
            PCD      <= PCF_r;
            PCPlus4D <= PCPlus4F;
        end
    end
endmodule
