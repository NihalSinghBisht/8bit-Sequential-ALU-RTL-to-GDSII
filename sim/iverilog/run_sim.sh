#!/usr/bin/env bash
#=============================================================================
# run_sim.sh : compile + run one testbench with Icarus Verilog
#
# Usage (from anywhere):
#   sim/iverilog/run_sim.sh                     # tb_alu_top (system test)
#   sim/iverilog/run_sim.sh tb_alu_addsub       # any testbench under tb/
#   sim/iverilog/run_sim.sh tb_alu_muldiv --quick   # sampled MUL/DIV run
#
# Outputs
#   sim/logs/<tb>.log                 simulation transcript
#   sim/waveforms/tb_alu_top.vcd      waveform (tb_alu_top only)
#   -> gtkwave sim/waveforms/tb_alu_top.vcd
#
# Exit status is 0 only if the testbench reports PASS and no FAIL/FATAL line.
#=============================================================================
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

TB="${1:-tb_alu_top}"
[ $# -gt 0 ] && shift
DEFS="-DDUMP_VCD"
for arg in "$@"; do
    case "$arg" in
        --quick) DEFS="$DEFS -DQUICK" ;;
        *) echo "unknown option: $arg"; exit 2 ;;
    esac
done

TB_FILE="$(find tb -name "${TB}.v" | head -n 1)"
if [ -z "$TB_FILE" ]; then
    echo "error: ${TB}.v not found under tb/"; exit 1
fi

BUILD=sim/iverilog/build
mkdir -p "$BUILD" sim/logs sim/waveforms

echo ">> compiling $TB"
iverilog -g2001 -Wall $DEFS -s "$TB" -c rtl/filelist.f -o "$BUILD/$TB.vvp" "$TB_FILE"

echo ">> running $TB"
# run inside sim/waveforms so $dumpfile() writes the VCD there
( cd sim/waveforms && vvp -n "../../$BUILD/$TB.vvp" ) | tee "sim/logs/$TB.log"

if grep -qE '^(FAIL|FATAL)|TESTS FAILED' "sim/logs/$TB.log" ||
   ! grep -qE '=> PASS|ALL TESTS PASSED' "sim/logs/$TB.log"; then
    echo ">> $TB: FAILED (see sim/logs/$TB.log)"; exit 1
fi
echo ">> $TB: PASSED"
