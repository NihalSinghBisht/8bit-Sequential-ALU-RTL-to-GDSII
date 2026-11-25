#!/usr/bin/env bash
#=============================================================================
# clean.sh : remove generated files (keeps sources and .gitkeep placeholders)
# Usage: scripts/clean.sh          # simulation / synthesis / STA outputs
#        scripts/clean.sh --all    # also LibreLane runs and collected PD outputs
#=============================================================================
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

wipe() { find "$@" -type f ! -name '.gitkeep' -delete 2>/dev/null || true; }

rm -rf sim/iverilog/build build obj_dir
wipe sim/logs sim/waveforms synthesis/netlist synthesis/reports sta/reports verification/reports
if [ "${1:-}" = "--all" ]; then
    rm -rf physical_design/config/runs
    wipe physical_design/gds physical_design/def physical_design/odb physical_design/spef \
         physical_design/lef physical_design/lib physical_design/reports results/final
fi
echo "clean."
