# 100 MHz target clock (used for out-of-context synthesis timing estimates).
# I/O delays are not constrained, so timing reports cover register-to-register
# paths only. Add pin LOC/IOSTANDARD constraints when targeting a real board.
create_clock -period 10.000 -name clk [get_ports clk]
