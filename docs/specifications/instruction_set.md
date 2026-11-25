# Instruction Set

Opcode bits `[4:3]` give the class: `00` arithmetic, `01` logic, `10` shift/rotate.
Shift amount `n = operand_b[2:0]` (0–7). `signed_mode` affects only MUL and DIV.

## Arithmetic

| Mnemonic | Opcode | Operation | Result | Flags |
|---|---|---|---|---|
| ADD | `00000` | A + B | `{8'h00, sum}` | Z,N from sum; C = carry-out; V = signed overflow |
| SUB | `00001` | A − B | `{8'h00, diff}` | Z,N; C = **borrow** (1 when A < B unsigned); V = signed overflow |
| MUL | `00010` | A × B | 16-bit product | Z,N from the 16-bit product; C = V = product does not fit in 8 bits |
| DIV | `00011` | A ÷ B | `{remainder, quotient}` | Z,N from quotient; C = 0; V = −128 ÷ −1 (signed); DBZ |
| INC | `00100` | A + 1 | `{8'h00, sum}` | as ADD |
| DEC | `00101` | A − 1 | `{8'h00, diff}` | as SUB |

**MUL "does not fit":** unsigned → `result[15:8] != 0`; signed → `result[15:8]` is not the sign-extension of `result[7]`.

**DIV rules**
* Signed DIV truncates toward zero; the remainder takes the sign of the dividend.
* Divide by zero (RISC-V convention): quotient = `8'hFF`, remainder = A, `divide_by_zero = 1`, latency 2.
* Signed −128 ÷ −1: quotient = `8'h80`, remainder = 0, `overflow_flag = 1`.

## Logic (C = V = 0)

| Mnemonic | Opcode | Operation |
|---|---|---|
| AND | `01000` | A & B |
| OR | `01001` | A \| B |
| XOR | `01010` | A ^ B |
| NOT | `01011` | ~A (B ignored) |
| NAND | `01100` | ~(A & B) |
| NOR | `01101` | ~(A \| B) |
| XNOR | `01110` | ~(A ^ B) |

## Shift / rotate (V = 0, C = carry-out)

| Mnemonic | Opcode | Operation | C |
|---|---|---|---|
| LSL | `10000` | A << n | last bit shifted out |
| LSR | `10001` | A >> n (zero fill) | last bit shifted out |
| ASR | `10010` | A >>> n (sign fill) | last bit shifted out |
| ROL | `10011` | rotate left by n | bit that wrapped around |
| ROR | `10100` | rotate right by n | bit that wrapped around |

For `n = 0` the result is A and C = 0.

## Illegal opcodes

Any other code: `result = 0`, all flags 0, `illegal_op = 1`, latency 1.

## Flag summary

| Class | Z | N | C | V | DBZ |
|---|---|---|---|---|---|
| ADD/SUB/INC/DEC | res[7:0]==0 | res[7] | carry/borrow | signed ovf | 0 |
| MUL | res==0 | res[15] | doesn't fit | = C | 0 |
| DIV | quotient==0 | quotient[7] | 0 | −128/−1 | B==0 |
| Logic | res[7:0]==0 | res[7] | 0 | 0 | 0 |
| Shift/rotate | res[7:0]==0 | res[7] | carry-out | 0 | 0 |
| Illegal | 0 | 0 | 0 | 0 | 0 |
