#!/usr/bin/env bash
#=============================================================================
# run_all_tests.sh : lint + every testbench, with a pass/fail summary
#
# Usage: scripts/run_all_tests.sh           # exhaustive MUL/DIV (slow, ~minutes)
#        scripts/run_all_tests.sh --quick   # sampled MUL/DIV
#=============================================================================
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
QUICK="${1:-}"

declare -a NAMES RESULTS
run() {   # label, command...
    local label="$1"; shift
    echo; echo "================ $label ================"
    if "$@"; then RESULTS+=("PASS"); else RESULTS+=("FAIL"); fi
    NAMES+=("$label")
}

if command -v verilator >/dev/null 2>&1; then
    run "verilator lint" sim/verilator/run_lint.sh
fi
run "tb_alu_addsub"  sim/iverilog/run_sim.sh tb_alu_addsub
run "tb_alu_shifter" sim/iverilog/run_sim.sh tb_alu_shifter
run "tb_alu_muldiv"  sim/iverilog/run_sim.sh tb_alu_muldiv $QUICK
run "tb_alu_top"     sim/iverilog/run_sim.sh tb_alu_top

echo; echo "================ SUMMARY ================"
fail=0
for i in "${!NAMES[@]}"; do
    printf "  %-16s %s\n" "${NAMES[$i]}" "${RESULTS[$i]}"
    [ "${RESULTS[$i]}" = "PASS" ] || fail=1
done
exit $fail
