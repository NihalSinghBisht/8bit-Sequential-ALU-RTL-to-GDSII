//=============================================================================
// alu_muldiv.v : shared iterative multiplier / divider (one bit per clock)
//
//  * Unsigned core, W iterations, one shared W-bit adder (outside this module,
//    reached through the as_* ports).
//  * Signed mode uses sign-magnitude pre/post processing: magnitudes are taken
//    in PREP (load), the unsigned core runs in ITER (step), and the outputs
//    below apply the sign correction combinationally for the FINISH state.
//
//  Registers : ACC (partial product high half / partial remainder)
//              Q   (multiplier -> product low half / dividend -> quotient)
//              M   (multiplicand / divisor)
//
//  MUL step (shift-and-add, product shifts right):
//      {cout,sum} = ACC + (Q[0] ? M : 0)
//      ACC <= {cout, sum[W-1:1]} ;  Q <= {sum[0], Q[W-1:1]}
//
//  DIV step (restoring, non-performing: a failed subtraction is simply not
//  written back, so no extra "restore" cycle is needed):
//      Rsh  = {ACC[W-2:0], Q[W-1]}     out = ACC[W-1]  (9th bit of the shift)
//      {borrow,diff} = Rsh - M
//      ok   = out | ~borrow            (shifted partial remainder >= M)
//      ACC <= ok ? diff : Rsh ;  Q <= {Q[W-2:0], ok}
//=============================================================================
`timescale 1ns/1ps
module alu_muldiv #(
    parameter W  = 8,
    parameter CW = 3                    // counter width; 2**CW must equal W
) (
    input  wire           clk,
    input  wire           rst,
    input  wire           load,         // PREP : load magnitudes, clear counter
    input  wire           step,         // ITER : one iteration
    input  wire           is_div,       // 0 = multiply, 1 = divide
    input  wire           signed_mode,
    input  wire [W-1:0]   a,            // captured operand A
    input  wire [W-1:0]   b,            // captured operand B
    // ---- shared adder interface ----
    output wire [W-1:0]   as_x,
    output wire [W-1:0]   as_y,
    output wire           as_sub,
    input  wire [W-1:0]   as_sum,
    input  wire           as_cb,        // carry (add) / borrow (sub)
    // ---- status and sign-corrected results ----
    output wire           last,         // high during the final iteration
    output wire [2*W-1:0] product,
    output wire [W-1:0]   quotient,
    output wire [W-1:0]   remainder
);
    reg [W-1:0]  acc;
    reg [W-1:0]  q;
    reg [W-1:0]  m;
    reg [CW-1:0] cnt;
    reg          sign_res;              // sign of product / quotient
    reg          sign_rem;              // sign of remainder (= sign of dividend)

    // ---------------- PREP: operand magnitudes ----------------
    // |-2^(W-1)| = 2^(W-1) still fits in W unsigned bits, so no extra width.
    wire         neg_a = signed_mode & a[W-1];
    wire         neg_b = signed_mode & b[W-1];
    wire [W-1:0] mag_a = neg_a ? (~a + 1'b1) : a;
    wire [W-1:0] mag_b = neg_b ? (~b + 1'b1) : b;

    // ---------------- ITER: adder operand requests ----------------
    wire [W-1:0] r_shift = {acc[W-2:0], q[W-1]};
    wire         div_ok  = acc[W-1] | ~as_cb;

    assign as_x   = is_div ? r_shift : acc;
    assign as_y   = is_div ? m       : (q[0] ? m : {W{1'b0}});
    assign as_sub = is_div;

    assign last   = (cnt == {CW{1'b1}});

    always @(posedge clk) begin
        if (rst) begin
            acc      <= {W{1'b0}};
            q        <= {W{1'b0}};
            m        <= {W{1'b0}};
            cnt      <= {CW{1'b0}};
            sign_res <= 1'b0;
            sign_rem <= 1'b0;
        end else if (load) begin
            acc      <= {W{1'b0}};
            cnt      <= {CW{1'b0}};
            sign_res <= neg_a ^ neg_b;
            sign_rem <= neg_a;
            if (is_div) begin
                m <= mag_b;             // divisor
                q <= mag_a;             // dividend
            end else begin
                m <= mag_a;             // multiplicand
                q <= mag_b;             // multiplier
            end
        end else if (step) begin
            cnt <= cnt + 1'b1;
            if (is_div) begin
                acc <= div_ok ? as_sum : r_shift;
                q   <= {q[W-2:0], div_ok};
            end else begin
                acc <= {as_cb, as_sum[W-1:1]};
                q   <= {as_sum[0], q[W-1:1]};
            end
        end
    end

    // ---------------- FINISH: sign correction ----------------
    wire [2*W-1:0] prod_mag = {acc, q};
    assign product   = sign_res ? (~prod_mag + 1'b1) : prod_mag;
    assign quotient  = sign_res ? (~q   + 1'b1)      : q;
    assign remainder = sign_rem ? (~acc + 1'b1)      : acc;
endmodule
