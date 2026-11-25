#=============================================================================
# alu.sdc : timing constraints for the ASIC flow (OpenSTA / OpenROAD / LibreLane)
#
# Used by:
#   * sta/scripts/run_sta.sh                       (pre-layout STA on the Yosys netlist)
#   * physical_design/config/config.json           (PNR_SDC_FILE and SIGNOFF_SDC_FILE)
#
# The clock period comes from $CLOCK_PERIOD when the tool sets it (LibreLane
# does, from config.json), otherwise it defaults to 10 ns = 100 MHz, matching
# constraints/alu_top.xdc used for the FPGA flow.
#
# Design notes
#   * One clock domain (clk). rst is SYNCHRONOUS, so it is an ordinary data
#     input and gets an input delay like every other input.
#   * I/O delays are 20 % of the period: the ALU is assumed to sit between
#     other registered blocks on the same clock.
#=============================================================================

# ---------------- clock ----------------
if { [info exists ::env(CLOCK_PERIOD)] } {
    set clk_period $::env(CLOCK_PERIOD)
} else {
    set clk_period 10.0
}
create_clock -name clk -period $clk_period [get_ports clk]

set_clock_uncertainty 0.25 [get_clocks clk]   ;# jitter + skew margin (pre-CTS)
set_clock_transition  0.15 [get_clocks clk]   ;# ideal-clock slew before CTS

# ---------------- inputs (everything except clk) ----------------
set data_inputs [get_ports {rst start signed_mode operand_a[*] operand_b[*] opcode[*]}]
set io_delay [expr {0.20 * $clk_period}]

set_input_delay  $io_delay -clock clk $data_inputs
set_output_delay $io_delay -clock clk [all_outputs]

# Inputs are assumed to be driven by a small sky130 inverter
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin Y $data_inputs

# Output load: ~33 fF (LibreLane's default OUTPUT_CAP_LOAD), value in pF
set_load 0.0334 [all_outputs]

# ---------------- design rules ----------------
set_max_fanout 10 [current_design]

# 5 % on-chip-variation derate (same as the LibreLane default)
set_timing_derate -early 0.95
set_timing_derate -late  1.05
