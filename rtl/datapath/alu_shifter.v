//=============================================================================
// alu_shifter.v : single-cycle 8-bit barrel shifter / rotator
//
// Shift amount n = amt[2:0] (0..7). cout = last bit shifted out (shifts) or
// the bit that wrapped around (rotates). For n = 0: y = a and cout = 0.
//
// Each operation is expressed with one extra guard bit so that the carry-out
// falls out of the same shift; synthesis maps the variable shifts onto a
// log2(8) = 3-level multiplexer network (shift by 1, 2, 4).
//=============================================================================
`timescale 1ns/1ps
module alu_shifter (
    input  wire [4:0] op,
    input  wire [7:0] a,
    input  wire [2:0] amt,
    output reg  [7:0] y,
    output reg        cout
);
`include "alu_defs.vh"

    // LSL : guard bit above the MSB catches the last bit shifted out
    wire [8:0]  lsl9  = {1'b0, a} << amt;
    // LSR : guard bit below the LSB catches the last bit shifted out
    wire [8:0]  lsr9  = {a, 1'b0} >> amt;
    // ASR : same as LSR but the 9-bit value is signed, so >>> replicates a[7]
    wire [8:0]  asr9  = $signed({a, 1'b0}) >>> amt;
    // Rotates : shift a doubled copy and take the appropriate window
    wire [15:0] rol16 = {a, a} << amt;
    wire [15:0] ror16 = {a, a} >> amt;

    always @(*) begin
        case (op)
            OP_LSL : begin y = lsl9[7:0];   cout = lsl9[8];                  end
            OP_LSR : begin y = lsr9[8:1];   cout = lsr9[0];                  end
            OP_ASR : begin y = asr9[8:1];   cout = asr9[0];                  end
            OP_ROL : begin y = rol16[15:8]; cout = (amt != 3'd0) & rol16[8]; end
            OP_ROR : begin y = ror16[7:0];  cout = (amt != 3'd0) & ror16[7]; end
            default: begin y = 8'h00;       cout = 1'b0;                     end
        endcase
    end
endmodule
