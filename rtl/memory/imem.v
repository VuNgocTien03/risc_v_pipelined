// =============================================================================
// imem - Instruction memory (read-only, word addressed)
//
//   Simple behavioral ROM initialised from a hex file. Replace with a synthesis
//   /technology-specific memory (or a boot ROM + bus) for layout.
// =============================================================================
module imem #(
    parameter ADDR_BITS = 12,                 // 2^12 bytes = 4 KiB
    parameter MEM_FILE   = "program.mem"
) (
    input  wire [31:0] a,
    output wire [31:0] rd
);
    localparam WORDS = (1 << (ADDR_BITS - 2));
    reg [31:0] RAM [0:WORDS-1];

    // Initialise the ROM from a hex file for simulation only. Under synthesis
    // (SYNTHESIS defined) the file path is unavailable/meaningless, so skip it.
`ifndef SYNTHESIS
    initial begin
        $readmemh(MEM_FILE, RAM);
    end
`endif

    // word aligned; ignore byte offset bits [1:0]
    assign rd = RAM[a[ADDR_BITS-1:2]];
endmodule
