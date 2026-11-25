#!/usr/bin/env bash
# Vivado simulator from the command line (Linux / Git-Bash / WSL).
# Usage: scripts/vivado/run_xsim.sh [tb_alu_top|tb_alu_addsub|tb_alu_shifter|tb_alu_muldiv] [gui]
set -e
cd "$(dirname "$0")/../.."
TB=${1:-tb_alu_top}
TB_FILE=$(find tb -name "${TB}.v" | head -n 1)
mkdir -p build/xsim && cd build/xsim
xvlog -i ../../rtl/include ../../rtl/*/*.v ../../${TB_FILE}
xelab -debug typical ${TB} -s ${TB}_snap
if [ "$2" = "gui" ]; then xsim ${TB}_snap -gui; else xsim ${TB}_snap -R; fi
