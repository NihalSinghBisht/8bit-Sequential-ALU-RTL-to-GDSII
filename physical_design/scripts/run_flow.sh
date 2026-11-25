#!/usr/bin/env bash
#=============================================================================
# run_flow.sh : RTL -> GDSII with LibreLane (Classic flow, sky130A / sky130_fd_sc_hd)
#
# Run inside the LibreLane environment (e.g. `nix-shell ~/librelane/shell.nix`).
#
# Usage
#   physical_design/scripts/run_flow.sh              # full flow, then collect outputs
#   physical_design/scripts/run_flow.sh collect      # only re-collect the last run
#   physical_design/scripts/run_flow.sh klayout      # open final GDS in KLayout
#   physical_design/scripts/run_flow.sh openroad     # open final layout in OpenROAD GUI
#
# LibreLane writes every step into physical_design/config/runs/RUN_<date>/.
# After the run this script copies the final views into the repo folders:
#   physical_design/{gds,def,odb,spef,lef,lib}/   physical_design/reports/
#   synthesis/netlist/alu_top_final.v             results/final/metrics.*
#=============================================================================
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
CONFIG="$ROOT/physical_design/config/config.json"
RUNS="$ROOT/physical_design/config/runs"
MODE="${1:-run}"

if command -v librelane >/dev/null 2>&1; then
    LL=librelane
elif command -v openlane >/dev/null 2>&1; then
    LL=openlane   # OpenLane 2 accepts the same config and options
else
    echo "error: librelane not found - enter the LibreLane nix-shell first"; exit 1
fi

collect() {
    local run final d
    run="$(ls -1dt "$RUNS"/*/ 2>/dev/null | head -n 1)"
    [ -n "$run" ] || { echo "error: no run found in $RUNS"; exit 1; }
    final="${run%/}/final"
    [ -d "$final" ] || { echo "error: $final missing - did the flow finish?"; exit 1; }
    echo ">> collecting outputs from $run"

    for d in gds def odb spef lef lib; do
        mkdir -p "$ROOT/physical_design/$d"
        if [ -d "$final/$d" ]; then
            find "$final/$d" -type f -exec cp {} "$ROOT/physical_design/$d/" \;
        fi
    done
    mkdir -p "$ROOT/synthesis/netlist" "$ROOT/results/final" "$ROOT/physical_design/reports"
    [ -f "$final/nl/alu_top.nl.v" ] && cp "$final/nl/alu_top.nl.v" "$ROOT/synthesis/netlist/alu_top_final.v"
    cp "$final"/metrics.* "$ROOT/results/final/" 2>/dev/null || true
    cp "${run%/}"/*.log "$ROOT/physical_design/reports/" 2>/dev/null || true

    # key step reports (STA summaries, DRC, LVS) - names vary slightly by version
    find "$run" -path "$final" -prune -o -type f \
         \( -name '*summary*.rpt' -o -name '*.drc' -o -name '*lvs*.rpt' -o -name 'lvs.netgen.rpt' \) \
         -exec cp {} "$ROOT/physical_design/reports/" \; 2>/dev/null || true

    echo ">> done. Check results/final/metrics.json for:"
    echo "   timing__setup__ws, timing__hold__ws        (should be >= 0)"
    echo "   magic__drc_error__count, klayout__drc_error__count (should be 0)"
    echo "   design__lvs_error__count                    (should be 0)"
}

case "$MODE" in
    run)      cd "$ROOT/physical_design/config"
              "$LL" "$CONFIG"
              collect ;;
    collect)  collect ;;
    klayout)  "$LL" --last-run --flow OpenInKLayout  "$CONFIG" ;;
    openroad) "$LL" --last-run --flow OpenInOpenROAD "$CONFIG" ;;
    *) echo "usage: $0 [run|collect|klayout|openroad]"; exit 2 ;;
esac
