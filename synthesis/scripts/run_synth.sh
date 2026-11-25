#!/usr/bin/env bash
#=============================================================================
# run_synth.sh : Yosys synthesis of alu_top
#
#   1. generic synthesis      (synthesis.ys, no PDK needed)
#   2. sky130 mapping         (sky130_fd_sc_hd, typical corner) if PDK found
#
# Usage:   synthesis/scripts/run_synth.sh [clock_period_ns]   (default 10)
# Needs:   PDK_ROOT pointing at the folder that contains sky130A
#          (ciel/volare default: ~/.ciel or ~/.volare)
#
# Outputs
#   synthesis/netlist/alu_top_generic.v
#   synthesis/netlist/alu_top_sky130.v     <- used by sta/scripts/run_sta.sh
#   synthesis/reports/generic_stat.rpt
#   synthesis/reports/sky130_stat.rpt       cell count + area (um^2)
#   synthesis/reports/synth.log
#
# NOTE: LibreLane runs its own synthesis inside the physical-design flow.
# This script is for learning / checking the netlist on its own.
#=============================================================================
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
PERIOD_NS="${1:-10}"
mkdir -p synthesis/netlist synthesis/reports

echo ">> [1/2] generic synthesis"
yosys -q -l synthesis/reports/generic_synth.log -s synthesis/scripts/synthesis.ys
echo "   -> synthesis/reports/generic_stat.rpt"

for cand in "${PDK_ROOT:-}" "$HOME/.ciel" "$HOME/.volare"; do
    if [ -n "$cand" ] && [ -d "$cand/sky130A" ]; then PDK_ROOT="$cand"; break; fi
done
LIB="${PDK_ROOT:-}/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
if [ ! -f "$LIB" ]; then
    echo ">> [2/2] skipped: sky130 liberty not found."
    echo "   Set PDK_ROOT (e.g. export PDK_ROOT=~/.ciel) after installing the PDK."
    exit 0
fi

echo ">> [2/2] sky130_fd_sc_hd mapping (clock ${PERIOD_NS} ns)"
SRCS="$(grep -E '^rtl/.*\.v$' rtl/filelist.f | tr '\n' ' ')"
PERIOD_PS=$(awk "BEGIN{print int($PERIOD_NS*1000)}")
yosys -q -l synthesis/reports/synth.log -p "
    read_verilog -Irtl/include $SRCS
    hierarchy -check -top alu_top
    synth -top alu_top -flatten
    dfflibmap -liberty $LIB
    abc -D $PERIOD_PS -liberty $LIB
    hilomap -singleton -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO
    setundef -zero
    splitnets
    opt_clean -purge
    check -assert
    tee -o synthesis/reports/sky130_stat.rpt stat -liberty $LIB
    write_verilog -noattr -noexpr -nohex -nodec synthesis/netlist/alu_top_sky130.v
"
echo "   -> synthesis/netlist/alu_top_sky130.v"
echo "   -> synthesis/reports/sky130_stat.rpt"
