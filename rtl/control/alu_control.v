//=============================================================================
// alu_control.v : control FSM (two-always-block style, Cummings)
//
//   IDLE   --start & MUL/DIV-->  PREP  --DIV & B==0-->  FINISH --> IDLE
//   IDLE   --start & other -->   EXEC  ------------------------->  IDLE
//                                PREP  --otherwise--> ITER (x8) --> FINISH
//
// start is sampled only in IDLE. busy = (state != IDLE). done is a registered
// one-cycle pulse that coincides with the return to IDLE, so a new start can
// be accepted in the same cycle that done is high.
//=============================================================================
`timescale 1ns/1ps
module alu_control (
    input  wire clk,
    input  wire rst,              // synchronous, active-high
    input  wire start,
    input  wire start_is_iter,    // decoded from the INCOMING opcode (IDLE)
    input  wire op_is_div,        // decoded from the CAPTURED opcode
    input  wire b_is_zero,        // decoded from the CAPTURED operand B
    input  wire md_last,          // final MUL/DIV iteration in progress
    output wire load_in,          // capture operands / opcode / mode
    output wire md_load,          // PREP
    output wire md_step,          // ITER
    output wire wb_exec,          // EXEC  : write single-cycle result + flags
    output wire wb_finish,        // FINISH: write MUL/DIV result + flags
    output wire busy,
    output reg  done
);
`include "alu_defs.vh"

    reg [2:0] state;
    reg [2:0] next_state;

    // ---------------- state register ----------------
    always @(posedge clk) begin
        if (rst) state <= S_IDLE;
        else     state <= next_state;
    end

    // ---------------- next-state logic ----------------
    always @(*) begin
        next_state = S_IDLE;
        case (state)
            S_IDLE   : if (start)
                           next_state = start_is_iter ? S_PREP : S_EXEC;
                       else
                           next_state = S_IDLE;
            S_EXEC   : next_state = S_IDLE;
            S_PREP   : next_state = (op_is_div & b_is_zero) ? S_FINISH : S_ITER;
            S_ITER   : next_state = md_last ? S_FINISH : S_ITER;
            S_FINISH : next_state = S_IDLE;
            default  : next_state = S_IDLE;   // recover from illegal codes
        endcase
    end

    // ---------------- control outputs (decoded from state) ----------------
    assign load_in   = (state == S_IDLE) & start;
    assign md_load   = (state == S_PREP);
    assign md_step   = (state == S_ITER);
    assign wb_exec   = (state == S_EXEC);
    assign wb_finish = (state == S_FINISH);
    assign busy      = (state != S_IDLE);

    // ---------------- registered done pulse ----------------
    always @(posedge clk) begin
        if (rst) done <= 1'b0;
        else     done <= wb_exec | wb_finish;
    end
endmodule
