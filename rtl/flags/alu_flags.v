//=============================================================================
// alu_flags.v : next-value logic for the status flags (combinational)
//
// Evaluated on the value about to be written into the result register.
//   ADD/SUB/INC/DEC : Z,N from result[7:0]; C = carry/borrow; V = signed ovf
//   MUL             : Z,N from the 16-bit product; C = V = "does not fit in
//                     8 bits" (unsigned: hi != 0, signed: hi != sign-ext(lo))
//   DIV             : Z,N from the quotient; C = 0; V = -128/-1 in signed mode
//                     DBZ = divisor was zero
//   logic           : Z,N; C = V = 0
//   shift / rotate  : Z,N; C = shifter carry-out; V = 0
//   illegal opcode  : all flags 0
//=============================================================================
`timescale 1ns/1ps
module alu_flags (
    input  wire [4:0]  op,
    input  wire        signed_mode,
    input  wire [15:0] res,
    input  wire        as_cb,
    input  wire        as_ovf,
    input  wire        sh_cout,
    input  wire        div_by_zero,
    input  wire        div_ovf,
    output reg         z,
    output reg         c,
    output reg         n,
    output reg         v,
    output reg         dbz
);
`include "alu_defs.vh"

    always @(*) begin
        z   = 1'b0;
        c   = 1'b0;
        n   = 1'b0;
        v   = 1'b0;
        dbz = 1'b0;
        case (op)
            OP_ADD, OP_SUB, OP_INC, OP_DEC : begin
                z = (res[7:0] == 8'h00);
                n = res[7];
                c = as_cb;
                v = as_ovf;
            end
            OP_MUL : begin
                z = (res == 16'h0000);
                n = res[15];
                c = signed_mode ? (res[15:8] != {8{res[7]}})
                                : (res[15:8] != 8'h00);
                v = c;
            end
            OP_DIV : begin
                z   = (res[7:0] == 8'h00);
                n   = res[7];
                v   = div_ovf & ~div_by_zero;
                dbz = div_by_zero;
            end
            OP_AND, OP_OR, OP_XOR, OP_NOT, OP_NAND, OP_NOR, OP_XNOR : begin
                z = (res[7:0] == 8'h00);
                n = res[7];
            end
            OP_LSL, OP_LSR, OP_ASR, OP_ROL, OP_ROR : begin
                z = (res[7:0] == 8'h00);
                n = res[7];
                c = sh_cout;
            end
            default : begin
                // illegal opcode: every flag stays 0
            end
        endcase
    end
endmodule
