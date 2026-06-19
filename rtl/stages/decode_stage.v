// =============================================================================
// STAGE 2 : DECODE (ID)
//
//   * Register file read (write port driven from Writeback)
//   * Immediate extension
//   * Source/destination register addresses extracted for the hazard unit
//   * ID/EX pipeline register (cleared on FlushE) carrying both data and the
//     control signals produced by the controller.
// =============================================================================
module decode_stage (
    input  wire        clk,
    input  wire        reset,
    input  wire        FlushE,
    // from Fetch
    input  wire [31:0] InstrD,
    input  wire [31:0] PCD,
    input  wire [31:0] PCPlus4D,
    // writeback (register file write port + WB forwarding source)
    input  wire [31:0] ResultW,
    input  wire        RegWriteW,
    input  wire [4:0]  RdW,
    // control signals (Decode) from the controller
    input  wire        RegWriteD,
    input  wire [1:0]  ResultSrcD,
    input  wire        MemWriteD,
    input  wire        JumpD,
    input  wire        BranchD,
    input  wire [3:0]  ALUControlD,
    input  wire        ALUSrcD,
    input  wire        JalrD,
    input  wire [1:0]  ExecSrcD,
    input  wire [2:0]  ImmSrcD,
    // control/data outputs (Execute) - registered
    output reg         RegWriteE,
    output reg  [1:0]  ResultSrcE,
    output reg         MemWriteE,
    output reg         JumpE,
    output reg         BranchE,
    output reg  [3:0]  ALUControlE,
    output reg         ALUSrcE,
    output reg         JalrE,
    output reg  [1:0]  ExecSrcE,
    output reg  [2:0]  funct3E,
    output reg  [31:0] RD1E,
    output reg  [31:0] RD2E,
    output reg  [31:0] PCE,
    output reg  [31:0] ImmExtE,
    output reg  [31:0] PCPlus4E,
    output reg  [4:0]  Rs1E,
    output reg  [4:0]  Rs2E,
    output reg  [4:0]  RdE,
    // to hazard unit
    output wire [4:0]  Rs1D,
    output wire [4:0]  Rs2D
);
    wire [31:0] RD1D, RD2D, ImmExtD;

    assign Rs1D = InstrD[19:15];
    assign Rs2D = InstrD[24:20];
    wire [4:0] RdD    = InstrD[11:7];
    wire [2:0] funct3D = InstrD[14:12];

    regfile u_rf (
        .clk (clk),
        .we3 (RegWriteW),
        .a1  (InstrD[19:15]),
        .a2  (InstrD[24:20]),
        .a3  (RdW),
        .wd3 (ResultW),
        .rd1 (RD1D),
        .rd2 (RD2D)
    );

    extend ext (
        .instr  (InstrD[31:7]),
        .immsrc (ImmSrcD),
        .immext (ImmExtD)
    );

    // ---- ID/EX pipeline register (clears to a NOP on FlushE) ---------------
    //  Async reset is kept as the sole top-level `if (reset)` branch so tools
    //  can infer a clean async-reset FF; FlushE is a synchronous clear below.
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            RegWriteE   <= 1'b0;
            ResultSrcE  <= 2'b00;
            MemWriteE   <= 1'b0;
            JumpE       <= 1'b0;
            BranchE     <= 1'b0;
            ALUControlE <= 4'b0000;
            ALUSrcE     <= 1'b0;
            JalrE       <= 1'b0;
            ExecSrcE    <= 2'b00;
            funct3E     <= 3'b000;
            RD1E        <= 32'b0;
            RD2E        <= 32'b0;
            PCE         <= 32'b0;
            ImmExtE     <= 32'b0;
            PCPlus4E    <= 32'b0;
            Rs1E        <= 5'b0;
            Rs2E        <= 5'b0;
            RdE         <= 5'b0;
        end else if (FlushE) begin   // synchronous flush -> inject a NOP
            RegWriteE   <= 1'b0;
            ResultSrcE  <= 2'b00;
            MemWriteE   <= 1'b0;
            JumpE       <= 1'b0;
            BranchE     <= 1'b0;
            ALUControlE <= 4'b0000;
            ALUSrcE     <= 1'b0;
            JalrE       <= 1'b0;
            ExecSrcE    <= 2'b00;
            funct3E     <= 3'b000;
            RD1E        <= 32'b0;
            RD2E        <= 32'b0;
            PCE         <= 32'b0;
            ImmExtE     <= 32'b0;
            PCPlus4E    <= 32'b0;
            Rs1E        <= 5'b0;
            Rs2E        <= 5'b0;
            RdE         <= 5'b0;
        end else begin
            RegWriteE   <= RegWriteD;
            ResultSrcE  <= ResultSrcD;
            MemWriteE   <= MemWriteD;
            JumpE       <= JumpD;
            BranchE     <= BranchD;
            ALUControlE <= ALUControlD;
            ALUSrcE     <= ALUSrcD;
            JalrE       <= JalrD;
            ExecSrcE    <= ExecSrcD;
            funct3E     <= funct3D;
            RD1E        <= RD1D;
            RD2E        <= RD2D;
            PCE         <= PCD;
            ImmExtE     <= ImmExtD;
            PCPlus4E    <= PCPlus4D;
            Rs1E        <= Rs1D;
            Rs2E        <= Rs2D;
            RdE         <= RdD;
        end
    end
endmodule
