#=============================================================================
# vivado_synth.tcl : non-project, out-of-context synthesis of alu_top
#   vivado -mode batch -source scripts/vivado/vivado_synth.tcl
# Reports land in build/synth/. Check build/synth/synth.log for
# "inferred latch" / "multi-driven" messages (there should be none).
#=============================================================================
set root [file normalize [file join [file dirname [info script]] .. ..]]
set part xc7a35tcpg236-1
set out  [file join $root build synth]
file mkdir $out

read_verilog [glob [file join $root rtl * *.v]]
read_xdc     [file join $root constraints alu_top.xdc]

synth_design -top alu_top -part $part -mode out_of_context \
             -include_dirs [list [file join $root rtl include]]

report_utilization    -file [file join $out utilization.rpt]
report_timing_summary -file [file join $out timing_summary.rpt]
write_checkpoint -force [file join $out alu_top_synth.dcp]
