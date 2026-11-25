//=============================================================================
// alu_logic.v : 8-bit bitwise logic unit (purely combinational)
//=============================================================================
`timescale 1ns/1ps
module alu_logic (
    input  wire [4:0] op,
    input  wire [7:0] a,
    input  wire [7:0] b,
    output reg  [7:0] y
);
`include "alu_defs.vh"

    always @(*) begin
        case (op)
            OP_AND  : y = a & b;
            OP_OR   : y = a | b;
            OP_XOR  : y = a ^ b;
            OP_NOT  : y = ~a;          // unary: operand B is ignored
            OP_NAND : y = ~(a & b);
            OP_NOR  : y = ~(a | b);
            OP_XNOR : y = ~(a ^ b);
            default : y = 8'h00;
        endcase
    end
endmodule
