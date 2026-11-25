# RTL → GDSII Flow

| # | Stage | Tool | Command | Output |
|---|---|---|---|---|
| 1 | RTL simulation | Icarus Verilog, GTKWave | `scripts/run_all_tests.sh` | `sim/logs/`, `sim/waveforms/` |
| 2 | Lint | Verilator, Yosys | `verification/lint/lint.sh` | `verification/reports/` |
| 3 | Synthesis | Yosys + ABC | `synthesis/scripts/run_synth.sh` | `synthesis/netlist/alu_top_sky130.v`, area in `synthesis/reports/` |
| 4 | Pre-layout STA | OpenSTA | `sta/scripts/run_sta.sh` | `sta/reports/summary.rpt` |
| 5 | Floorplan → GDSII + signoff | LibreLane (OpenROAD, Magic, KLayout, Netgen) | `physical_design/scripts/run_flow.sh` | `physical_design/gds/`, `results/final/metrics.json` |
| 6 | View layout | KLayout / OpenROAD GUI | `run_flow.sh klayout` / `run_flow.sh openroad` | screenshots → `docs/images/` |

## Environment

* **Front end** (steps 1–3): OSS CAD Suite (`iverilog`, `vvp`, `gtkwave`, `verilator`, `yosys`).
* **Back end** (steps 4–6): LibreLane, installed with Nix. Enter it with `nix-shell ~/librelane/shell.nix`. It provides OpenROAD, OpenSTA, Magic, KLayout, Netgen and fetches the sky130 PDK on the first run.
* `scripts/check_tools.sh` lists what is installed.

## Inputs to the physical flow

* `physical_design/config/config.json` — LibreLane configuration:
  * `DESIGN_NAME: alu_top`, RTL file list, `VERILOG_INCLUDE_DIRS: rtl/include`
  * `CLOCK_PORT: clk`, `CLOCK_PERIOD: 10` (ns)
  * `PNR_SDC_FILE` / `SIGNOFF_SDC_FILE: constraints/alu.sdc`
  * `FP_CORE_UTIL: 40` %, `PL_TARGET_DENSITY_PCT: 50` %
  * PDN straps at 30 µm pitch (the default pitch is too large for a block this small)
* `constraints/alu.sdc` — 10 ns clock, 0.25 ns uncertainty, I/O delays = 20 % of the period, sky130 inverter driving the inputs, 33 fF output load, 5 % derate.

## What LibreLane does (Classic flow)

1. **Lint + synthesis** (Verilator, Yosys/ABC → sky130_fd_sc_hd netlist)
2. **Floorplan** — die/core size from `FP_CORE_UTIL`, rows, I/O pins
3. **Tap / endcap cells**, **power grid** (PDN rings + straps)
4. **Global placement → resizing/buffering → detailed placement**
5. **Clock tree synthesis** (TritonCTS)
6. **Global + detailed routing** (FastRoute, TritonRoute), fill cells
7. **RC extraction** (OpenRCX → SPEF) and **multi-corner STA** (OpenSTA)
8. **GDS stream-out** (Magic, KLayout), **DRC** (Magic + KLayout), **LVS** (Netgen), antenna check

Every step's logs and reports are in `physical_design/config/runs/RUN_<date>/<nn>-<step>/`.

## Signoff criteria (from `results/final/metrics.json`)

| Metric | Target |
|---|---|
| `timing__setup__ws` (worst setup slack, all corners) | ≥ 0 |
| `timing__hold__ws` (worst hold slack, all corners) | ≥ 0 |
| `magic__drc_error__count`, `klayout__drc_error__count` | 0 |
| `design__lvs_error__count` | 0 |
| Antenna violations | 0 (or fixed with diodes) |

## Fixing common problems

| Symptom | Try |
|---|---|
| Negative setup slack | Increase `CLOCK_PERIOD` (e.g. 12–15 ns), or lower `FP_CORE_UTIL` |
| Hold violations | Usually fixed automatically by the resizer; check the hold report in the run directory |
| Routing congestion / DRC after routing | Lower `FP_CORE_UTIL` (30–35) and `PL_TARGET_DENSITY_PCT` |
| PDN errors on a small die | Reduce `PDN_VPITCH` / `PDN_HPITCH` or set `FP_SIZING: absolute` with a `DIE_AREA` |
| "variable not recognised" | Check the variable name for your LibreLane version in the docs (some were renamed from OpenLane 2) |

Change one variable at a time and compare `metrics.json` between runs.
