#=============================================================================
# sta.tcl : pre-layout static timing analysis with OpenSTA
#
# Reads the sky130-mapped Yosys netlist and constraints/alu.sdc.
# Wire delays are NOT included (no layout yet) - this is a first estimate.
# Post-route timing (with SPEF parasitics) comes from the LibreLane run.
#
# Invoked by sta/scripts/run_sta.sh, which sets LIB, NETLIST and REPORT_DIR.
#=============================================================================
read_liberty $::env(LIB)
read_verilog $::env(NETLIST)
link_design  alu_top
read_sdc     constraints/alu.sdc

set rpt $::env(REPORT_DIR)

# worst setup (max) and hold (min) path, with slews and loads
report_checks -path_delay max -fields {slew cap} -digits 3 > $rpt/setup_paths.rpt
report_checks -path_delay min -fields {slew cap} -digits 3 > $rpt/hold_paths.rpt

# design-rule violations (slew / capacitance / fanout)
report_check_types -max_slew -max_capacitance -max_fanout -violators > $rpt/drv_violations.rpt

# one-glance summary: worst setup slack, worst hold slack, total negative slack
report_worst_slack -max  > $rpt/summary.rpt
report_worst_slack -min >> $rpt/summary.rpt
report_tns              >> $rpt/summary.rpt
