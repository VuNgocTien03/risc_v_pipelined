// =============================================================================
// STAGE 3 : EXECUTE (EX)
//
//   * Operand forwarding muxes (from MEM and WB)
//   * ALU
//   * Branch condition evaluation + branch/jump target generation
//   * Execute-stage result mux (ALU result / lui immediate / auipc PC+imm)
//   * EX/MEM pipeline register
//
//   The branch/jump redirect (PCSrcE, PCTargetE) is fed back to Fetch.
//   ALUResultM is fed back to the forwarding muxes (MEM-stage source).
// =============================================================================
module execute_stage (
    input  wire        clk,
    input  wire        reset,
    // control/data from Decode (E)
    input  wire        RegWriteE,
    input  wire [1:0]  ResultSrcE,
    input  wire        MemWriteE,
    input  wire        JumpE,
    input  wire        BranchE,
    input  wire [3:0]  ALUControlE,
    input  wire        ALUSrcE,
    input  wire        JalrE,
    input  wire [1:0]  ExecSrcE,
    input  wire [2:0]  funct3E,
    input  wire [31:0] RD1E,
    input  wire [31:0] RD2E,
    input  wire [31:0] PCE,
    input  wire [31:0] ImmExtE,
    input  wire [31:0] PCPlus4E,
    input  wire [4:0]  RdE,
    // forwarding
    input  wire [1:0]  ForwardAE,
    input  wire [1:0]  ForwardBE,
    input  wire [31:0] ALUResultM_fwd, // forwarded value from MEM stage
    input  wire [31:0] ResultW,        // forwarded value from WB stage
    // redirect to Fetch
    output wire        PCSrcE,
    output wire [31:0] PCTargetE,
    // control/data to Memory (M) - registered
    output reg         RegWriteM,
    output reg  [1:0]  ResultSrcM,
    output reg         MemWriteM,
    output reg  [2:0]  funct3M,
    output reg  [31:0] ALUResultM,
    output reg  [31:0] WriteDataM,
    output reg  [31:0] PCPlus4M,
    output reg  [4:0]  RdM
);
    wire [31:0] SrcAE;        // forwarded rs1
    wire [31:0] WriteDataE;   // forwarded rs2 (also store data)
    wire [31:0] SrcBE;        // ALU 2nd operand
    wire [31:0] ALUResultE;
    wire [31:0] PCPlusImmE;
    wire [31:0] ExecResultE;
    wire        ZeroE;
    wire        BranchTakenE;

    // ---- Operand forwarding -------------------------------------------------
    mux3 #(32) fwd_a (
        .d0 (RD1E), .d1 (ResultW), .d2 (ALUResultM_fwd),
        .s  (ForwardAE), .y (SrcAE)
    );
    mux3 #(32) fwd_b (
        .d0 (RD2E), .d1 (ResultW), .d2 (ALUResultM_fwd),
        .s  (ForwardBE), .y (WriteDataE)
    );

    // ALU 2nd operand: register (rs2) or immediate
    mux2 #(32) src_b_mux (
        .d0 (WriteDataE), .d1 (ImmExtE), .s (ALUSrcE), .y (SrcBE)
    );

    alu alu_i (
        .a (SrcAE), .b (SrcBE), .alucontrol (ALUControlE),
        .result (ALUResultE), .zero (ZeroE)
    );

    branch_unit bu (
        .a (SrcAE), .b (WriteDataE), .funct3 (funct3E), .taken (BranchTakenE)
    );

    // PC + immediate (branch/jal target; also auipc result)
    adder pc_target_add (
        .a (PCE), .b (ImmExtE), .y (PCPlusImmE)
    );

    // jalr target = (rs1 + imm) with LSB cleared, per RISC-V spec
    assign PCTargetE = JalrE ? (ALUResultE & ~32'b1) : PCPlusImmE;
    assign PCSrcE    = JumpE | (BranchE & BranchTakenE);

    // Execute-stage result select: 00 ALU, 01 immediate (lui), 10 PC+imm (auipc)
    mux3 #(32) exec_mux (
        .d0 (ALUResultE), .d1 (ImmExtE), .d2 (PCPlusImmE),
        .s  (ExecSrcE), .y (ExecResultE)
    );

    // ---- EX/MEM pipeline register ------------------------------------------
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            RegWriteM  <= 1'b0;
            ResultSrcM <= 2'b00;
            MemWriteM  <= 1'b0;
            funct3M    <= 3'b000;
            ALUResultM <= 32'b0;
            WriteDataM <= 32'b0;
            PCPlus4M   <= 32'b0;
            RdM        <= 5'b0;
        end else begin
            RegWriteM  <= RegWriteE;
            ResultSrcM <= ResultSrcE;
            MemWriteM  <= MemWriteE;
            funct3M    <= funct3E;
            ALUResultM <= ExecResultE;
            WriteDataM <= WriteDataE;
            PCPlus4M   <= PCPlus4E;
            RdM        <= RdE;
        end
    end
endmodule
