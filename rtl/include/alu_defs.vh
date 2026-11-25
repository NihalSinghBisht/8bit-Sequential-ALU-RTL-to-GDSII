//=============================================================================
// alu_defs.vh : shared opcode and FSM-state constants
//
// This file is `include'd INSIDE each module body, so every module gets its
// own local copy of these localparams. It intentionally has NO include guard:
// a guard macro is global to the compilation unit and would make the second
// module that includes this file see nothing.
//=============================================================================

// ---- Opcodes : bits [4:3] = class (00 arith, 01 logic, 10 shift) ----------
localparam [4:0] OP_ADD  = 5'b00000;
localparam [4:0] OP_SUB  = 5'b00001;
localparam [4:0] OP_MUL  = 5'b00010;
localparam [4:0] OP_DIV  = 5'b00011;
localparam [4:0] OP_INC  = 5'b00100;
localparam [4:0] OP_DEC  = 5'b00101;

localparam [4:0] OP_AND  = 5'b01000;
localparam [4:0] OP_OR   = 5'b01001;
localparam [4:0] OP_XOR  = 5'b01010;
localparam [4:0] OP_NOT  = 5'b01011;
localparam [4:0] OP_NAND = 5'b01100;
localparam [4:0] OP_NOR  = 5'b01101;
localparam [4:0] OP_XNOR = 5'b01110;

localparam [4:0] OP_LSL  = 5'b10000;
localparam [4:0] OP_LSR  = 5'b10001;
localparam [4:0] OP_ASR  = 5'b10010;
localparam [4:0] OP_ROL  = 5'b10011;
localparam [4:0] OP_ROR  = 5'b10100;

// ---- FSM states (binary encoded) ------------------------------------------
localparam [2:0] S_IDLE   = 3'd0;
localparam [2:0] S_EXEC   = 3'd1;
localparam [2:0] S_PREP   = 3'd2;
localparam [2:0] S_ITER   = 3'd3;
localparam [2:0] S_FINISH = 3'd4;
