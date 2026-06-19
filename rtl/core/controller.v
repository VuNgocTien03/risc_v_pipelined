// =============================================================================
// controller - Decode-stage control unit
//
//   Wraps the main decoder and the ALU decoder. All produced signals belong to
//   the Decode stage; they are subsequently registered through the pipeline
//   (ID/EX, EX/MEM, MEM/WB) inside the stage modules.
// =============================================================================
module controller (
    input  wire [6:0] op,
    input  wire [2:0] funct3,
    input  wire       funct7b5,
    output wire       RegWrite,
    output wire [2:0] ImmSrc,
    output wire       ALUSrc,
    output wire       MemWrite,
    output wire [1:0] ResultSrc,
    output wire       Branch,
    output wire [3:0] ALUControl,
    output wire       Jump,
    output wire       Jalr,
    output wire [1:0] ExecSrc
);
    wire [1:0] ALUOp;

    main_decoder md (
        .op        (op),
        .RegWrite  (RegWrite),
        .ImmSrc    (ImmSrc),
        .ALUSrc    (ALUSrc),
        .MemWrite  (MemWrite),
        .ResultSrc (ResultSrc),
        .Branch    (Branch),
        .ALUOp     (ALUOp),
        .Jump      (Jump),
        .Jalr      (Jalr),
        .ExecSrc   (ExecSrc)
    );

    alu_decoder ad (
        .opb5       (op[5]),
        .funct3     (funct3),
        .funct7b5   (funct7b5),
        .ALUOp      (ALUOp),
        .ALUControl (ALUControl)
    );
endmodule
