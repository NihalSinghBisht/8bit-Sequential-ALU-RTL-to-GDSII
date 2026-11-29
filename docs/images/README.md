# Images

The main README and `docs/physical_design/physical_design_results.md` link to these exact
filenames. Save PNGs here with these names and they show up automatically.

| File | What it shows | Status |
|---|---|---|
| `layout_klayout.png` | Final GDS, full chip (rendered by LibreLane's KLayout step) | ✅ in repo |
| `layout_klayout_zoom.png` | KLayout zoomed in on a few standard cells and metal routing | to add |
| `waveform_overview.png` | GTKWave: whole `tb_alu_top` run (clk, rst, start, busy, done, opcode, operands, result) | to add |
| `waveform_mul.png` | GTKWave: one signed MUL, 10 cycles, FSM `state` going IDLE → PREP → ITER ×8 → FINISH | to add |
| `waveform_div.png` | GTKWave: one DIV plus one divide-by-zero (`divide_by_zero` flag, 2-cycle latency) | to add |
| `waveform_flags.png` | GTKWave: ADD/SUB overflow and carry cases with Z C N V flags | to add |
| `sim_pass_terminal.png` | Terminal: `scripts/run_all_tests.sh` summary with every testbench PASS | to add |
| `floorplan.png` | OpenROAD GUI: die/core outline, IO pins, power grid (PDN) | to add |
| `placement.png` | OpenROAD GUI: placed standard cells | to add |
| `cts.png` | OpenROAD GUI: clock tree (Clock Tree Viewer) | to add |
| `routing.png` | OpenROAD GUI: routed metal layers | to add |
| `timing_report.png` | OpenROAD GUI timing report, or the `sta_postpnr_summary.rpt` table | optional |

Tips

* Use a dark background and crop to the content. Width around 1600 px is plenty.
* For GTKWave, show `opcode` as binary and operands/results as hex. To save the signal list
  for next time, use File → Write Save File → `sim/gtkwave/tb_alu_top.gtkw`.
