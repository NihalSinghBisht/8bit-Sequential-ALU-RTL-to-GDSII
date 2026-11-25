# ALU Architecture

## Block diagram

```
                 ┌──────────────────────────── alu_top ────────────────────────────┐
 start ─────────►│ ┌─────────────┐  load_in, md_load, md_step,                      │
 clk, rst ──────►│ │ alu_control │  wb_exec, wb_finish                              │──► busy
                 │ │  5-state FSM│─────────────────────┐                            │──► done
                 │ └─────▲───────┘                     ▼                            │
                 │       │ start_is_iter, op_is_div,  ┌──────────────────────────┐ │
                 │       │ b_is_zero, md_last         │       alu_datapath       │ │
 operand_a/b ───►│       └────────────────────────────│ A,B,op,sm input regs     │ │
 opcode ────────►│                                    │   │                      │ │
 signed_mode ───►│                                    │   ├─► alu_addsub (shared)│ │
                 │                                    │   │      ▲   │           │ │
                 │                                    │   ├─► alu_muldiv ────────│ │
                 │                                    │   ├─► alu_logic          │ │
                 │                                    │   ├─► alu_shifter        │ │
                 │                                    │   ▼                      │ │
                 │                                    │ result mux ─► alu_flags  │ │──► result[15:0]
                 │                                    │ result / flag registers  │ │──► Z C N V DBZ ill
                 │                                    └──────────────────────────┘ │
                 └─────────────────────────────────────────────────────────────────┘
```

## Control FSM (`alu_control.v`)

```
IDLE  --start & (MUL|DIV)-->  PREP  --DIV & B==0-->  FINISH --> IDLE
IDLE  --start & other     --> EXEC  --------------------------> IDLE
                              PREP  --otherwise--> ITER (x8) --> FINISH
```

| State | Action (control output) |
|---|---|
| IDLE | wait for `start`; capture inputs (`load_in`) |
| EXEC | write single-cycle result + flags (`wb_exec`) |
| PREP | load operand magnitudes into the MUL/DIV registers, clear counter (`md_load`) |
| ITER | one MUL/DIV iteration per cycle, 8 cycles (`md_step`) |
| FINISH | write MUL/DIV result + flags (`wb_finish`) |

Binary state encoding, two-always-block style. `busy = (state != IDLE)`; `done` is a registered pulse of `wb_exec | wb_finish`.

## Datapath (`alu_datapath.v`)

* **Input registers** capture A, B, opcode and `signed_mode` on `load_in`, so inputs only need to be valid for one cycle.
* **One shared adder** (`alu_addsub`). Its operands are muxed:
  * EXEC: `A ± B` (ADD/SUB) or `A ± 1` (INC/DEC)
  * ITER: operands requested by `alu_muldiv`
* **Result mux** selects adder / logic / shifter output in EXEC, or the sign-corrected MUL/DIV result in FINISH.
* **Result and flag registers** are written only at writeback, so they hold their value between transactions.

## Iterative multiplier / divider (`alu_muldiv.v`)

Registers: `ACC` (product high half / partial remainder), `Q` (multiplier → product low half / dividend → quotient), `M` (multiplicand / divisor), 3-bit counter.

**MUL — shift-and-add, product shifts right**
```
{cout,sum} = ACC + (Q[0] ? M : 0)
ACC <= {cout, sum[7:1]} ;  Q <= {sum[0], Q[7:1]}
```

**DIV — restoring, non-performing** (a failed subtraction is not written back, so there is no extra restore cycle)
```
Rsh = {ACC[6:0], Q[7]}      out = ACC[7]
{borrow,diff} = Rsh - M
ok  = out | ~borrow
ACC <= ok ? diff : Rsh ;  Q <= {Q[6:0], ok}
```

**Signed mode** uses sign-magnitude pre/post processing: magnitudes are taken in PREP, the unsigned core runs for 8 iterations, and the sign correction of product / quotient / remainder is applied combinationally for FINISH.

## Other units

* `alu_logic.v` — combinational bitwise unit (7 ops).
* `alu_shifter.v` — single-cycle barrel shifter. Each operation uses one guard bit so the carry-out falls out of the same shift; synthesis maps it to a 3-level (1, 2, 4) mux network.
* `alu_flags.v` — combinational next-value logic for Z, C, N, V, DBZ, evaluated on the value about to be written into the result register.
