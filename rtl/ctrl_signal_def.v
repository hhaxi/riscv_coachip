// NPC control signal
`define NPC_PC       2'b00
`define NPC_Offset12 2'b01
`define NPC_rs       2'b10
`define NPC_Offset20 2'b11

// A control signal (ALU Source A)
`define ALUSrcA_A    1'b0
`define ALUSrcA_sa   1'b1

// B control signal (ALU Source B)
`define ALUSrcB_B      2'b00
`define ALUSrcB_Imm    2'b01
`define ALUSrcB_Offset 2'b10
`define ALUSrcB_else   2'b11

// EXT control signal
`define ExtSel_ZERO   1'b0
`define ExtSel_SIGNED 1'b1

// ALU control signal
`define ALUOp_ADD  4'b0000  // 加
`define ALUOp_SUB  4'b0001  // 减
`define ALUOp_AND  4'b0010  // 与
`define ALUOp_OR   4'b0011  // 或
`define ALUOp_XOR  4'b0100  // 异或
`define ALUOp_SRA  4'b0111  // 算术右移
`define ALUOp_SLL  4'b1000  // 逻辑左移
`define ALUOp_SRL  4'b1001  // 逻辑右移
`define ALUOp_BR   4'b1010  // 分支判断

// RF control signal
`define RegSel_rd   2'b00
`define RegSel_rt   2'b01
`define RegSel_31   2'b10
`define RegSel_else 2'b11

`define WDSel_FromALU 2'b00
`define WDSel_FromMEM 2'b01
`define WDSel_FromPC  2'b10
`define WDSel_Else    2'b11

// DM control signal
`define DMCtrl_RD 1'b0
`define DMCtrl_WR 1'b1

// Trap cause
`define TRAP_NONE             3'b000
`define TRAP_ILLEGAL          3'b001
`define TRAP_INSTR_MISALIGNED 3'b010
`define TRAP_LOAD_MISALIGNED  3'b011
`define TRAP_STORE_MISALIGNED 3'b100
