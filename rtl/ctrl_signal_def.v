`ifndef RISCV_CTRL_SIGNAL_DEF_V
`define RISCV_CTRL_SIGNAL_DEF_V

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

// ALU operation codes
`define ALUOp_ADD  4'b0000
`define ALUOp_SUB  4'b0001
`define ALUOp_AND  4'b0010
`define ALUOp_OR   4'b0011
`define ALUOp_XOR  4'b0100
`define ALUOp_SRA  4'b0111
`define ALUOp_SLL  4'b1000
`define ALUOp_SRL  4'b1001
`define ALUOp_BR   4'b1010

`define ALUCtrl_ADD 9'b000000001
`define ALUCtrl_SUB 9'b000000010
`define ALUCtrl_AND 9'b000000100
`define ALUCtrl_OR  9'b000001000
`define ALUCtrl_XOR 9'b000010000
`define ALUCtrl_SRA 9'b000100000
`define ALUCtrl_SLL 9'b001000000
`define ALUCtrl_SRL 9'b010000000
`define ALUCtrl_BR  9'b100000000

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

`endif
