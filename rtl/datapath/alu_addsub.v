//=============================================================================
// alu_addsub.v : the ONE shared W-bit adder/subtractor of the design
//
// Used by ADD, SUB, INC, DEC (EXEC state) and by every MUL/DIV iteration
// (ITER state). Operand selection is done outside this module.
//
//   sub = 0 : sum = x + y              cb = carry-out
//   sub = 1 : sum = x + ~y + 1 = x - y cb = borrow-out (1 when x < y unsigned)
//   ovf     : two's-complement overflow of the operation actually performed
//=============================================================================
`timescale 1ns/1ps
module alu_addsub #(
    parameter W = 8
) (
    input  wire [W-1:0] x,
    input  wire [W-1:0] y,
    input  wire         sub,
    output wire [W-1:0] sum,
    output wire         cb,
    output wire         ovf
);
    // Subtraction = addition of the one's complement plus a carry-in of 1
    wire [W-1:0] y_eff = y ^ {W{sub}};
    wire [W:0]   full  = {1'b0, x} + {1'b0, y_eff} + {{W{1'b0}}, sub};

    assign sum = full[W-1:0];
    // Raw carry-out of x + ~y + 1 is NOT-borrow, so invert it for subtraction
    assign cb  = full[W] ^ sub;
    // Overflow: both addends have the same sign and the sum's sign differs
    assign ovf = (x[W-1] == y_eff[W-1]) && (sum[W-1] != x[W-1]);
endmodule
