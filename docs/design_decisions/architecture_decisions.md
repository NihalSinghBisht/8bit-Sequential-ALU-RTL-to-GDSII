# Architecture Decisions

| # | Decision | Alternatives | Why |
|---|---|---|---|
| 1 | **Iterative (multi-cycle) MUL/DIV**, one bit per clock | single-cycle array multiplier + combinational divider | An 8×8 array multiplier and an 8-stage divider are large and form the critical path. The iterative unit costs a few registers and a counter, and keeps the clock period set by one 8-bit add. |
| 2 | **One shared 8-bit adder** for ADD/SUB/INC/DEC and every MUL/DIV iteration | separate adders per unit | Area. The adder is never needed by EXEC and ITER at the same time, so a mux is enough. |
| 3 | **Restoring, non-performing division** | performing restoring, non-restoring, SRT | A failed trial subtraction is simply not written back, so there is no restore cycle; simpler than non-restoring for 8 bits. |
| 4 | **Sign-magnitude wrapper** for signed MUL/DIV | Booth multiplication, signed division core | Reuses the unsigned core unchanged. \|−128\| = 128 still fits in 8 unsigned bits, so no extra width is needed. |
| 5 | **RISC-V divide-by-zero convention** (quotient = all ones, remainder = dividend) plus a DBZ flag | trap / undefined result | Deterministic, well known, and lets DIV-by-0 finish in 2 cycles. |
| 6 | **start / busy / done handshake**, inputs captured on acceptance | valid/ready streaming | Simple for a variable-latency unit; caller only holds inputs for one cycle. |
| 7 | **`done` registered and aligned with the return to IDLE** | combinational done | Glitch-free, and allows back-to-back transactions. |
| 8 | **Synchronous, active-high reset** | asynchronous reset | Simpler timing (reset is just another data input), works identically on FPGA and in the ASIC flow. |
| 9 | **Result retention**: result/flags written only at writeback | result follows datapath every cycle | Outputs stay stable while the next operation runs. |
| 10 | **Single-cycle barrel shifter** | iterative 1-bit shifter | Only 8 bits × 3 levels of muxes; keeps all non-MUL/DIV ops at 1 cycle. |
| 11 | **`alu_defs.vh` included inside each module, without an include guard** | `` `define `` macros, guarded header | `localparam`s are module-scoped; a global guard macro would hide the definitions from every module after the first in the same compilation unit. |
| 12 | **Verilog-2001** only | SystemVerilog | Supported equally by Icarus, Verilator, Yosys and Vivado. |
