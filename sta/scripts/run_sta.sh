#!/usr/bin/env bash
#=============================================================================
# run_sta.sh : pre-layout STA of the sky130 netlist (OpenSTA)
#
# Usage:   sta/scripts/run_sta.sh
# Needs:   synthesis/netlist/alu_top_sky130.v  (run synthesis/scripts/run_synth.sh)
#          PDK_ROOT with sky130A, and `sta` or `openroad` on PATH
#          (both are available inside the LibreLane nix-shell)
#
# Reports: sta/reports/{summary,setup_paths,hold_paths,drv_violations}.rpt
# Positive slack in summary.rpt = timing met at the typical corner.
#=============================================================================
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

for cand in "${PDK_ROOT:-}" "$HOME/.ciel" "$HOME/.volare"; do
    if [ -n "$cand" ] && [ -d "$cand/sky130A" ]; then PDK_ROOT="$cand"; break; fi
done
export LIB="${PDK_ROOT:-}/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
export NETLIST=synthesis/netlist/alu_top_sky130.v
export REPORT_DIR=sta/reports
mkdir -p "$REPORT_DIR"

[ -f "$LIB" ]     || { echo "error: sky130 liberty not found - set PDK_ROOT"; exit 1; }
[ -f "$NETLIST" ] || { echo "error: $NETLIST missing - run synthesis/scripts/run_synth.sh first"; exit 1; }

if command -v sta >/dev/null 2>&1; then
    sta -no_splash -exit sta/scripts/sta.tcl | tee "$REPORT_DIR/sta.log"
elif command -v openroad >/dev/null 2>&1; then
    openroad -no_splash -exit sta/scripts/sta.tcl | tee "$REPORT_DIR/sta.log"
else
    echo "error: neither 'sta' nor 'openroad' found (enter the LibreLane nix-shell)"; exit 1
fi
echo ">> summary:"; cat "$REPORT_DIR/summary.rpt"
