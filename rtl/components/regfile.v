// =============================================================================
// regfile - 32 x 32-bit RISC-V register file
//
//   * Two asynchronous read ports (rd1, rd2)
//   * One synchronous write port (wd3, enabled by we3)
//   * Register x0 is hardwired to 0
//
//   The write port is clocked on the NEGATIVE edge. In the 5-stage pipeline a
//   register is written in the Writeback stage and may be read in the Decode
//   stage of a 3-instructions-later instruction. Writing on the falling edge
//   (write in the first half of the cycle, read in the second half) guarantees
//   the decode read observes the freshly written value, matching the textbook
//   pipelined design. Closer hazards (MEM->EX, WB->EX) are handled by the
//   hazard unit's forwarding.
// =============================================================================
module regfile (
    input  wire        clk,
    input  wire        we3,
    input  wire [4:0]  a1,
    input  wire [4:0]  a2,
    input  wire [4:0]  a3,
    input  wire [31:0] wd3,
    output wire [31:0] rd1,
    output wire [31:0] rd2
);
    reg [31:0] rf [31:0];

    always @(negedge clk)
        if (we3 && (a3 != 5'b0))
            rf[a3] <= wd3;

    assign rd1 = (a1 != 5'b0) ? rf[a1] : 32'b0;
    assign rd2 = (a2 != 5'b0) ? rf[a2] : 32'b0;
endmodule
