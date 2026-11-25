#=============================================================================
# vivado_sim.tcl : create a Vivado project and run a behavioral simulation
#
# Batch (from the repository root):
#   vivado -mode batch -source scripts/vivado/vivado_sim.tcl                      ;# tb_alu_top
#   vivado -mode batch -source scripts/vivado/vivado_sim.tcl -tclargs tb_alu_muldiv
#
# GUI Tcl console:
#   cd <path>/8bit-Sequential-ALU-RTL-to-GDSII
#   source scripts/vivado/vivado_sim.tcl
#=============================================================================
set tb_top tb_alu_top
if {[info exists argv] && [llength $argv] > 0} { set tb_top [lindex $argv 0] }

set root [file normalize [file join [file dirname [info script]] .. ..]]
set part xc7a35tcpg236-1          ;# Artix-7 (Basys 3); change to your device
set inc  [file join $root rtl include]

create_project -force alu_sim [file join $root build vivado_sim] -part $part

# ---- design sources (rtl/<block>/*.v + header) ----
add_files -fileset sources_1 [glob [file join $root rtl * *.v]]
add_files -fileset sources_1 [file join $inc alu_defs.vh]
set_property file_type {Verilog Header} [get_files alu_defs.vh]
set_property include_dirs [list $inc] [get_filesets sources_1]
set_property top alu_top [get_filesets sources_1]

# ---- constraints ----
add_files -fileset constrs_1 [file join $root constraints alu_top.xdc]

# ---- simulation sources (tb/unit + tb/integration) ----
add_files -fileset sim_1 [glob [file join $root tb * *.v]]
set_property include_dirs [list $inc] [get_filesets sim_1]
set_property top     $tb_top        [get_filesets sim_1]
set_property top_lib xil_defaultlib [get_filesets sim_1]
set_property -name {xsim.simulate.log_all_signals} -value {true} -objects [get_filesets sim_1]

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

launch_simulation
run -all
