// =============================================================================
// top - SoC top level
//
//   Connects the pipelined RISC-V core to instruction and data memories.
//   This is the natural place to add an address decoder and memory-mapped
//   peripherals (UART, GPIO, timers, ...) on the data bus later on.
//
//   The MemWriteEnM / MemAddrM / MemWriteDataM signals are exposed so a
//   testbench can observe committed stores (e.g. the textbook self-check).
// =============================================================================
module top #(
    parameter IMEM_FILE = "program.mem"
) (
    input  wire        clk,
    input  wire        reset,
    // exposed for verification / debug
    output wire [31:0] MemAddrM,
    output wire [31:0] MemWriteDataM,
    output wire        MemWriteEnM
);
    wire [31:0] PCF, InstrF, ReadDataM;
    wire [3:0]  MemByteEnM;

    riscv core (
        .clk (clk), .reset (reset),
        .PCF (PCF), .InstrF (InstrF),
        .MemAddrM (MemAddrM), .MemWriteDataM (MemWriteDataM),
        .MemByteEnM (MemByteEnM), .MemWriteEnM (MemWriteEnM),
        .ReadDataM (ReadDataM)
    );

    imem #(.MEM_FILE(IMEM_FILE)) u_imem (
        .a  (PCF),
        .rd (InstrF)
    );

    dmem u_dmem (
        .clk (clk),
        .we  (MemWriteEnM),
        .ben (MemByteEnM),
        .a   (MemAddrM),
        .wd  (MemWriteDataM),
        .rd  (ReadDataM)
    );
endmodule
