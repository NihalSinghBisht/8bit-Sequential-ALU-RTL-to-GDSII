# Physical Design Results

> Fill this in after the first successful `physical_design/scripts/run_flow.sh` run.
> Every number comes from `results/final/metrics.json` (metric name in brackets) or
> from the step reports in `physical_design/config/runs/RUN_<date>/`.

## Run information

| | |
|---|---|
| Date | |
| LibreLane version | `librelane --version` |
| PDK / library | sky130A / sky130_fd_sc_hd |
| Clock period | 10 ns (100 MHz) |
| Core utilization target | 40 % |

## Synthesis (Yosys)

| Metric | Value |
|---|---|
| Standard cells (`design__instance__count`) | |
| Flip-flops | |
| Cell area, µm² (`design__instance__area`) | |

## Floorplan / placement

| Metric | Value |
|---|---|
| Die area, µm² (`design__die__area`) | |
| Core area, µm² (`design__core__area`) | |
| Final utilization (`design__instance__utilization`) | |

## Timing (post-route, multi-corner)

| Metric | Value |
|---|---|
| Worst setup slack, ns (`timing__setup__ws`) | |
| Worst hold slack, ns (`timing__hold__ws`) | |
| Total negative setup slack (`timing__setup__tns`) | |
| Achievable fmax (1 / (period − WNS)) | |

## Power (typical corner)

| Metric | Value |
|---|---|
| Total power (`power__total`) | |

## Routing and signoff

| Check | Value |
|---|---|
| Total wirelength, µm (`route__wirelength`) | |
| Magic DRC errors (`magic__drc_error__count`) | |
| KLayout DRC errors (`klayout__drc_error__count`) | |
| LVS errors (`design__lvs_error__count`) | |
| Antenna violations (`antenna__violating__nets`) | |

## Layout screenshots

Save in `docs/images/` and link here:

* Floorplan
* Placement
* Clock tree
* Routing
* Final GDS (KLayout)
