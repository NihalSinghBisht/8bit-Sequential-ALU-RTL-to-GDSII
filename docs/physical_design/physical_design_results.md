# Physical Design Results

Numbers come from `results/final/metrics.json` (the metric name is in brackets) and from the
reports in `physical_design/reports/`. Re-run with `physical_design/scripts/run_flow.sh`.

## Run information

| | |
|---|---|
| Date | 2026-11-29 |
| Flow | LibreLane 3.0.17, Classic flow |
| PDK / library | sky130A / sky130_fd_sc_hd |
| Clock period | 10 ns (100 MHz) |
| Core utilization target | 40 % (`FP_CORE_UTIL`) |
| STA corners | 9 (ss/tt/ff × min/nom/max RC) |

## Cells and area

| Metric | Value |
|---|---|
| Flip-flops (`design__instance__count__class:sequential_cell`) | 77 |
| Combinational logic cells (`…:multi_input_combinational_cell`) | 672 |
| Timing-repair buffers (`…:timing_repair_buffer`) | 181 |
| Clock-tree buffers (`…:clock_buffer`) | 20 |
| Standard cells incl. tap cells, excl. fill (`design__instance__count__stdcell`) | 1,250 |
| Standard-cell area, µm² (`design__instance__area__stdcell`) | 10,541 |
| Die size | 152.9 µm × 163.6 µm |
| Die area, µm² (`design__die__area`) | 25,019 |
| Core area, µm² (`design__core__area`) | 20,039 |
| Final utilization (`design__instance__utilization`) | 52.6 % |

## Timing (post-route, parasitics extracted)

| Corner | Setup WNS (ns) | Hold WNS (ns) |
|---|---|---|
| tt, 25 °C, 1.80 V (nom) | **+4.32** | +0.35 |
| ff, −40 °C, 1.95 V (nom) | +5.81 | +0.12 |
| ss, 100 °C, 1.60 V (nom) | −0.79 | +0.91 |
| ss, 100 °C, 1.60 V (max RC, worst) | **−0.94** | +0.92 |

* **Hold is clean in every corner** (`timing__hold_vio__count` = 0).
* **Setup meets 100 MHz at typical and fast corners.** fmax at typical ≈ 1 / (10 − 4.32) ns ≈ **176 MHz**.
* **The slow corner misses by 0.94 ns** (36 endpoints, TNS −6.35 ns). fmax at ss ≈ 1 / 10.94 ns ≈ **91 MHz**.
  All failing paths are register-to-register. The worst one starts at the operand register
  `u_datapath.a_r[3]`, goes through the ALU result logic and the zero-detect, and ends at the
  `zero_flag` register, because the flags are computed from the result in the same cycle. To close
  the slow corner too, either relax `CLOCK_PERIOD` to 11–12 ns or register the result before
  computing the flags (one extra cycle of latency).
* Worst path reports: `physical_design/reports/critical_path_max_ss_100C_1v60.rpt` and
  `critical_path_nom_tt_025C_1v80.rpt`; all corners in `sta_postpnr_summary.rpt`.

## Power (typical corner)

| Metric | Value |
|---|---|
| Total power (`power__total`) | 1.39 mW |
| Internal | 0.84 mW |
| Switching | 0.56 mW |
| Leakage | 0.02 µW |

## Routing and signoff

| Check | Result |
|---|---|
| Total wirelength (`route__wirelength`) | 32,223 µm |
| Detailed-route DRC errors (`route__drc_errors`) | **0** |
| Magic DRC errors (`magic__drc_error__count`) | **0** |
| KLayout DRC errors (`klayout__drc_error__count`) | **0** |
| LVS (`design__lvs_error__count`) | **0**: "Circuits match uniquely" |
| Antenna violations (`antenna__violating__nets`) | **0** |
| Max-slew / max-cap / max-fanout warnings (ss corner only) | 8 / 1 / 1 |

## Layout

![Final GDS rendered by KLayout](../images/layout_klayout.png)

| Floorplan + power grid | Placement | Clock tree | Routing |
|---|---|---|---|
| ![](../images/floorplan.png) | ![](../images/placement.png) | ![](../images/cts.png) | ![](../images/routing.png) |
