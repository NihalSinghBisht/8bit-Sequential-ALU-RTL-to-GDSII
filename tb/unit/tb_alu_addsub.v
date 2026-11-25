//=============================================================================
// tb_alu_addsub.v : exhaustive unit test of the shared adder/subtractor
//   2 modes x 256 x 256 = 131,072 vectors, checked against integer arithmetic
//=============================================================================
`timescale 1ns/1ps
module tb_alu_addsub;
    reg  [7:0] x, y;
    reg        sub;
    wire [7:0] sum;
    wire       cb, ovf;

    alu_addsub #(.W(8)) dut (.x(x), .y(y), .sub(sub), .sum(sum), .cb(cb), .ovf(ovf));

    integer ix, iy, is, sx, sy, full, sres;
    integer n_pass, n_fail;
    reg [7:0] e_sum;
    reg       e_cb, e_ovf;

    initial begin
        n_pass = 0; n_fail = 0;
        for (is = 0; is < 2; is = is + 1)
            for (ix = 0; ix < 256; ix = ix + 1)
                for (iy = 0; iy < 256; iy = iy + 1) begin
                    x = ix; y = iy; sub = is;
                    #1;
                    sx = (ix > 127) ? ix - 256 : ix;
                    sy = (iy > 127) ? iy - 256 : iy;
                    if (is == 0) begin
                        full  = ix + iy;
                        sres  = sx + sy;
                        e_cb  = (full > 255);
                    end else begin
                        full  = ix - iy;
                        sres  = sx - sy;
                        e_cb  = (ix < iy);
                    end
                    e_sum = full[7:0];
                    e_ovf = (sres > 127) || (sres < -128);
                    if (sum === e_sum && cb === e_cb && ovf === e_ovf)
                        n_pass = n_pass + 1;
                    else begin
                        n_fail = n_fail + 1;
                        if (n_fail <= 20)
                            $display("FAIL %s x=%02h y=%02h : got sum=%02h cb=%b ovf=%b exp sum=%02h cb=%b ovf=%b",
                                     sub ? "SUB" : "ADD", x, y, sum, cb, ovf, e_sum, e_cb, e_ovf);
                    end
                end
        $display("tb_alu_addsub : %0d vectors, %0d passed, %0d failed => %s",
                 n_pass + n_fail, n_pass, n_fail, (n_fail == 0) ? "PASS" : "FAIL");
        $finish;
    end
endmodule
