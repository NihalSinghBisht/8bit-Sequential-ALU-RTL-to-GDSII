#!/usr/bin/env bash
#=============================================================================
# check_tools.sh : report which tools of the flow are installed
# Usage: scripts/check_tools.sh
#=============================================================================
check() {   # name, command, stage
    if command -v "$2" >/dev/null 2>&1; then
        printf "  [ok]      %-12s %s\n" "$1" "($3)"
    else
        printf "  [missing] %-12s %s\n" "$1" "($3)"
    fi
}
echo "Front end (OSS CAD Suite):"
check "Icarus"     iverilog  "RTL simulation"
check "vvp"        vvp       "Icarus runtime"
check "GTKWave"    gtkwave   "waveforms"
check "Verilator"  verilator "lint"
check "Yosys"      yosys     "synthesis"
echo "Back end (LibreLane environment):"
check "LibreLane"  librelane "RTL -> GDSII flow"
check "OpenROAD"   openroad  "floorplan/place/CTS/route/STA"
check "OpenSTA"    sta       "standalone STA (optional, openroad also works)"
check "Magic"      magic     "DRC / GDS"
check "KLayout"    klayout   "layout viewer / DRC"
check "Netgen"     netgen    "LVS"

PDK=""
for cand in "${PDK_ROOT:-}" "$HOME/.ciel" "$HOME/.volare"; do
    if [ -n "$cand" ] && [ -d "$cand/sky130A" ]; then PDK="$cand/sky130A"; break; fi
done
echo "PDK:"
if [ -n "$PDK" ]; then echo "  [ok]      sky130A      ($PDK)"; else echo "  [missing] sky130A      (LibreLane downloads it on first run)"; fi
