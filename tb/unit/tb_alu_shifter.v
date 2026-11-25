//=============================================================================
// tb_alu_shifter.v : exhaustive unit test of the barrel shifter
//   5 ops x 256 values x 8 amounts. The reference shifts ONE bit at a time in
//   a loop, which is a structurally different algorithm from the DUT.
//=============================================================================
`timescale 1ns/1ps
module tb_alu_shifter;
    // opcode encoding re-declared from the specification, not the RTL header
    localparam [4:0] T_LSL = 5'b10000, T_LSR = 5'b10001, T_ASR = 5'b10010,
                     T_ROL = 5'b10011, T_ROR = 5'b10100;

    reg  [4:0] op;
    reg  [7:0] a;
    reg  [2:0] amt;
    wire [7:0] y;
    wire       cout;

    alu_shifter dut (.op(op), .a(a), .amt(amt), .y(y), .cout(cout));

    integer io, ia, in, k, n_pass, n_fail;
    reg [7:0] ex;
    reg       ec;

    initial begin
        n_pass = 0; n_fail = 0;
        for (io = 0; io < 5; io = io + 1)
            for (ia = 0; ia < 256; ia = ia + 1)
                for (in = 0; in < 8; in = in + 1) begin
                    case (io)
                        0: op = T_LSL; 1: op = T_LSR; 2: op = T_ASR;
                        3: op = T_ROL; default: op = T_ROR;
                    endcase
                    a = ia; amt = in;
                    #1;
                    ex = ia; ec = 1'b0;
                    for (k = 0; k < in; k = k + 1) begin
                        case (io)
                            0: begin ec = ex[7]; ex = {ex[6:0], 1'b0};  end
                            1: begin ec = ex[0]; ex = {1'b0, ex[7:1]};  end
                            2: begin ec = ex[0]; ex = {ex[7], ex[7:1]}; end
                            3: begin ex = {ex[6:0], ex[7]}; ec = ex[0]; end
                            default: begin ex = {ex[0], ex[7:1]}; ec = ex[7]; end
                        endcase
                    end
                    if (y === ex && cout === ec) n_pass = n_pass + 1;
                    else begin
                        n_fail = n_fail + 1;
                        if (n_fail <= 20)
                            $display("FAIL op=%b a=%02h n=%0d : got y=%02h c=%b exp y=%02h c=%b",
                                     op, a, amt, y, cout, ex, ec);
                    end
                end
        $display("tb_alu_shifter : %0d vectors, %0d passed, %0d failed => %s",
                 n_pass + n_fail, n_pass, n_fail, (n_fail == 0) ? "PASS" : "FAIL");
        $finish;
    end
endmodule
