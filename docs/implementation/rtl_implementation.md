# RTL Implementation

| File | Module | Type | Contents |
|---|---|---|---|
| `rtl/include/alu_defs.vh` | — | header | opcode and FSM-state `localparam`s; included inside each module |
| `rtl/top/alu_top.v` | `alu_top` | structural | ports, `alu_control` + `alu_datapath` instances, `quotient`/`remainder` aliases |
| `rtl/control/alu_control.v` | `alu_control` | sequential | 5-state FSM, control strobes, `busy`, registered `done` |
| `rtl/datapath/alu_datapath.v` | `alu_datapath` | sequential | input registers, decode, shared-adder muxing, result mux, result/flag registers |
| `rtl/datapath/alu_addsub.v` | `alu_addsub #(W=8)` | combinational | `x ± y`, carry/borrow, signed overflow |
| `rtl/datapath/alu_muldiv.v` | `alu_muldiv #(W=8, CW=3)` | sequential | ACC/Q/M/counter, MUL/DIV step, sign correction |
| `rtl/datapath/alu_logic.v` | `alu_logic` | combinational | 7 bitwise ops |
| `rtl/datapath/alu_shifter.v` | `alu_shifter` | combinational | LSL/LSR/ASR/ROL/ROR + carry-out |
| `rtl/flags/alu_flags.v` | `alu_flags` | combinational | Z/C/N/V/DBZ next values |

Hierarchy:

```
alu_top
├── u_control  : alu_control
└── u_datapath : alu_datapath
    ├── u_addsub  : alu_addsub
    ├── u_muldiv  : alu_muldiv
    ├── u_logic   : alu_logic
    ├── u_shifter : alu_shifter
    └── u_flags   : alu_flags
```

## Coding conventions

* Verilog-2001, `` `timescale 1ns/1ps `` in every file.
* Sequential logic: `always @(posedge clk)` with synchronous `if (rst)`.
* Combinational logic: `always @(*)` with default assignments at the top (no latches).
* FSM: two-always-block style (state register + next-state logic), outputs decoded from state.
* Compile order for open-source tools is in `rtl/filelist.f`; the include directory is `rtl/include`.

## Useful waveform signals

`dut/u_control/state`, `busy`, `done`, `dut/u_datapath/u_muldiv/acc`, `.../q`, `.../cnt`.
