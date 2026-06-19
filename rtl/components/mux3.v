// =============================================================================
// mux3 - Parameterized 3-to-1 multiplexer
//   s = 00 -> d0,  s = 01 -> d1,  s = 10 -> d2
// =============================================================================
module mux3 #(parameter WIDTH = 32) (
    input  wire [WIDTH-1:0] d0,
    input  wire [WIDTH-1:0] d1,
    input  wire [WIDTH-1:0] d2,
    input  wire [1:0]       s,
    output wire [WIDTH-1:0] y
);
    assign y = s[1] ? d2 : (s[0] ? d1 : d0);
endmodule
