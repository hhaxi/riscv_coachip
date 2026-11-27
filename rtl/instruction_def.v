`define DEBUG 1

// OPCODE 定义
`define INSTR_RTYPE_OP  7'b0110011 // R型指令
`define INSTR_ITYPE_OP  7'b0010011 // I型指令
`define INSTR_BTYPE_OP  7'b1100011 // B型指令
`define INSTR_LW_OP     7'b0000011 // LW
`define INSTR_SW_OP     7'b0100011 // SW
`define INSTR_JAL_OP    7'b1101111 // JAL
`define INSTR_JALR_OP   7'b1100111 // JALR

// R型 Funct 定义 (部分为 10位拼接)
`define INSTR_ADD_FUNCT  10'b0000000_000
`define INSTR_SUB_FUNCT  10'b0100000_000
`define INSTR_AND_FUNCT  10'b0000000_111
`define INSTR_OR_FUNCT   10'b0000000_110
`define INSTR_XOR_FUNCT  10'b0000000_100
`define INSTR_SLL_FUNCT  10'b0000000_001
`define INSTR_SRL_FUNCT  10'b0000000_101
`define INSTR_SRA_FUNCT  10'b0100000_101

// B型 Funct3 定义
`define INSTR_BEQ_FUNCT  3'b000
`define INSTR_BNE_FUNCT  3'b001

// I型 Funct3 定义
`define INSTR_ADDI_FUNCT 3'b000
`define INSTR_ORI_FUNCT  3'b110