//=============================================================================
// tb_alu_top.v : self-checking system testbench for the 8-bit sequential ALU
//
// Architecture (independent of the DUT implementation)
//   DRIVER     : tasks that drive start/opcode/operands on the falling edge
//   MONITOR    : on every rising edge, records each ACCEPTED transaction
//                (start & ~busy & ~rst) into a scoreboard FIFO, and on every
//                done pulse pops the oldest entry and checks it
//   REF MODEL  : computes the expected result/flags/latency with plain integer
//                arithmetic (* / % and bit-by-bit shift loops), NOT the DUT's
//                shift-add / restoring algorithms
//   PROTOCOL   : continuous checks of done/busy/result-retention rules
//   WATCHDOG   : per-transaction timeout (deadlock / latency) + global timeout
//
// Opcodes are re-declared here from the specification on purpose, so an
// encoding mistake in rtl/alu_defs.vh would be caught.
//=============================================================================
`timescale 1ns/1ps
module tb_alu_top;

    // ---------------- spec opcode encoding ----------------
    localparam [4:0] T_ADD = 5'b00000, T_SUB  = 5'b00001, T_MUL = 5'b00010,
                     T_DIV = 5'b00011, T_INC  = 5'b00100, T_DEC = 5'b00101,
                     T_AND = 5'b01000, T_OR   = 5'b01001, T_XOR = 5'b01010,
                     T_NOT = 5'b01011, T_NAND = 5'b01100, T_NOR = 5'b01101,
                     T_XNOR= 5'b01110, T_LSL  = 5'b10000, T_LSR = 5'b10001,
                     T_ASR = 5'b10010, T_ROL  = 5'b10011, T_ROR = 5'b10100;

    localparam integer TIMEOUT   = 40;     // cycles; longest legal op is 11
    localparam integer N_RANDOM  = 1000;   // randomized transactions
    localparam integer SB_DEPTH  = 4;

    // ---------------- clock / DUT signals ----------------
    reg         clk = 1'b0;
    always #5 clk = ~clk;                  // 100 MHz

    reg         rst, start, signed_mode;
    reg  [4:0]  opcode;
    reg  [7:0]  operand_a, operand_b;
    wire [15:0] result;
    wire [7:0]  quotient, remainder;
    wire        busy, done, zero_flag, carry_flag, negative_flag,
                overflow_flag, divide_by_zero, illegal_op;

    alu_top dut (
        .clk(clk), .rst(rst), .start(start),
        .operand_a(operand_a), .operand_b(operand_b),
        .opcode(opcode), .signed_mode(signed_mode),
        .result(result), .quotient(quotient), .remainder(remainder),
        .busy(busy), .done(done),
        .zero_flag(zero_flag), .carry_flag(carry_flag),
        .negative_flag(negative_flag), .overflow_flag(overflow_flag),
        .divide_by_zero(divide_by_zero), .illegal_op(illegal_op));

    // ---------------- bookkeeping ----------------
    integer seed;
    integer cycle;
    integer n_pass, n_fail, n_proto;
    integer n_accepts, n_expected_accepts;
    integer txn_id;

    // scoreboard FIFO
    reg [4:0] sb_op  [0:SB_DEPTH-1];
    reg [7:0] sb_a   [0:SB_DEPTH-1];
    reg [7:0] sb_b   [0:SB_DEPTH-1];
    reg       sb_sm  [0:SB_DEPTH-1];
    integer   sb_t   [0:SB_DEPTH-1];
    integer   sb_wr, sb_rd, sb_count;

`ifdef DUMP_VCD
    initial begin
        $dumpfile("tb_alu_top.vcd");
        $dumpvars(0, tb_alu_top);
    end
`endif

    // =========================================================================
    // Helpers
    // =========================================================================
    function [8*4:1] opname;
        input [4:0] op;
        begin
            case (op)
                T_ADD: opname = "ADD "; T_SUB : opname = "SUB "; T_MUL: opname = "MUL ";
                T_DIV: opname = "DIV "; T_INC : opname = "INC "; T_DEC: opname = "DEC ";
                T_AND: opname = "AND "; T_OR  : opname = "OR  "; T_XOR: opname = "XOR ";
                T_NOT: opname = "NOT "; T_NAND: opname = "NAND"; T_NOR: opname = "NOR ";
                T_XNOR:opname = "XNOR"; T_LSL : opname = "LSL "; T_LSR: opname = "LSR ";
                T_ASR: opname = "ASR "; T_ROL : opname = "ROL "; T_ROR: opname = "ROR ";
                default: opname = "ILL ";
            endcase
        end
    endfunction

    task pass_msg(input [8*80:1] name);
        begin
            n_pass = n_pass + 1;
            $display("PASS  %0s", name);
        end
    endtask

    task check(input [8*80:1] name, input cond);
        begin
            if (cond === 1'b1) pass_msg(name);
            else begin
                n_fail = n_fail + 1;
                $display("FAIL  %0s  (t=%0t)", name, $time);
            end
        end
    endtask

    task proto_err(input [8*80:1] msg);
        begin
            n_fail  = n_fail + 1;
            n_proto = n_proto + 1;
            $display("FAIL  PROTOCOL: %0s (t=%0t)", msg, $time);
        end
    endtask

    // =========================================================================
    // Reference model (independent: integer arithmetic, bit-serial shifts)
    // =========================================================================
    task ref_model(
        input  [4:0]  op, input [7:0] a, input [7:0] b, input sm,
        output [15:0] r,  output z, output c, output n, output v, output d,
        output ill, output integer lat);
        integer ua, ub, sa, sb, t, qq, rr, k;
        reg [7:0] x;
        begin
            ua = a; ub = b;
            sa = (a > 127) ? ua - 256 : ua;
            sb = (b > 127) ? ub - 256 : ub;
            r = 16'h0000; z = 0; c = 0; n = 0; v = 0; d = 0; ill = 0; lat = 1;
            case (op)
                T_ADD: begin t = ua + ub; r = {8'h00, t[7:0]}; c = (t > 255);
                             v = ((sa + sb) > 127) || ((sa + sb) < -128); end
                T_SUB: begin t = ua - ub; r = {8'h00, t[7:0]}; c = (ua < ub);
                             v = ((sa - sb) > 127) || ((sa - sb) < -128); end
                T_INC: begin t = ua + 1;  r = {8'h00, t[7:0]}; c = (ua == 255); v = (sa == 127);  end
                T_DEC: begin t = ua - 1;  r = {8'h00, t[7:0]}; c = (ua == 0);   v = (sa == -128); end
                T_MUL: begin
                    lat = 10;
                    t   = sm ? sa * sb : ua * ub;
                    r   = t[15:0];
                    c   = sm ? ((t > 127) || (t < -128)) : (t > 255);
                    v   = c;
                end
                T_DIV: begin
                    lat = 10;
                    if (ub == 0) begin
                        lat = 2; d = 1; r = {a, 8'hFF};
                    end else if (sm) begin
                        if (sa == -128 && sb == -1) begin qq = -128; rr = 0; v = 1; end
                        else begin qq = sa / sb; rr = sa % sb; end   // trunc toward 0
                        r = {rr[7:0], qq[7:0]};
                    end else begin
                        qq = ua / ub; rr = ua % ub;
                        r  = {rr[7:0], qq[7:0]};
                    end
                end
                T_AND : r = {8'h00, a & b};
                T_OR  : r = {8'h00, a | b};
                T_XOR : r = {8'h00, a ^ b};
                T_NOT : r = {8'h00, ~a};
                T_NAND: r = {8'h00, ~(a & b)};
                T_NOR : r = {8'h00, ~(a | b)};
                T_XNOR: r = {8'h00, ~(a ^ b)};
                T_LSL, T_LSR, T_ASR, T_ROL, T_ROR: begin
                    x = a;
                    for (k = 0; k < b[2:0]; k = k + 1) begin
                        case (op)
                            T_LSL: begin c = x[7]; x = {x[6:0], 1'b0}; end
                            T_LSR: begin c = x[0]; x = {1'b0, x[7:1]}; end
                            T_ASR: begin c = x[0]; x = {x[7], x[7:1]}; end
                            T_ROL: begin x = {x[6:0], x[7]}; c = x[0]; end
                            default: begin x = {x[0], x[7:1]}; c = x[7]; end
                        endcase
                    end
                    r = {8'h00, x};
                end
                default: ill = 1;
            endcase
            // Z and N
            if (!ill) begin
                if (op == T_MUL) begin z = (r == 16'h0000); n = r[15]; end
                else             begin z = (r[7:0] == 8'h00); n = r[7]; end
            end
        end
    endtask

    // =========================================================================
    // Transaction checker (called by the monitor when done is seen)
    // =========================================================================
    task check_txn(input [4:0] op, input [7:0] a, input [7:0] b, input sm, input integer t_acc);
        reg [15:0] er;
        reg ez, ec, en, ev, ed, ei, ok;
        integer el, lat;
        begin
            ref_model(op, a, b, sm, er, ez, ec, en, ev, ed, ei, el);
            lat = cycle - t_acc - 1;   // accepting edge -> edge that raised done
            ok  = (result === er) && (zero_flag === ez) && (carry_flag === ec) &&
                  (negative_flag === en) && (overflow_flag === ev) &&
                  (divide_by_zero === ed) && (illegal_op === ei) &&
                  (quotient === result[7:0]) && (remainder === result[15:8]) &&
                  (lat == el);
            txn_id = txn_id + 1;
            if (ok) begin
                n_pass = n_pass + 1;
                $display("PASS  #%0d %s %s a=%02h b=%02h -> res=%04h ZCNV=%b%b%b%b dbz=%b ill=%b lat=%0d",
                         txn_id, opname(op), sm ? "s" : "u", a, b, result,
                         zero_flag, carry_flag, negative_flag, overflow_flag,
                         divide_by_zero, illegal_op, lat);
            end else begin
                n_fail = n_fail + 1;
                $display("FAIL  #%0d %s %s a=%02h b=%02h (t=%0t)", txn_id, opname(op), sm ? "s" : "u", a, b, $time);
                $display("        got res=%04h ZCNV=%b%b%b%b dbz=%b ill=%b q=%02h r=%02h lat=%0d",
                         result, zero_flag, carry_flag, negative_flag, overflow_flag,
                         divide_by_zero, illegal_op, quotient, remainder, lat);
                $display("        exp res=%04h ZCNV=%b%b%b%b dbz=%b ill=%b lat=%0d",
                         er, ez, ec, en, ev, ed, ei, el);
            end
        end
    endtask

    // =========================================================================
    // MONITOR + SCOREBOARD + WATCHDOG
    // TB inputs change on negedge, so at posedge we see stable pre-edge values.
    // =========================================================================
    always @(posedge clk) begin
        cycle = cycle + 1;
        if (rst === 1'b1) begin
            if (sb_count != 0)
                $display("INFO  reset aborted %0d in-flight transaction(s) (t=%0t)", sb_count, $time);
            sb_count = 0; sb_wr = 0; sb_rd = 0;
        end else begin
            // ---- completion ----
            if (done === 1'b1) begin
                if (sb_count == 0)
                    proto_err("done asserted with no outstanding transaction");
                else begin
                    check_txn(sb_op[sb_rd], sb_a[sb_rd], sb_b[sb_rd], sb_sm[sb_rd], sb_t[sb_rd]);
                    sb_rd    = (sb_rd + 1) % SB_DEPTH;
                    sb_count = sb_count - 1;
                end
            end
            // ---- acceptance ----
            if (start === 1'b1 && busy === 1'b0) begin
                if (sb_count >= SB_DEPTH) proto_err("scoreboard overflow");
                else begin
                    sb_op[sb_wr] = opcode;    sb_a[sb_wr]  = operand_a;
                    sb_b[sb_wr]  = operand_b; sb_sm[sb_wr] = signed_mode;
                    sb_t[sb_wr]  = cycle;
                    sb_wr    = (sb_wr + 1) % SB_DEPTH;
                    sb_count = sb_count + 1;
                    n_accepts = n_accepts + 1;
                end
            end
            // ---- watchdog: deadlock / excessive latency ----
            if (sb_count != 0 && (cycle - sb_t[sb_rd]) > TIMEOUT) begin
                n_fail = n_fail + 1;
                $display("FAIL  TIMEOUT: %s a=%02h b=%02h accepted at cycle %0d never completed (t=%0t)",
                         opname(sb_op[sb_rd]), sb_a[sb_rd], sb_b[sb_rd], sb_t[sb_rd], $time);
                sb_rd    = (sb_rd + 1) % SB_DEPTH;
                sb_count = sb_count - 1;
            end
        end
    end

    // =========================================================================
    // PROTOCOL CHECKER
    // =========================================================================
    reg        done_q, busy_q, acc_q, rst_q;
    reg [21:0] outs_q;
    wire [21:0] outs = {result, zero_flag, carry_flag, negative_flag,
                        overflow_flag, divide_by_zero, illegal_op};

    always @(posedge clk) begin
        if (rst !== 1'b1 && rst_q !== 1'b1) begin
            if (done === 1'b1 && done_q === 1'b1)
                proto_err("done high for more than one cycle");
            if (done === 1'b1 && busy === 1'b1)
                proto_err("done and busy high together");
            if (acc_q === 1'b1 && busy !== 1'b1)
                proto_err("busy did not rise after an accepted start");
            if (busy === 1'b1 && busy_q === 1'b1 && outs !== outs_q)
                proto_err("result/flags changed while busy");
            if (busy_q === 1'b0 && done_q === 1'b0 && done === 1'b0 && outs !== outs_q && acc_q === 1'b0)
                proto_err("result/flags changed while idle");
        end
        rst_q  = rst;
        done_q = done;
        busy_q = busy;
        outs_q = outs;
        acc_q  = (rst === 1'b0) && (start === 1'b1) && (busy === 1'b0);
    end

    // =========================================================================
    // DRIVER tasks (all called and returning on a falling edge)
    // =========================================================================
    task do_op(input [4:0] op, input [7:0] a, input [7:0] b, input sm);
        integer t;
        begin
            t = 0;
            while (busy === 1'b1 && t < TIMEOUT) begin @(negedge clk); t = t + 1; end
            opcode = op; operand_a = a; operand_b = b; signed_mode = sm;
            start  = 1'b1;
            n_expected_accepts = n_expected_accepts + 1;
            @(negedge clk);
            start = 1'b0;
            // scramble the bus: the DUT must use the CAPTURED values
            operand_a = $random(seed); operand_b = $random(seed);
            opcode    = $random(seed); signed_mode = $random(seed);
            t = 0;
            while (done !== 1'b1 && t < TIMEOUT) begin @(negedge clk); t = t + 1; end
        end
    endtask

    task idle(input integer n);
        begin
            repeat (n) @(negedge clk);
        end
    endtask

    task apply_reset(input integer n);
        begin
            rst = 1'b1; start = 1'b0;
            repeat (n) @(negedge clk);
            rst = 1'b0;
        end
    endtask

    task check_reset_state(input [8*80:1] name);
        begin
            check(name, (result === 16'h0000) && (busy === 1'b0) && (done === 1'b0) &&
                        (zero_flag === 1'b0) && (carry_flag === 1'b0) &&
                        (negative_flag === 1'b0) && (overflow_flag === 1'b0) &&
                        (divide_by_zero === 1'b0) && (illegal_op === 1'b0));
        end
    endtask

    // pick one of the 18 legal opcodes, or (index 18/19) an illegal one
    function [4:0] pick_op;
        input integer idx;
        begin
            case (idx)
                0: pick_op = T_ADD;  1: pick_op = T_SUB;  2: pick_op = T_MUL;
                3: pick_op = T_DIV;  4: pick_op = T_INC;  5: pick_op = T_DEC;
                6: pick_op = T_AND;  7: pick_op = T_OR;   8: pick_op = T_XOR;
                9: pick_op = T_NOT; 10: pick_op = T_NAND;11: pick_op = T_NOR;
               12: pick_op = T_XNOR;13: pick_op = T_LSL; 14: pick_op = T_LSR;
               15: pick_op = T_ASR; 16: pick_op = T_ROL; 17: pick_op = T_ROR;
               18: pick_op = 5'b00110;
               default: pick_op = 5'b11111;
            endcase
        end
    endfunction

    // =========================================================================
    // TEST SEQUENCE
    // =========================================================================
    integer i, j, acc_before, k;
    reg [7:0]  pa, pb;
    reg [15:0] held;
    reg [4:0]  rop;
    reg        saw_done;

    initial begin
        seed = 32'h0A1B2C3D;
        cycle = 0; n_pass = 0; n_fail = 0; n_proto = 0;
        n_accepts = 0; n_expected_accepts = 0; txn_id = 0;
        sb_wr = 0; sb_rd = 0; sb_count = 0;
        done_q = 0; busy_q = 0; acc_q = 0; rst_q = 1; outs_q = 0;
        start = 0; opcode = 0; operand_a = 0; operand_b = 0; signed_mode = 0;
        rst = 1;

        // ------------------------------------------------------------ reset
        $display("\n==== 1. Reset ====");
        @(negedge clk); apply_reset(3);
        check_reset_state("reset: all outputs cleared, idle");

        // ------------------------------------------------------- arithmetic
        $display("\n==== 2. Arithmetic (unsigned mode) ====");
        do_op(T_ADD, 5, 3, 0);     do_op(T_ADD, 255, 1, 0);
        do_op(T_ADD, 100, 100, 0); do_op(T_ADD, 0, 0, 0);
        do_op(T_SUB, 10, 5, 0);    do_op(T_SUB, 5, 10, 0);
        do_op(T_SUB, 0, 1, 0);     do_op(T_SUB, 255, 1, 0);
        do_op(T_MUL, 5, 5, 0);     do_op(T_MUL, 15, 15, 0);
        do_op(T_MUL, 255, 255, 0); do_op(T_MUL, 0, 100, 0);
        do_op(T_MUL, 1, 255, 0);
        do_op(T_DIV, 100, 5, 0);   do_op(T_DIV, 255, 10, 0);
        do_op(T_DIV, 25, 4, 0);    do_op(T_DIV, 7, 2, 0);
        do_op(T_DIV, 0, 5, 0);     do_op(T_DIV, 42, 0, 0);
        do_op(T_INC, 255, 0, 0);   do_op(T_INC, 0, 0, 0);
        do_op(T_DEC, 0, 0, 0);     do_op(T_DEC, 255, 0, 0);

        $display("\n==== 3. Arithmetic (signed mode) ====");
        do_op(T_ADD, 8'h7F, 8'h01, 1);   // +127 + 1  -> V
        do_op(T_ADD, 8'h80, 8'hFF, 1);   // -128 + -1 -> V, C
        do_op(T_SUB, 8'h80, 8'h01, 1);   // -128 - 1  -> V
        do_op(T_INC, 8'h7F, 0, 1);       // V
        do_op(T_DEC, 8'h80, 0, 1);       // V
        do_op(T_MUL, 8'hFD, 8'h05, 1);   // -3 * 5 = -15
        do_op(T_MUL, 8'h80, 8'h80, 1);   // -128 * -128 = 16384
        do_op(T_MUL, 8'h80, 8'h7F, 1);   // -128 * 127
        do_op(T_MUL, 8'h7F, 8'h7F, 1);   // 127 * 127
        do_op(T_MUL, 8'hFF, 8'hFF, 1);   // -1 * -1 = 1 (fits, C=V=0)
        do_op(T_MUL, 8'hF8, 8'h10, 1);   // -8 * 16 = -128 (fits exactly)
        do_op(T_DIV, 8'hF9, 8'h02, 1);   // -7 / 2  = -3 r -1
        do_op(T_DIV, 8'h07, 8'hFE, 1);   //  7 / -2 = -3 r  1
        do_op(T_DIV, 8'hF9, 8'hFE, 1);   // -7 / -2 =  3 r -1
        do_op(T_DIV, 8'h80, 8'hFF, 1);   // -128 / -1 : overflow
        do_op(T_DIV, 8'h80, 8'h01, 1);   // -128 / 1
        do_op(T_DIV, 8'h64, 8'hF9, 1);   // 100 / -7
        do_op(T_DIV, 8'hFB, 8'h00, 1);   // -5 / 0

        // ---------------------------------------------------------- logical
        $display("\n==== 4. Logical ====");
        for (i = 0; i < 7; i = i + 1) begin
            rop = pick_op(6 + i);
            do_op(rop, 8'h00, 8'h00, 0);
            do_op(rop, 8'hFF, 8'hFF, 0);
            do_op(rop, 8'hAA, 8'h55, 0);
            do_op(rop, 8'h55, 8'h55, 0);
            for (j = 0; j < 3; j = j + 1) begin
                pa = $random(seed); pb = $random(seed);
                do_op(rop, pa, pb, 0);
            end
        end

        // ------------------------------------------------------------ shift
        $display("\n==== 5. Shifts and rotates ====");
        for (i = 0; i < 5; i = i + 1) begin
            rop = pick_op(13 + i);
            do_op(rop, 8'h96, 8'd0, 0);
            do_op(rop, 8'h96, 8'd1, 0);
            do_op(rop, 8'h96, 8'd7, 0);
            do_op(rop, 8'h81, 8'd1, 0);
            do_op(rop, 8'h01, 8'd7, 0);
            do_op(rop, 8'h80, 8'd7, 0);
            do_op(rop, 8'hFF, 8'd3, 0);
            do_op(rop, 8'h5A, 8'hF9, 0);   // upper B bits ignored (amount = 1)
        end
        do_op(T_ASR, 8'hF0, 8'd4, 0);      // MSB set
        do_op(T_ASR, 8'h80, 8'd1, 1);      // signed_mode must not matter
        do_op(T_ASR, 8'h70, 8'd4, 0);      // MSB clear

        // ---------------------------------------------------------- illegal
        $display("\n==== 6. Illegal opcodes ====");
        do_op(5'b00110, 8'h12, 8'h34, 0);
        do_op(5'b11111, 8'hFF, 8'hFF, 1);

        // ======================================================= sequential
        $display("\n==== 7. Sequential behaviour ====");

        // 7a: reset during idle with a non-zero result held
        do_op(T_ADD, 8'h12, 8'h34, 0);
        idle(2);
        apply_reset(1);
        check_reset_state("reset during idle clears held result");

        // 7b: reset during computation
        idle(1);
        opcode = T_MUL; operand_a = 8'd200; operand_b = 8'd3; signed_mode = 0;
        start = 1; n_expected_accepts = n_expected_accepts + 1;
        @(negedge clk); start = 0;
        idle(3);
        check("MUL in progress: busy high mid-operation", busy === 1'b1);
        apply_reset(1);
        check_reset_state("reset during MUL aborts and clears");
        saw_done = 0;
        for (k = 0; k < 15; k = k + 1) begin @(negedge clk); if (done === 1'b1) saw_done = 1; end
        check("no done pulse from the aborted operation", saw_done === 1'b0);
        do_op(T_DIV, 8'd200, 8'd7, 0);     // recovery after abort

        // 7c: start while busy is ignored
        idle(2);
        acc_before = n_accepts;
        opcode = T_MUL; operand_a = 8'd9; operand_b = 8'd9; signed_mode = 0;
        start = 1; n_expected_accepts = n_expected_accepts + 1;
        @(negedge clk);
        for (k = 0; k < 6; k = k + 1) begin           // keep hammering while busy
            opcode = T_ADD; operand_a = $random(seed); operand_b = $random(seed);
            start  = 1;
            @(negedge clk);
        end
        start = 0;
        while (done !== 1'b1) @(negedge clk);
        check("start while busy: exactly one transaction accepted", (n_accepts - acc_before) == 1);
        check("start while busy: MUL result unaffected (9*9=81)", result === 16'd81);

        // 7d: result retention while idle and done is a single pulse
        held = result;
        saw_done = 0;
        for (k = 0; k < 10; k = k + 1) begin @(negedge clk); if (done === 1'b1) saw_done = 1; end
        check("result retained for 10 idle cycles", result === held);
        check("no spurious done while idle", saw_done === 1'b0);

        // 7e: result retention while a long operation is running is enforced
        //     continuously by the protocol checker; demonstrate it explicitly
        do_op(T_ADD, 8'd1, 8'd2, 0);
        held = result;
        opcode = T_DIV; operand_a = 8'd99; operand_b = 8'd9; signed_mode = 0;
        start = 1; n_expected_accepts = n_expected_accepts + 1;
        @(negedge clk); start = 0;
        idle(5);
        check("previous result held during DIV", result === held);
        while (done !== 1'b1) @(negedge clk);

        // 7f: back-to-back transactions (start issued in the done cycle)
        //     every do_op above already does this; run an explicit mixed chain
        do_op(T_MUL, 8'd12, 8'd12, 0);
        do_op(T_ADD, 8'd1,  8'd1,  0);
        do_op(T_DIV, 8'd144, 8'd12, 0);
        do_op(T_LSL, 8'h0F, 8'd4, 0);
        do_op(T_DIV, 8'd1, 8'd0, 0);
        do_op(T_SUB, 8'd3, 8'd4, 0);

        // 7g: start held high continuously -> one transaction per IDLE visit
        idle(2);
        acc_before = n_accepts;
        opcode = T_INC; operand_a = 8'h10; operand_b = 0; signed_mode = 0;
        start = 1; n_expected_accepts = n_expected_accepts + 2;
        repeat (3) @(negedge clk);          // edges E0 (accept), E1 (EXEC), E2 (accept)
        start = 0;
        idle(4);
        check("start held 3 cycles -> exactly 2 single-cycle transactions",
              (n_accepts - acc_before) == 2);

        // ----------------------------------------------------------- random
        $display("\n==== 8. Randomized (%0d transactions) ====", N_RANDOM);
        for (i = 0; i < N_RANDOM; i = i + 1) begin
            rop = pick_op({$random(seed)} % 20);
            pa  = $random(seed);
            pb  = $random(seed);
            if (rop == T_DIV && ({$random(seed)} % 8) == 0) pb = 8'h00;
            do_op(rop, pa, pb, $random(seed));
            idle({$random(seed)} % 3);
        end

        // ---------------------------------------------------------- summary
        idle(15);
        check("no unintended executions (accepted == issued)", n_accepts == n_expected_accepts);
        check("scoreboard empty at end of test", sb_count == 0);

        $display("\n=====================================================");
        $display("  TEST SUMMARY");
        $display("  Total checks     : %0d", n_pass + n_fail);
        $display("  Passed           : %0d", n_pass);
        $display("  Failed           : %0d", n_fail);
        $display("  Protocol errors  : %0d", n_proto);
        $display("  Transactions     : %0d", txn_id);
        if (n_fail == 0) $display("  RESULT           : ALL TESTS PASSED");
        else             $display("  RESULT           : *** TESTS FAILED ***");
        $display("=====================================================\n");
        $finish;
    end

    // global safety net
    initial begin
        #5_000_000;
        $display("FATAL: global simulation timeout");
        $finish;
    end
endmodule
