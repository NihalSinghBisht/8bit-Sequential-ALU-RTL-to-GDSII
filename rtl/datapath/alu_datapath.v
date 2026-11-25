//=============================================================================
// alu_datapath.v : input registers, functional units, result/flag registers
//
// Contains exactly one adder (alu_addsub). Its operands come from the
// single-cycle path (A, B / constant 1) or, during ITER, from alu_muldiv.
//=============================================================================
`timescale 1ns/1ps
module alu_datapath (
    input  wire        clk,
    input  wire        rst,
    // external operands (sampled only when load_in = 1)
    input  wire [7:0]  operand_a,
    input  wire [7:0]  operand_b,
    input  wire [4:0]  opcode,
    input  wire        signed_mode,
    // control from alu_control
    input  wire        load_in,
    input  wire        md_load,
    input  wire        md_step,
    input  wire        wb_exec,
    input  wire        wb_finish,
    // status to alu_control
    output wire        start_is_iter,
    output wire        op_is_div,
    output wire        b_is_zero,
    output wire        md_last,
    // registered outputs
    output reg  [15:0] result,
    output reg         zero_flag,
    output reg         carry_flag,
    output reg         negative_flag,
    output reg         overflow_flag,
    output reg         divide_by_zero,
    output reg         illegal_op
);
`include "alu_defs.vh"

    // ======================= input registers =======================
    reg [7:0] a_r;
    reg [7:0] b_r;
    reg [4:0] op_r;
    reg       sm_r;

    always @(posedge clk) begin
        if (rst) begin
            a_r  <= 8'h00;
            b_r  <= 8'h00;
            op_r <= 5'b00000;
            sm_r <= 1'b0;
        end else if (load_in) begin
            a_r  <= operand_a;
            b_r  <= operand_b;
            op_r <= opcode;
            sm_r <= signed_mode;
        end
    end

    // ======================= decode =======================
    assign start_is_iter = (opcode == OP_MUL) || (opcode == OP_DIV);
    assign op_is_div     = (op_r == OP_DIV);
    assign b_is_zero     = (b_r == 8'h00);

    wire op_inc_dec = (op_r == OP_INC) || (op_r == OP_DEC);
    wire op_sub_lk  = (op_r == OP_SUB) || (op_r == OP_DEC);

    // ======================= iterative MUL/DIV unit =======================
    wire [7:0]  md_x;
    wire [7:0]  md_y;
    wire        md_sub;
    wire [15:0] md_prod;
    wire [7:0]  md_quo;
    wire [7:0]  md_rem;

    // ======================= shared adder =======================
    wire [7:0] as_x   = md_step ? md_x   : a_r;
    wire [7:0] as_y   = md_step ? md_y   : (op_inc_dec ? 8'h01 : b_r);
    wire       as_sub = md_step ? md_sub : op_sub_lk;
    wire [7:0] as_sum;
    wire       as_cb;
    wire       as_ovf;

    alu_addsub #(.W(8)) u_addsub (
        .x   (as_x),
        .y   (as_y),
        .sub (as_sub),
        .sum (as_sum),
        .cb  (as_cb),
        .ovf (as_ovf)
    );

    alu_muldiv #(.W(8), .CW(3)) u_muldiv (
        .clk         (clk),
        .rst         (rst),
        .load        (md_load),
        .step        (md_step),
        .is_div      (op_is_div),
        .signed_mode (sm_r),
        .a           (a_r),
        .b           (b_r),
        .as_x        (md_x),
        .as_y        (md_y),
        .as_sub      (md_sub),
        .as_sum      (as_sum),
        .as_cb       (as_cb),
        .last        (md_last),
        .product     (md_prod),
        .quotient    (md_quo),
        .remainder   (md_rem)
    );

    // ======================= logic and shift units =======================
    wire [7:0] lg_y;
    wire [7:0] sh_y;
    wire       sh_c;

    alu_logic u_logic (
        .op (op_r),
        .a  (a_r),
        .b  (b_r),
        .y  (lg_y)
    );

    alu_shifter u_shifter (
        .op   (op_r),
        .a    (a_r),
        .amt  (b_r[2:0]),
        .y    (sh_y),
        .cout (sh_c)
    );

    // ======================= result selection =======================
    reg [15:0] exec_res;
    reg        op_legal;

    always @(*) begin
        case (op_r)
            OP_ADD, OP_SUB, OP_INC, OP_DEC : begin
                exec_res = {8'h00, as_sum};
                op_legal = 1'b1;
            end
            OP_MUL, OP_DIV : begin            // never written from EXEC
                exec_res = 16'h0000;
                op_legal = 1'b1;
            end
            OP_AND, OP_OR, OP_XOR, OP_NOT, OP_NAND, OP_NOR, OP_XNOR : begin
                exec_res = {8'h00, lg_y};
                op_legal = 1'b1;
            end
            OP_LSL, OP_LSR, OP_ASR, OP_ROL, OP_ROR : begin
                exec_res = {8'h00, sh_y};
                op_legal = 1'b1;
            end
            default : begin
                exec_res = 16'h0000;
                op_legal = 1'b0;
            end
        endcase
    end

    wire        div_dbz  = op_is_div & b_is_zero;
    wire        div_ovf  = sm_r & (a_r == 8'h80) & (b_r == 8'hFF);
    // DIV packs {remainder, quotient}; divide-by-zero follows RISC-V:
    // quotient = all ones, remainder = dividend
    wire [15:0] fin_res  = op_is_div ? (div_dbz ? {a_r, 8'hFF} : {md_rem, md_quo})
                                     : md_prod;
    wire [15:0] res_next = wb_finish ? fin_res : exec_res;

    // ======================= flags =======================
    wire z_n, c_n, n_n, v_n, dbz_n;

    alu_flags u_flags (
        .op          (op_r),
        .signed_mode (sm_r),
        .res         (res_next),
        .as_cb       (as_cb),
        .as_ovf      (as_ovf),
        .sh_cout     (sh_c),
        .div_by_zero (div_dbz),
        .div_ovf     (div_ovf),
        .z           (z_n),
        .c           (c_n),
        .n           (n_n),
        .v           (v_n),
        .dbz         (dbz_n)
    );

    // ======================= result / flag registers =======================
    // Written only at writeback, so they hold their value until the next
    // transaction completes (result retention).
    always @(posedge clk) begin
        if (rst) begin
            result         <= 16'h0000;
            zero_flag      <= 1'b0;
            carry_flag     <= 1'b0;
            negative_flag  <= 1'b0;
            overflow_flag  <= 1'b0;
            divide_by_zero <= 1'b0;
            illegal_op     <= 1'b0;
        end else if (wb_exec | wb_finish) begin
            result         <= res_next;
            zero_flag      <= z_n;
            carry_flag     <= c_n;
            negative_flag  <= n_n;
            overflow_flag  <= v_n;
            divide_by_zero <= dbz_n;
            illegal_op     <= ~op_legal;
        end
    end
endmodule
