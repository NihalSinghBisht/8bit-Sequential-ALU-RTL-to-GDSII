# 8-bit Sequential ALU — RTL to GDSII

An 8-bit multi-cycle ALU in Verilog-2001, verified with self-checking testbenches and implemented from RTL to GDSII on the **SkyWater SKY130** open PDK using an open-source flow (Icarus · Verilator · Yosys · OpenSTA · LibreLane/OpenROAD · Magic · KLayout · Netgen).

**Design in one line:** 18 instructions (arithmetic, logic, shift/rotate), an iterative shift-and-add multiplier and restoring divider sharing a **single 8-bit adder**, a 5-state FSM, a `start / busy / done` handshake and Z/C/N/V/DBZ flags.

| | |
|---|---|
| Data width | 8-bit operands, 16-bit result (`{remainder, quotient}` for DIV) |
| Opcodes | 5-bit, 18 defined, others flagged `illegal_op` |
| Latency | 1 cycle (single-cycle ops) · 10 cycles (MUL/DIV) · 2 cycles (DIV by 0) |
| Reset | synchronous, active-high |
| Target clock | 10 ns (100 MHz) |
| Technology | sky130A, `sky130_fd_sc_hd` standard cells |

## Repository layout

```
rtl/
  include/alu_defs.vh        opcode + FSM-state localparams (included inside modules)
  top/alu_top.v              top level: ports, control + datapath instances
  control/alu_control.v      5-state FSM (IDLE, EXEC, PREP, ITER, FINISH), busy/done
  datapath/alu_datapath.v    input regs, operand muxes, result/flag registers
  datapath/alu_addsub.v      the single shared 8-bit adder/subtractor
  datapath/alu_muldiv.v      iterative MUL/DIV (ACC, Q, M, counter, sign handling)
  datapath/alu_logic.v       AND OR XOR NOT NAND NOR XNOR
  datapath/alu_shifter.v     LSL LSR ASR ROL ROR (single-cycle barrel shifter)
  flags/alu_flags.v          next-value logic for Z C N V DBZ
  filelist.f                 compile order, used by all open-source scripts
tb/
  unit/tb_alu_addsub.v       exhaustive, 131,072 vectors
  unit/tb_alu_shifter.v      exhaustive, 10,240 vectors
  unit/tb_alu_muldiv.v       exhaustive, 261,632 MUL/DIV ops (define QUICK for a sample)
  integration/tb_alu_top.v   directed + sequential + 1000 random, scoreboard, watchdog
constraints/
  alu.sdc                    ASIC timing constraints (OpenSTA / LibreLane)
  alu_top.xdc                FPGA constraints (Vivado)
sim/        iverilog/run_sim.sh, verilator/run_lint.sh, logs/, waveforms/
verification/lint/lint.sh    Verilator + Yosys structural checks
synthesis/  scripts/synthesis.ys (generic), scripts/run_synth.sh (sky130), netlist/, reports/
sta/        scripts/run_sta.sh + sta.tcl (pre-layout OpenSTA), reports/
physical_design/
  config/config.json         LibreLane configuration
  scripts/run_flow.sh        run the flow, collect outputs, open KLayout / OpenROAD GUI
  gds/ def/ odb/ spef/ lef/ lib/ reports/   collected final views
scripts/    check_tools.sh, run_all_tests.sh, clean.sh, vivado/ (Vivado + xsim scripts)
docs/       specification, architecture, decisions, verification plan, PD flow + results
results/    final metrics, figures, tables
```

## Quick start

All commands run from the repository root.

```bash
scripts/check_tools.sh                      # what's installed?

# 1. Simulation (Icarus + GTKWave)
sim/iverilog/run_sim.sh                     # system test (tb_alu_top)
sim/iverilog/run_sim.sh tb_alu_muldiv --quick
scripts/run_all_tests.sh --quick            # lint + all four testbenches + summary
gtkwave sim/waveforms/tb_alu_top.vcd

# 2. Lint
verification/lint/lint.sh                   # Verilator -Wall + Yosys check -assert

# 3. Synthesis (Yosys)
synthesis/scripts/run_synth.sh              # generic + sky130 netlist, area report

# 4. Pre-layout STA (OpenSTA, inside the LibreLane shell)
sta/scripts/run_sta.sh                      # sta/reports/summary.rpt

# 5. Physical design (LibreLane, inside its nix-shell)
physical_design/scripts/run_flow.sh         # RTL -> GDSII, copies final views into the repo
physical_design/scripts/run_flow.sh klayout # view the GDS
physical_design/scripts/run_flow.sh openroad
```

Steps 3–5 need the sky130 PDK. LibreLane downloads it on its first run, or you can set `PDK_ROOT` (e.g. `~/.ciel`) yourself.

Vivado users: see `scripts/vivado/` (`vivado -mode batch -source scripts/vivado/vivado_sim.tcl`).

## Opcodes (5 bits; shift amount = `operand_b[2:0]`)

| ADD 00000 | SUB 00001 | MUL 00010 | DIV 00011 | INC 00100 | DEC 00101 |
|---|---|---|---|---|---|
| **AND 01000** | **OR 01001** | **XOR 01010** | **NOT 01011** | **NAND 01100** | **NOR 01101** |
| **XNOR 01110** | **LSL 10000** | **LSR 10001** | **ASR 10010** | **ROL 10011** | **ROR 10100** |

Full semantics and flag rules: [`docs/specifications/instruction_set.md`](docs/specifications/instruction_set.md).

## Expected simulation output

Each transaction prints one line, e.g.

```
PASS  #9  MUL  u a=05 b=05 -> res=0019 ZCNV=0000 dbz=0 ill=0 lat=10
```

The system test ends with `RESULT : ALL TESTS PASSED`; unit tests end with `... 0 failed => PASS`.

## Status

| Stage | Tool | Status |
|---|---|---|
| RTL design | Verilog-2001 | ✅ done |
| Simulation | Icarus Verilog / Vivado xsim | ✅ all testbenches pass |
| Lint | Verilator, Yosys | ⏳ |
| Synthesis | Yosys + ABC (sky130_fd_sc_hd) | ⏳ |
| Pre-layout STA | OpenSTA | ⏳ |
| Floorplan → Route | LibreLane / OpenROAD | ⏳ |
| Signoff (STA, DRC, LVS) | OpenROAD, Magic, KLayout, Netgen | ⏳ |
| GDSII | Magic / KLayout | ⏳ |

Results are recorded in [`docs/physical_design/physical_design_results.md`](docs/physical_design/physical_design_results.md).

