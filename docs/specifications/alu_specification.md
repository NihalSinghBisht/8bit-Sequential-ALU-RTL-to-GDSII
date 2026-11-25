# ALU Specification

## Interface (`alu_top`)

| Port | Dir | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | clock, all registers on the rising edge |
| `rst` | in | 1 | **synchronous**, active-high; aborts any operation (no `done`) |
| `start` | in | 1 | request; sampled only when `busy = 0` |
| `operand_a` | in | 8 | operand A |
| `operand_b` | in | 8 | operand B (for shifts only `operand_b[2:0]` is used) |
| `opcode` | in | 5 | operation, see [instruction_set.md](instruction_set.md) |
| `signed_mode` | in | 1 | 1 = two's-complement MUL/DIV, 0 = unsigned |
| `result` | out | 16 | result; DIV packs `{remainder, quotient}` |
| `quotient` | out | 8 | `= result[7:0]` (meaningful after DIV) |
| `remainder` | out | 8 | `= result[15:8]` (meaningful after DIV) |
| `busy` | out | 1 | 1 while an operation is in progress |
| `done` | out | 1 | one-cycle pulse when `result`/flags are updated |
| `zero_flag` | out | 1 | Z |
| `carry_flag` | out | 1 | C (carry / borrow / shifter carry-out / MUL does-not-fit) |
| `negative_flag` | out | 1 | N |
| `overflow_flag` | out | 1 | V (signed overflow) |
| `divide_by_zero` | out | 1 | DBZ |
| `illegal_op` | out | 1 | opcode not defined |

## Handshake

* `start` is sampled only in IDLE (`busy = 0`). Operands, opcode and `signed_mode` must be valid **only in the cycle `start` is sampled**; they are captured into internal registers.
* `busy = 1` from the cycle after acceptance until the result is written.
* `done = 1` for exactly one cycle. `result` and the flags are valid from that cycle on and are **held** until the next transaction completes or `rst`.
* `done` coincides with the return to IDLE, so a new `start` can be accepted in the same cycle `done` is high (back-to-back operation).
* `start` while `busy` is ignored (not queued).

```
clk      _/‾\_/‾\_/‾\_/‾\_/‾\_
start    ‾‾‾‾\_______________      single-cycle op (e.g. ADD)
busy     ____/‾‾‾\___________
done     ________/‾‾‾\_______
result   ========X  valid   ...
```

## Latency (accepting edge → edge that raises `done`)

| Operation | Cycles | FSM path |
|---|---|---|
| single-cycle ops (ADD … ROR, illegal opcodes) | 1 | IDLE → EXEC → IDLE |
| MUL, DIV | 10 | IDLE → PREP → ITER ×8 → FINISH → IDLE |
| DIV by zero | 2 | IDLE → PREP → FINISH → IDLE |

## Reset

Synchronous, active-high. Clears the FSM to IDLE, the input registers, the MUL/DIV registers, `result`, all flags and `done`.

## Timing target

10 ns clock (100 MHz) on sky130_fd_sc_hd; constraints in `constraints/alu.sdc` (ASIC) and `constraints/alu_top.xdc` (FPGA).
