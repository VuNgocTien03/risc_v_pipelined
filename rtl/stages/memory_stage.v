// =============================================================================
// STAGE 4 : MEMORY (MEM)
//
//   * Drives the data-memory interface (address = ALU result)
//   * Store alignment: builds byte-write strobes + shifted write data for
//     sb / sh / sw based on funct3 and address[1:0]
//   * Load alignment/extension: selects and sign/zero-extends the read word
//     for lb / lh / lw / lbu / lhu
//   * MEM/WB pipeline register
//
//   The data memory itself is external (in the SoC top) so peripherals can be
//   memory-mapped onto the same bus later.
// =============================================================================
module memory_stage (
    input  wire        clk,
    input  wire        reset,
    // from Execute (M)
    input  wire        RegWriteM,
    input  wire [1:0]  ResultSrcM,
    input  wire        MemWriteM,
    input  wire [2:0]  funct3M,
    input  wire [31:0] ALUResultM,
    input  wire [31:0] WriteDataM,
    input  wire [31:0] PCPlus4M,
    input  wire [4:0]  RdM,
    // data-memory interface
    output wire [31:0] MemAddrM,
    output wire [31:0] MemWriteDataM,
    output wire [3:0]  MemByteEnM,
    output wire        MemWriteEnM,
    input  wire [31:0] ReadDataM,
    // to Writeback (W) - registered
    output reg         RegWriteW,
    output reg  [1:0]  ResultSrcW,
    output reg  [31:0] ALUResultW,
    output reg  [31:0] ReadDataW,
    output reg  [31:0] PCPlus4W,
    output reg  [4:0]  RdW
);
    wire [1:0] off = ALUResultM[1:0];

    // ---- Store alignment ----------------------------------------------------
    reg [31:0] store_data;
    reg [3:0]  byte_en;
    always @(*) begin
        case (funct3M)
            3'b000: begin // sb
                store_data = {4{WriteDataM[7:0]}};
                byte_en    = 4'b0001 << off;
            end
            3'b001: begin // sh
                store_data = {2{WriteDataM[15:0]}};
                byte_en    = off[1] ? 4'b1100 : 4'b0011;
            end
            3'b010: begin // sw
                store_data = WriteDataM;
                byte_en    = 4'b1111;
            end
            default: begin
                store_data = WriteDataM;
                byte_en    = 4'b0000;
            end
        endcase
    end

    assign MemAddrM      = ALUResultM;
    assign MemWriteEnM   = MemWriteM;
    assign MemWriteDataM = store_data;
    assign MemByteEnM    = MemWriteM ? byte_en : 4'b0000;

    // ---- Load alignment / extension ----------------------------------------
    reg  [7:0]  byte_sel;
    wire [15:0] half_sel = off[1] ? ReadDataM[31:16] : ReadDataM[15:0];
    reg  [31:0] load_data;
    always @(*) begin
        case (off)
            2'b00: byte_sel = ReadDataM[7:0];
            2'b01: byte_sel = ReadDataM[15:8];
            2'b10: byte_sel = ReadDataM[23:16];
            2'b11: byte_sel = ReadDataM[31:24];
        endcase
        case (funct3M)
            3'b000: load_data = {{24{byte_sel[7]}},  byte_sel};  // lb
            3'b001: load_data = {{16{half_sel[15]}}, half_sel};  // lh
            3'b010: load_data = ReadDataM;                       // lw
            3'b100: load_data = {24'b0, byte_sel};               // lbu
            3'b101: load_data = {16'b0, half_sel};               // lhu
            default: load_data = ReadDataM;
        endcase
    end

    // ---- MEM/WB pipeline register ------------------------------------------
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            RegWriteW  <= 1'b0;
            ResultSrcW <= 2'b00;
            ALUResultW <= 32'b0;
            ReadDataW  <= 32'b0;
            PCPlus4W   <= 32'b0;
            RdW        <= 5'b0;
        end else begin
            RegWriteW  <= RegWriteM;
            ResultSrcW <= ResultSrcM;
            ALUResultW <= ALUResultM;
            ReadDataW  <= load_data;
            PCPlus4W   <= PCPlus4M;
            RdW        <= RdM;
        end
    end
endmodule
