# Verification Plan

## Strategy

Bottom-up: each arithmetic block is verified **exhaustively** on its own, then the full ALU is verified with a self-checking system testbench whose reference model is independent of the RTL algorithms.

| Level | Testbench | DUT | Method | Size |
|---|---|---|---|---|
| Unit | `tb/unit/tb_alu_addsub.v` | `alu_addsub` | exhaustive: every A, B, add/sub | 131,072 vectors |
| Unit | `tb/unit/tb_alu_shifter.v` | `alu_shifter` | exhaustive: 5 ops × 256 A × 8 amounts | 10,240 vectors |
| Unit | `tb/unit/tb_alu_muldiv.v` | `alu_muldiv` + `alu_addsub` | exhaustive: all operand pairs, MUL/DIV, signed/unsigned (divisor 0 excluded, covered at top level); also checks `last` on exactly the 8th step | 261,632 ops (`QUICK` = sampled) |
| System | `tb/integration/tb_alu_top.v` | `alu_top` | directed + sequential + random with scoreboard | 8 sections, 1000 random txns |

## System testbench architecture

* **Driver** — tasks that drive `start` / opcode / operands on the falling edge.
* **Monitor** — on every rising edge records each accepted transaction (`start & ~busy & ~rst`) into a scoreboard FIFO; on every `done` pops and checks the oldest entry.
* **Reference model** — plain integer arithmetic (`*`, `/`, `%`, bit-by-bit shift loops), *not* the DUT's shift-add / restoring algorithms. Expected result, flags **and latency** are checked.
* **Protocol checks** — continuous checks of the `done` / `busy` / result-retention rules.
* **Watchdog** — per-transaction timeout (40 cycles; longest legal op is 11) and a global timeout.
* Opcodes are re-declared in the testbench from the specification, so an encoding mistake in `alu_defs.vh` would be caught.

## Test sections (`tb_alu_top`)

1. Reset
2. Arithmetic, unsigned mode
3. Arithmetic, signed mode
4. Logical
5. Shifts and rotates
6. Illegal opcodes
7. Sequential behaviour (back-to-back, `start` while busy, reset during an operation, result retention)
8. Randomized (1000 transactions)

## Feature checklist

| Feature | Covered by |
|---|---|
| All 18 opcodes, both `signed_mode` values | unit TBs + sections 2–5, 8 |
| Flags Z/C/N/V/DBZ, `illegal_op` | sections 2–6 |
| DIV by zero (result + 2-cycle latency) | section 2/3 |
| Signed −128 ÷ −1 overflow | section 3 |
| Shift amount 0 (C = 0) | `tb_alu_shifter`, section 5 |
| Latency 1 / 10 / 2 | scoreboard latency check |
| `start` ignored while busy | section 7 |
| Back-to-back start in the `done` cycle | section 7 |
| Synchronous reset aborts operation | section 7 |
| Result/flag retention | protocol checker |

## Pass criteria

* Unit TBs print `... 0 failed => PASS`.
* System TB prints `RESULT : ALL TESTS PASSED`, with no `FAIL` / `FATAL` lines.
* `sim/iverilog/run_sim.sh` returns a non-zero exit status otherwise.

## How to run

```bash
scripts/run_all_tests.sh            # lint + all TBs (exhaustive MUL/DIV)
scripts/run_all_tests.sh --quick    # sampled MUL/DIV
sim/iverilog/run_sim.sh tb_alu_top  # single testbench, log in sim/logs/
gtkwave sim/waveforms/tb_alu_top.vcd
```

## Next steps

* Gate-level simulation of the post-synthesis / post-route netlist (`synthesis/netlist/alu_top_final.v`) with the sky130 cell models.
* Formal equivalence RTL vs. netlist (Yosys `eqy`) — `verification/formal/`.
* Code coverage with Verilator `--coverage` — `verification/coverage/`.
