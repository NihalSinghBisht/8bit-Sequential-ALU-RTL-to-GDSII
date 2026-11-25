//=============================================================================
// tb_alu_muldiv.v : exhaustive unit test of the iterative MUL/DIV unit
//   alu_muldiv + alu_addsub, all 65,536 operand pairs, both modes, both ops
//   (divisor 0 is excluded here; it is handled in alu_datapath and tested at
//   top level). Also checks that 'last' is asserted on exactly the 8th step.
//   Reference: the TB's own integer * / % operators.
//   Runtime is a few million clock cycles; define QUICK for a sampled run.
//=============================================================================
`timescale 1ns/1ps
module tb_alu_muldiv;
    reg        clk = 1'b0;
    always #5 clk = ~clk;

    reg        rst, load, step, is_div, sm;
    reg  [7:0] a, b;
    wire [7:0] as_x, as_y, as_sum;
    wire       as_sub, as_cb, as_ovf, last;
    wire [15:0] product;
    wire [7:0]  quotient, remainder;

    alu_addsub #(.W(8)) u_add (.x(as_x), .y(as_y), .sub(as_sub),
                               .sum(as_sum), .cb(as_cb), .ovf(as_ovf));

    alu_muldiv #(.W(8), .CW(3)) dut (
        .clk(clk), .rst(rst), .load(load), .step(step), .is_div(is_div),
        .signed_mode(sm), .a(a), .b(b),
        .as_x(as_x), .as_y(as_y), .as_sub(as_sub), .as_sum(as_sum), .as_cb(as_cb),
        .last(last), .product(product), .quotient(quotient), .remainder(remainder));

    integer n_pass, n_fail, ia, ib, imode, iop, k, stepb;
    integer sa, sb, ep, eq, er;
    reg     last_ok;

    task run_one(input integer op_div, input integer mode, input integer va, input integer vb);
        begin
            @(negedge clk);
            is_div = op_div; sm = mode; a = va; b = vb; load = 1'b1; step = 1'b0;
            @(negedge clk);
            load = 1'b0; step = 1'b1;
            a = ~a; b = ~b;                       // operands must already be captured
            last_ok = 1'b1;
            for (k = 0; k < 8; k = k + 1) begin
                if (last !== (k == 7)) last_ok = 1'b0;
                @(negedge clk);
            end
            step = 1'b0;
            #1;
            sa = (va > 127) ? va - 256 : va;
            sb = (vb > 127) ? vb - 256 : vb;
            if (op_div == 0) begin
                ep = mode ? sa * sb : va * vb;
                if (product === ep[15:0] && last_ok) n_pass = n_pass + 1;
                else begin
                    n_fail = n_fail + 1;
                    if (n_fail <= 20)
                        $display("FAIL MUL %s %02h*%02h : got %04h exp %04h last_ok=%b",
                                 mode ? "s" : "u", va, vb, product, ep[15:0], last_ok);
                end
            end else begin
                if (mode) begin eq = sa / sb; er = sa % sb; end   // trunc toward 0
                else      begin eq = va / vb; er = va % vb; end
                if (quotient === eq[7:0] && remainder === er[7:0] && last_ok)
                    n_pass = n_pass + 1;
                else begin
                    n_fail = n_fail + 1;
                    if (n_fail <= 20)
                        $display("FAIL DIV %s %02h/%02h : got q=%02h r=%02h exp q=%02h r=%02h last_ok=%b",
                                 mode ? "s" : "u", va, vb, quotient, remainder, eq[7:0], er[7:0], last_ok);
                end
            end
        end
    endtask

    initial begin
        n_pass = 0; n_fail = 0;
        rst = 1'b1; load = 1'b0; step = 1'b0; is_div = 1'b0; sm = 1'b0; a = 0; b = 0;
        repeat (2) @(negedge clk);
        rst = 1'b0;
`ifdef QUICK
        stepb = 7;
`else
        stepb = 1;
`endif
        for (iop = 0; iop < 2; iop = iop + 1)
            for (imode = 0; imode < 2; imode = imode + 1)
                for (ia = 0; ia < 256; ia = ia + stepb)
                    for (ib = 0; ib < 256; ib = ib + stepb)
                        if (!(iop == 1 && ib == 0))
                            run_one(iop, imode, ia, ib);
        $display("tb_alu_muldiv : %0d operations, %0d passed, %0d failed => %s",
                 n_pass + n_fail, n_pass, n_fail, (n_fail == 0) ? "PASS" : "FAIL");
        $finish;
    end
endmodule
