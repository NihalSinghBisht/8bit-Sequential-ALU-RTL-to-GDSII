#!/usr/bin/env bash
#=============================================================================
# run_lint.sh : Verilator lint of the synthesizable RTL (no simulation)
#
# Usage: sim/verilator/run_lint.sh
# Output: sim/logs/verilator_lint.log  (empty warning list = clean)
#=============================================================================
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
mkdir -p sim/logs

echo ">> verilator --lint-only on alu_top"
set +e
verilator --lint-only -Wall --top-module alu_top verification/lint/waivers.vlt -f rtl/filelist.f \
    > sim/logs/verilator_lint.log 2>&1
status=$?
set -e
cat sim/logs/verilator_lint.log
if [ $status -eq 0 ]; then
    echo ">> lint clean"
else
    echo ">> lint reported warnings/errors (see sim/logs/verilator_lint.log)"
fi
exit $status
