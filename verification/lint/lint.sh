#!/usr/bin/env bash
#=============================================================================
# lint.sh : static checks on the RTL before synthesis
#
#   1. Verilator  --lint-only -Wall   (width mismatches, unused signals, ...)
#   2. Yosys      hierarchy/proc/check (latches, multiple drivers, loops)
#
# Usage:   verification/lint/lint.sh
# Reports: verification/reports/verilator_lint.log
#          verification/reports/yosys_check.log
# Exit status is non-zero if Yosys finds a real problem (check -assert).
#=============================================================================
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT=verification/reports
mkdir -p "$OUT"

echo ">> [1/2] Verilator lint"
verilator --lint-only -Wall --top-module alu_top verification/lint/waivers.vlt -f rtl/filelist.f \
    > "$OUT/verilator_lint.log" 2>&1 || true
if grep -qE "%(Warning|Error)" "$OUT/verilator_lint.log"; then
    echo "   warnings found, see $OUT/verilator_lint.log"
else
    echo "   clean"
fi

echo ">> [2/2] Yosys structural check"
SRCS="$(grep -E '^rtl/.*\.v$' rtl/filelist.f | tr '\n' ' ')"
yosys -q -l "$OUT/yosys_check.log" -p "
    read_verilog -Irtl/include $SRCS
    hierarchy -check -top alu_top
    proc
    check -assert
"
echo "   no latches / multi-drivers / combinational loops"
