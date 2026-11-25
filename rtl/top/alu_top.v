//=============================================================================
// alu_top.v : 8-bit sequential ALU, top level
//
// Handshake
//   * start is sampled only when busy = 0 (IDLE). Inputs need to be valid
//     only in the cycle start is sampled.
//   * busy = 1 from the cycle after acceptance until the result is written.
//   * done = 1 for exactly one cycle; result/flags are valid from then on and
//     are held until the next transaction completes or rst.
//   * start while busy is ignored (not queued).
//   * rst is synchronous and active-high; it aborts any operation (no done).
//
// Latency (accepting edge -> edge that raises done)
//   single-cycle ops : 1     MUL, DIV : 10     DIV by zero : 2
//=============================================================================
`timescale 1ns/1ps
module alu_top (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    input  wire [7:0]  operand_a,
    input  wire [7:0]  operand_b,
    input  wire [4:0]  opcode,
    input  wire        signed_mode,
    output wire [15:0] result,
    output wire [7:0]  quotient,       // = result[7:0]  (meaningful after DIV)
    output wire [7:0]  remainder,      // = result[15:8] (meaningful after DIV)
    output wire        busy,
    output wire        done,
    output wire        zero_flag,
    output wire        carry_flag,
    output wire        negative_flag,
    output wire        overflow_flag,
    output wire        divide_by_zero,
    output wire        illegal_op
);
    wire load_in, md_load, md_step, wb_exec, wb_finish;
    wire start_is_iter, op_is_div, b_is_zero, md_last;

    alu_control u_control (
        .clk           (clk),
        .rst           (rst),
        .start         (start),
        .start_is_iter (start_is_iter),
        .op_is_div     (op_is_div),
        .b_is_zero     (b_is_zero),
        .md_last       (md_last),
        .load_in       (load_in),
        .md_load       (md_load),
        .md_step       (md_step),
        .wb_exec       (wb_exec),
        .wb_finish     (wb_finish),
        .busy          (busy),
        .done          (done)
    );

    alu_datapath u_datapath (
        .clk            (clk),
        .rst            (rst),
        .operand_a      (operand_a),
        .operand_b      (operand_b),
        .opcode         (opcode),
        .signed_mode    (signed_mode),
        .load_in        (load_in),
        .md_load        (md_load),
        .md_step        (md_step),
        .wb_exec        (wb_exec),
        .wb_finish      (wb_finish),
        .start_is_iter  (start_is_iter),
        .op_is_div      (op_is_div),
        .b_is_zero      (b_is_zero),
        .md_last        (md_last),
        .result         (result),
        .zero_flag      (zero_flag),
        .carry_flag     (carry_flag),
        .negative_flag  (negative_flag),
        .overflow_flag  (overflow_flag),
        .divide_by_zero (divide_by_zero),
        .illegal_op     (illegal_op)
    );

    assign quotient  = result[7:0];
    assign remainder = result[15:8];
endmodule
