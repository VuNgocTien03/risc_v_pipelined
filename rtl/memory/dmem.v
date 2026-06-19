// =============================================================================
// dmem - Data memory (byte-enabled, word addressed)
//
//   * Asynchronous read of the addressed word
//   * Synchronous, byte-granular write (drives sb / sh / sw via 'ben')
//
//   Kept deliberately simple; for an SoC, place this behind an address decoder
//   so peripherals can share the bus.
// =============================================================================
module dmem #(
    parameter ADDR_BITS = 14                  // 2^14 bytes = 16 KiB
) (
    input  wire        clk,
    input  wire        we,
    input  wire [3:0]  ben,
    input  wire [31:0] a,
    input  wire [31:0] wd,
    output wire [31:0] rd
);
    localparam WORDS = (1 << (ADDR_BITS - 2));
    reg [31:0] RAM [0:WORDS-1];

    assign rd = RAM[a[ADDR_BITS-1:2]];

    always @(posedge clk) begin
        if (we) begin
            if (ben[0]) RAM[a[ADDR_BITS-1:2]][7:0]   <= wd[7:0];
            if (ben[1]) RAM[a[ADDR_BITS-1:2]][15:8]  <= wd[15:8];
            if (ben[2]) RAM[a[ADDR_BITS-1:2]][23:16] <= wd[23:16];
            if (ben[3]) RAM[a[ADDR_BITS-1:2]][31:24] <= wd[31:24];
        end
    end
endmodule
