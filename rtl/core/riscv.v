// =============================================================================
// riscv - 5-stage pipelined RISC-V (RV32I) core
//
//   Integrates the five pipeline stages, the Decode-stage controller and the
//   hazard unit. Memory (instruction + data) is kept external so peripherals
//   can be memory-mapped onto the data bus later.
//
//                +--------+   +--------+   +---------+   +--------+   +--------+
//        IF ---> | FETCH  |-->| DECODE |-->| EXECUTE |-->| MEMORY |-->|  WB    |
//                +--------+   +--------+   +---------+   +--------+   +--------+
//                    ^            ^            | |  ^         ^            |
//                    |            |  controller| |  | forward |            |
//                    |  hazard_unit (stall/flush/forward)     +--ReadData--+
//                    +-------------- PCSrcE / PCTargetE -------+
// =============================================================================
module riscv (
    input  wire        clk,
    input  wire        reset,
    // instruction memory
    output wire [31:0] PCF,
    input  wire [31:0] InstrF,
    // data memory / peripheral bus
    output wire [31:0] MemAddrM,
    output wire [31:0] MemWriteDataM,
    output wire [3:0]  MemByteEnM,
    output wire        MemWriteEnM,
    input  wire [31:0] ReadDataM
);
    // ---- Inter-stage wires --------------------------------------------------
    // Fetch -> Decode
    wire [31:0] InstrD, PCD, PCPlus4D;

    // Controller (Decode) outputs
    wire        RegWriteD, ALUSrcD, MemWriteD, BranchD, JumpD, JalrD;
    wire [1:0]  ResultSrcD, ExecSrcD;
    wire [2:0]  ImmSrcD;
    wire [3:0]  ALUControlD;

    // Decode -> Execute
    wire        RegWriteE, MemWriteE, JumpE, BranchE, ALUSrcE, JalrE;
    wire [1:0]  ResultSrcE, ExecSrcE;
    wire [3:0]  ALUControlE;
    wire [2:0]  funct3E;
    wire [31:0] RD1E, RD2E, PCE, ImmExtE, PCPlus4E;
    wire [4:0]  Rs1E, Rs2E, RdE;
    wire [4:0]  Rs1D, Rs2D;

    // Execute -> Memory / redirect / forward source
    wire        PCSrcE;
    wire [31:0] PCTargetE;
    wire        RegWriteM, MemWriteM_unused;
    wire [1:0]  ResultSrcM;
    wire [2:0]  funct3M;
    wire [31:0] ALUResultM, WriteDataM, PCPlus4M;
    wire [4:0]  RdM;

    // Memory -> Writeback
    wire        RegWriteW;
    wire [1:0]  ResultSrcW;
    wire [31:0] ALUResultW, ReadDataW, PCPlus4W;
    wire [4:0]  RdW;

    // Writeback -> Decode/Execute
    wire [31:0] ResultW;

    // Hazard control
    wire [1:0]  ForwardAE, ForwardBE;
    wire        StallF, StallD, FlushD, FlushE;

    // =========================================================================
    //  STAGE 1 : FETCH
    // =========================================================================
    fetch_stage u_fetch (
        .clk (clk), .reset (reset),
        .StallF (StallF), .StallD (StallD), .FlushD (FlushD),
        .PCSrcE (PCSrcE), .PCTargetE (PCTargetE),
        .PCF (PCF), .InstrF (InstrF),
        .InstrD (InstrD), .PCD (PCD), .PCPlus4D (PCPlus4D)
    );

    // =========================================================================
    //  Decode-stage control unit
    // =========================================================================
    controller u_ctrl (
        .op         (InstrD[6:0]),
        .funct3     (InstrD[14:12]),
        .funct7b5   (InstrD[30]),
        .RegWrite   (RegWriteD),
        .ImmSrc     (ImmSrcD),
        .ALUSrc     (ALUSrcD),
        .MemWrite   (MemWriteD),
        .ResultSrc  (ResultSrcD),
        .Branch     (BranchD),
        .ALUControl (ALUControlD),
        .Jump       (JumpD),
        .Jalr       (JalrD),
        .ExecSrc    (ExecSrcD)
    );

    // =========================================================================
    //  STAGE 2 : DECODE
    // =========================================================================
    decode_stage u_decode (
        .clk (clk), .reset (reset), .FlushE (FlushE),
        .InstrD (InstrD), .PCD (PCD), .PCPlus4D (PCPlus4D),
        .ResultW (ResultW), .RegWriteW (RegWriteW), .RdW (RdW),
        // control in
        .RegWriteD (RegWriteD), .ResultSrcD (ResultSrcD), .MemWriteD (MemWriteD),
        .JumpD (JumpD), .BranchD (BranchD), .ALUControlD (ALUControlD),
        .ALUSrcD (ALUSrcD), .JalrD (JalrD), .ExecSrcD (ExecSrcD), .ImmSrcD (ImmSrcD),
        // control/data out (E)
        .RegWriteE (RegWriteE), .ResultSrcE (ResultSrcE), .MemWriteE (MemWriteE),
        .JumpE (JumpE), .BranchE (BranchE), .ALUControlE (ALUControlE),
        .ALUSrcE (ALUSrcE), .JalrE (JalrE), .ExecSrcE (ExecSrcE), .funct3E (funct3E),
        .RD1E (RD1E), .RD2E (RD2E), .PCE (PCE), .ImmExtE (ImmExtE), .PCPlus4E (PCPlus4E),
        .Rs1E (Rs1E), .Rs2E (Rs2E), .RdE (RdE),
        .Rs1D (Rs1D), .Rs2D (Rs2D)
    );

    // =========================================================================
    //  STAGE 3 : EXECUTE
    // =========================================================================
    execute_stage u_execute (
        .clk (clk), .reset (reset),
        .RegWriteE (RegWriteE), .ResultSrcE (ResultSrcE), .MemWriteE (MemWriteE),
        .JumpE (JumpE), .BranchE (BranchE), .ALUControlE (ALUControlE),
        .ALUSrcE (ALUSrcE), .JalrE (JalrE), .ExecSrcE (ExecSrcE), .funct3E (funct3E),
        .RD1E (RD1E), .RD2E (RD2E), .PCE (PCE), .ImmExtE (ImmExtE), .PCPlus4E (PCPlus4E),
        .RdE (RdE),
        .ForwardAE (ForwardAE), .ForwardBE (ForwardBE),
        .ALUResultM_fwd (ALUResultM), .ResultW (ResultW),
        .PCSrcE (PCSrcE), .PCTargetE (PCTargetE),
        .RegWriteM (RegWriteM), .ResultSrcM (ResultSrcM), .MemWriteM (MemWriteM_unused),
        .funct3M (funct3M), .ALUResultM (ALUResultM), .WriteDataM (WriteDataM),
        .PCPlus4M (PCPlus4M), .RdM (RdM)
    );

    // =========================================================================
    //  STAGE 4 : MEMORY
    // =========================================================================
    memory_stage u_memory (
        .clk (clk), .reset (reset),
        .RegWriteM (RegWriteM), .ResultSrcM (ResultSrcM), .MemWriteM (MemWriteM_unused),
        .funct3M (funct3M), .ALUResultM (ALUResultM), .WriteDataM (WriteDataM),
        .PCPlus4M (PCPlus4M), .RdM (RdM),
        .MemAddrM (MemAddrM), .MemWriteDataM (MemWriteDataM),
        .MemByteEnM (MemByteEnM), .MemWriteEnM (MemWriteEnM), .ReadDataM (ReadDataM),
        .RegWriteW (RegWriteW), .ResultSrcW (ResultSrcW),
        .ALUResultW (ALUResultW), .ReadDataW (ReadDataW), .PCPlus4W (PCPlus4W),
        .RdW (RdW)
    );

    // =========================================================================
    //  STAGE 5 : WRITEBACK
    // =========================================================================
    writeback_stage u_writeback (
        .ResultSrcW (ResultSrcW),
        .ALUResultW (ALUResultW), .ReadDataW (ReadDataW), .PCPlus4W (PCPlus4W),
        .ResultW (ResultW)
    );

    // =========================================================================
    //  Hazard unit
    // =========================================================================
    hazard_unit u_hazard (
        .Rs1D (Rs1D), .Rs2D (Rs2D),
        .Rs1E (Rs1E), .Rs2E (Rs2E), .RdE (RdE),
        .RdM (RdM), .RdW (RdW),
        .RegWriteM (RegWriteM), .RegWriteW (RegWriteW),
        .ResultSrcE (ResultSrcE), .PCSrcE (PCSrcE),
        .ForwardAE (ForwardAE), .ForwardBE (ForwardBE),
        .StallF (StallF), .StallD (StallD), .FlushD (FlushD), .FlushE (FlushE)
    );
endmodule
