# 8-bit Sequential ALU — RTL to GDSII

An 8-bit multi-cycle ALU in Verilog-2001, implemented from RTL to GDSII on the **SkyWater SKY130** open PDK using an open-source flow (Icarus · Verilator · Yosys · OpenSTA · LibreLane/OpenROAD · Magic · KLayout · Netgen).

**Design in one line:** 18 instructions (arithmetic, logic, shift/rotate), an iterative shift-and-add multiplier and restoring divider sharing a **single 8-bit adder**, a 5-state FSM, a `start / busy / done` handshake and Z/C/N/V/DBZ flags.

| | |
|---|---|
| Data width | 8-bit operands, 16-bit result (`{remainder, quotient}` for DIV) |
| Opcodes | 5-bit, 18 defined, others flagged `illegal_op` |
| Latency | 1 cycle (single-cycle ops) · 10 cycles (MUL/DIV) · 2 cycles (DIV by 0) |
| Reset | synchronous, active-high |
| Target clock | 10 ns (100 MHz) |
| Technology | sky130A, `sky130_fd_sc_hd` standard cells |


## Opcodes (5 bits; shift amount = `operand_b[2:0]`)

| ADD 00000 | SUB 00001 | MUL 00010 | DIV 00011 | INC 00100 | DEC 00101 |
|---|---|---|---|---|---|
| **AND 01000** | **OR 01001** | **XOR 01010** | **NOT 01011** | **NAND 01100** | **NOR 01101** |
| **XNOR 01110** | **LSL 10000** | **LSR 10001** | **ASR 10010** | **ROL 10011** | **ROR 10100** |


## Expected simulation output

Each transaction prints one line, e.g.

```
PASS  #9  MUL  u a=05 b=05 -> res=0019 ZCNV=0000 dbz=0 ill=0 lat=10
```

The system test ends with `RESULT : ALL TESTS PASSED`; unit tests end with `... 0 failed => PASS`.

## Results (sky130A, 10 ns clock)

| | |
|---|---|
| Standard cells | 1,250 (77 flip-flops), 10,541 µm² cell area |
| Die | 152.9 µm × 163.6 µm, 52.6 % utilization |
| Timing, typical corner | setup slack **+4.32 ns** (fmax ≈ 176 MHz), hold +0.35 ns |
| Timing, slow corner (ss, 100 °C, 1.60 V) | setup slack −0.94 ns (fmax ≈ 91 MHz) |
| Power, typical corner | 1.39 mW |
| DRC (Magic + KLayout) / LVS / antenna | **0 / clean / 0** |

Full breakdown: [`docs/physical_design/physical_design_results.md`](docs/physical_design/physical_design_results.md).

<p align="center"><img src="docs/images/layout_klayout.png" width="480" alt="Final GDSII layout of alu_top in KLayout"></p>

## Status

| Stage | Tool | Status |
|---|---|---|
| RTL design | Verilog-2001 | ✅ done |
| Simulation | Icarus Verilog / Vivado xsim | ✅ 4 testbenches pass (1,161/1,161 system checks) |
| Lint | Verilator `-Wall`, Yosys `check -assert` | ✅ clean (reviewed waivers in `verification/lint/waivers.vlt`) |
| Synthesis | Yosys + ABC (sky130_fd_sc_hd) | ✅ |
| Floorplan → CTS → Route | LibreLane 3 / OpenROAD | ✅ |
| Signoff STA (9 corners) | OpenSTA | ✅ tt/ff meet 100 MHz · ⚠️ ss misses by 0.94 ns |
| DRC / LVS / antenna | Magic, KLayout, Netgen | ✅ 0 / match / 0 |
| GDSII | Magic / KLayout | ✅ `physical_design/gds/alu_top.gds` |

## Waveforms

Generated from `sim/waveforms/tb_alu_top.vcd`.

**Overview:** reset, then back-to-back single-cycle operations
![Waveform overview](docs/images/waveform_overview.png)

**Signed MUL** (FD × 05 = FFF1, i.e. −3 × 5 = −15): PREP → 8 × ITER → FINISH, 10 cycles
![MUL waveform](docs/images/waveform_mul.png)

**DIV** (64 / 05 → quotient 14, remainder 00)
![DIV waveform](docs/images/waveform_div.png)

**Divide by zero:** `divide_by_zero` is set after 2 cycles
![Divide-by-zero waveform](docs/images/waveform_div_by_zero.png)

**Flags:** signed ADD 7F + 01 = 80 sets overflow and negative
![Flags waveform](docs/images/waveform_flags.png)

## Physical design views

| Floorplan + power grid | Placement |
|---|---|
| ![Floorplan](docs/images/floorplan.png) | ![Placement](docs/images/placement.png) |
| **Clock tree** | **Routing** |
| ![Clock tree](docs/images/cts.png) | ![Routing](docs/images/routing.png) |

**Close-up of the GDS** (sky130 layers in KLayout: standard cells, local interconnect, metal 1–2 and the power straps)
![KLayout zoom](docs/images/layout_klayout_zoom.png)

## Author

Nihal Singh Bisht
