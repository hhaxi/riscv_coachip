`timescale 1ns / 1ps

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

`ifndef RISCV_INSTRUCTION_DEF_V
`define RISCV_INSTRUCTION_DEF_V

// Opcode definitions
`define INSTR_RTYPE_OP  7'b0110011
`define INSTR_ITYPE_OP  7'b0010011
`define INSTR_BTYPE_OP  7'b1100011
`define INSTR_LW_OP     7'b0000011
`define INSTR_SW_OP     7'b0100011
`define INSTR_JAL_OP    7'b1101111
`define INSTR_JALR_OP   7'b1100111

// R-type funct definitions
`define INSTR_ADD_FUNCT  10'b0000000_000
`define INSTR_SUB_FUNCT  10'b0100000_000
`define INSTR_AND_FUNCT  10'b0000000_111
`define INSTR_OR_FUNCT   10'b0000000_110
`define INSTR_XOR_FUNCT  10'b0000000_100
`define INSTR_SLL_FUNCT  10'b0000000_001
`define INSTR_SRL_FUNCT  10'b0000000_101
`define INSTR_SRA_FUNCT  10'b0100000_101

// B-type funct3 definitions
`define INSTR_BEQ_FUNCT  3'b000
`define INSTR_BNE_FUNCT  3'b001

// I-type funct3 definitions
`define INSTR_ADDI_FUNCT 3'b000
`define INSTR_ORI_FUNCT  3'b110

`endif


module riscv_fpga(
    input clk,
    input rst,
    input [3:0] mmio_key_n,
    output [3:0] mmio_led,
    output [9:0] display_square_x,
    output [9:0] display_square_y,
    output [11:0] display_square_rgb,
    input display_tile_busy,
    output display_tile_we,
    output [10:0] display_tile_addr,
    output [3:0] display_tile_value,
    output [31:0] debug_pc
);

    wire RFWrite, DMCtrl, PCWrite, IRWrite, InsMemRW, ExtSel, zero, ALUSrcA;
    wire [1:0] ALUSrcB, NPCOp, WDSel, RegSel;
    wire [3:0] ALUOp;
    wire [8:0] ALUCtrl;
    wire Dec_RFWrite, Dec_DMCtrl, Dec_ALUSrcA;
    wire [1:0] Dec_ALUSrcB, Dec_NPCOp, Dec_WDSel;
    wire [3:0] Dec_ALUOp;
    wire [8:0] Dec_ALUCtrl;

    wire PipeFlushIDEX;
    wire [31:0] ForwardValueA, ForwardValueB, WBHoldValue;

    wire [6:0] opcode;
    wire [2:0] Funct3;
    wire [6:0] Funct7;
    wire [4:0] rs1, rs2, rd;
    wire [11:0] Imm12;
    wire [31:0] Imm32;
    wire [20:1] Offset20;
    wire [11:0] Offset;

    wire [31:0] PC, NPC, PCA4, if_req_pc;
    assign debug_pc = PC;
    wire [31:0] in_ins, out_ins;
    wire [31:0] RD1, RD2, RD1_r, RD2_r;
    wire [31:0] WD, A, B;
    wire [31:0] ALU_result, ALU_result_r, ALU_result_dm_r, Addr_result;
    wire [31:0] RD;
    wire [31:0] StoreData_ex;
    wire [4:0] WR;
    wire [4:0] WR_d;
    wire BranchStall;

    wire [31:0] ifid_PC, ifid_PCA4;
    wire ifid_valid;

    wire [31:0] idex_PC, idex_PCA4, idex_Imm32;
    wire [11:0] idex_Offset;
    wire [20:1] idex_Offset20;
    wire [6:0] idex_opcode;
    wire [2:0] idex_Funct3;
    wire [4:0] idex_rs1, idex_rs2, idex_WR;
    wire idex_valid, idex_RFWrite, idex_DMCtrl, idex_ALUSrcA;
    wire [1:0] idex_ALUSrcB, idex_NPCOp, idex_WDSel;
    wire [3:0] idex_ALUOp;
    wire [8:0] idex_ALUCtrl;

    wire [31:0] exmem_PCA4, exmem_store_data;
    wire [4:0] exmem_WR;
    wire [1:0] exmem_WDSel;
    wire exmem_valid, exmem_RFWrite, exmem_DMCtrl;

    wire memwb_valid, memwb_RFWrite;
    wire [4:0] memwb_WR;
    wire [1:0] memwb_WDSel;
    wire [31:0] memwb_PCA4, memwb_ALU_result;

    wire PipeRedirect;
    wire fetch_predict_taken, ifid_predict_taken;
    wire idex_pipe_en;
    wire exmem_pipe_en;



    ControlUnit U_ControlUnit(
        .clk(clk),
        .rst(rst),
        .zero(zero),
        .opcode(opcode),
        .Funct7(Funct7),
        .Funct3(Funct3),
        .ifid_valid(ifid_valid),
        .rs1_curr(rs1),
        .rs2_curr(rs2),
        .idex_valid(idex_valid),
        .idex_RFWrite_in(idex_RFWrite),
        .idex_ALUSrcA_in(idex_ALUSrcA),
        .idex_ALUSrcB_in(idex_ALUSrcB),
        .idex_NPCOp_in(idex_NPCOp),
        .idex_WDSel_in(idex_WDSel),
        .idex_ALUOp_in(idex_ALUOp),
        .idex_ALUCtrl_in(idex_ALUCtrl),
        .idex_rs1_in(idex_rs1),
        .idex_rs2_in(idex_rs2),
        .idex_WR_in(idex_WR),
        .idex_RD1_in(RD1_r),
        .idex_RD2_in(RD2_r),
        .exmem_valid(exmem_valid),
        .exmem_RFWrite_in(exmem_RFWrite),
        .exmem_DMCtrl_in(exmem_DMCtrl),
        .exmem_WR_in(exmem_WR),
        .exmem_WDSel_in(exmem_WDSel),
        .exmem_ALU_in(ALU_result_r),
        .exmem_PCA4_in(exmem_PCA4),
        .memwb_valid(memwb_valid),
        .memwb_RFWrite_in(memwb_RFWrite),
        .memwb_WR_in(memwb_WR),
        .memwb_WDSel_in(memwb_WDSel),
        .memwb_value_in(WD),
        .PipeRedirect(PipeRedirect),
        .Dec_RFWrite(Dec_RFWrite),
        .Dec_DMCtrl(Dec_DMCtrl),
        .Dec_ALUSrcA(Dec_ALUSrcA),
        .Dec_ALUSrcB(Dec_ALUSrcB),
        .Dec_NPCOp(Dec_NPCOp),
        .Dec_WDSel(Dec_WDSel),
        .Dec_ALUOp(Dec_ALUOp),
        .Dec_ALUCtrl(Dec_ALUCtrl),
        .PCWrite(PCWrite),
        .InsMemRW(InsMemRW),
        .IRWrite(IRWrite),
        .RFWrite(RFWrite),
        .DMCtrl(DMCtrl),
        .ExtSel(ExtSel),
        .ALUSrcA(ALUSrcA),
        .ALUSrcB(ALUSrcB),
        .RegSel(RegSel),
        .NPCOp(NPCOp),
        .WDSel(WDSel),
        .ALUOp(ALUOp),
        .ALUCtrl(ALUCtrl),
        .PipeFlushIDEX(PipeFlushIDEX),
        .ForwardValueA(ForwardValueA),
        .ForwardValueB(ForwardValueB),
        .WBHoldValue(WBHoldValue),
        .BranchStall(BranchStall),
        .idex_pipe_en(idex_pipe_en),
        .exmem_pipe_en(exmem_pipe_en)
    );

    PC U_PC(
        .clk(clk),
        .rst(rst),
        .PCWrite(PCWrite),
        .NPC(NPC),
        .PipeFlush(PipeRedirect),
        .PredictTaken(fetch_predict_taken),
        .PC(PC),
        .ifid_PC(ifid_PC),
        .ifid_PCA4(ifid_PCA4),
        .ifid_valid(ifid_valid),
        .ifid_predict_taken(ifid_predict_taken),
        .if_req_pc(if_req_pc)
    );

    NPC U_NPC(
        .clk(clk),
        .rst(rst),
        .PC(PC),
        .PCA4(PCA4),
        .NPC(NPC),
        .zero(zero),
        .idex_PC(idex_PC),
        .idex_PCA4(idex_PCA4),
        .idex_Offset(idex_Offset),
        .idex_Offset20(idex_Offset20),
        .idex_Imm32(idex_Imm32),
        .idex_opcode(idex_opcode),
        .idex_Funct3(idex_Funct3),
        .idex_valid(idex_valid),
        .rs_ex(A),
        .if_PC(32'b0),
        .if_inst(32'b0),
        .id_PC(ifid_PC),
        .id_PCA4(ifid_PCA4),
        .id_Offset(Offset),
        .id_Offset20(Offset20),
        .id_Imm32(Imm32),
        .id_opcode(opcode),
        .id_Funct3(Funct3),
        .id_valid(ifid_valid),
        .id_rs1(rs1),
        .id_rs2(rs2),
        .id_RD1(RD1),
        .id_RD2(RD2),
        .id_branch_stall(BranchStall),
        .exmem_valid(exmem_valid),
        .exmem_RFWrite(exmem_RFWrite),
        .exmem_WR(exmem_WR),
        .exmem_WDSel(exmem_WDSel),
        .exmem_ALU(ALU_result_r),
        .exmem_PCA4(exmem_PCA4),
        .memwb_valid(memwb_valid),
        .memwb_RFWrite(memwb_RFWrite),
        .memwb_WR(memwb_WR),
        .memwb_value(WD),
        .wb_PCA4_in(memwb_PCA4),
        .id_predict_taken(ifid_predict_taken),
        .PipeRedirect(PipeRedirect),
        .fetch_predict_taken(fetch_predict_taken)
    );

    IM U_IM(
        .clk(clk),
        .rst(rst),
        .InsMemRW(InsMemRW),
        .PCWrite(PCWrite),
        .addr(NPC[11:2]),
        .Ins(in_ins)
    );

    IR U_IR(
        .clk(clk),
        .rst(rst),
        .IRWrite(IRWrite),
        .PipeFlush(PipeRedirect),
        .in_ins(in_ins),
        .out_ins(out_ins),
        .opcode(opcode),
        .Funct3(Funct3),
        .Funct7(Funct7),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .Imm12(Imm12),
        .Offset20(Offset20),
        .Offset(Offset)
    );

    RF U_RF(
        .RR1(rs1),
        .RR2(rs2),
        .WR(WR),
        .WD(WD),
        .RFWrite(RFWrite),
        .clk(clk),
        .RD1(RD1),
        .RD2(RD2)
    );

    MUX_3to1 U_MUX_3to1(
        .X(rd),
        .Y(5'd0),
        .Z(5'd31),
        .control(RegSel),
        .out(WR),
        .PipeWR(memwb_WR),
        .DecodeWR(WR_d)
    );

    MUX_3to1_LMD U_MUX_3to1_LMD(
        .X(ALU_result_r),
        .Y(RD),
        .Z(PCA4),
        .control(WDSel),
        .out(WD),
        .PipeALUResult(memwb_ALU_result)
    );

    Flopr U_A(
        .clk(clk),
        .rst(rst),
        .in_data(RD1),
        .PipeFlush(PipeFlushIDEX),
        .PipeEn(idex_pipe_en),
        .A_PC_in(ifid_PC),
        .A_PCA4_in(ifid_PCA4),
        .A_rs1_in(rs1),
        .A_valid_in(ifid_valid),
        .A_RFWrite_in(Dec_RFWrite),
        .A_DMCtrl_in(Dec_DMCtrl),
        .A_ALUSrcA_in(Dec_ALUSrcA),
        .B_Imm32_in(32'b0),
        .B_Offset_in(12'b0),
        .B_Offset20_in(20'b0),
        .B_opcode_in(7'b0),
        .B_Funct3_in(3'b0),
        .B_rs2_in(5'b0),
        .B_WR_in(5'b0),
        .B_ALUSrcB_in(`ALUSrcB_B),
        .B_NPCOp_in(`NPC_PC),
        .B_WDSel_in(`WDSel_FromALU),
        .B_ALUOp_in(`ALUOp_ADD),
        .B_ALUCtrl_in(`ALUCtrl_ADD),
        .EX_PCA4_in(32'b0),
        .EX_store_data_in(32'b0),
        .EX_WR_in(5'b0),
        .EX_WDSel_in(`WDSel_FromALU),
        .EX_valid_in(1'b0),
        .EX_RFWrite_in(1'b0),
        .EX_DMCtrl_in(`DMCtrl_RD),
        .out_data(RD1_r),
        .A_PC_out(idex_PC),
        .A_PCA4_out(idex_PCA4),
        .A_rs1_out(idex_rs1),
        .A_valid_out(idex_valid),
        .A_RFWrite_out(idex_RFWrite),
        .A_DMCtrl_out(idex_DMCtrl),
        .A_ALUSrcA_out(idex_ALUSrcA),
        .B_Imm32_out(),
        .B_Offset_out(),
        .B_Offset20_out(),
        .B_opcode_out(),
        .B_Funct3_out(),
        .B_rs2_out(),
        .B_WR_out(),
        .B_ALUSrcB_out(),
        .B_NPCOp_out(),
        .B_WDSel_out(),
        .B_ALUOp_out(),
        .B_ALUCtrl_out(),
        .EX_PCA4_out(),
        .EX_store_data_out(),
        .EX_WR_out(),
        .EX_WDSel_out(),
        .EX_valid_out(),
        .EX_RFWrite_out(),
        .EX_DMCtrl_out()
    );

    EXT U_EXT(
        .imm_in(Imm12),
        .ExtSel(ExtSel),
        .imm_out(Imm32)
    );

    Flopr U_B(
        .clk(clk),
        .rst(rst),
        .in_data(RD2),
        .PipeFlush(PipeFlushIDEX),
        .PipeEn(idex_pipe_en),
        .A_PC_in(32'b0),
        .A_PCA4_in(32'b0),
        .A_rs1_in(5'b0),
        .A_valid_in(1'b0),
        .A_RFWrite_in(1'b0),
        .A_DMCtrl_in(`DMCtrl_RD),
        .A_ALUSrcA_in(`ALUSrcA_A),
        .B_Imm32_in(Imm32),
        .B_Offset_in(Offset),
        .B_Offset20_in(Offset20),
        .B_opcode_in(opcode),
        .B_Funct3_in(Funct3),
        .B_rs2_in(rs2),
        .B_WR_in(WR_d),
        .B_ALUSrcB_in(Dec_ALUSrcB),
        .B_NPCOp_in(Dec_NPCOp),
        .B_WDSel_in(Dec_WDSel),
        .B_ALUOp_in(Dec_ALUOp),
        .B_ALUCtrl_in(Dec_ALUCtrl),
        .EX_PCA4_in(32'b0),
        .EX_store_data_in(32'b0),
        .EX_WR_in(5'b0),
        .EX_WDSel_in(`WDSel_FromALU),
        .EX_valid_in(1'b0),
        .EX_RFWrite_in(1'b0),
        .EX_DMCtrl_in(`DMCtrl_RD),
        .out_data(RD2_r),
        .A_PC_out(),
        .A_PCA4_out(),
        .A_rs1_out(),
        .A_valid_out(),
        .A_RFWrite_out(),
        .A_DMCtrl_out(),
        .A_ALUSrcA_out(),
        .B_Imm32_out(idex_Imm32),
        .B_Offset_out(idex_Offset),
        .B_Offset20_out(idex_Offset20),
        .B_opcode_out(idex_opcode),
        .B_Funct3_out(idex_Funct3),
        .B_rs2_out(idex_rs2),
        .B_WR_out(idex_WR),
        .B_ALUSrcB_out(idex_ALUSrcB),
        .B_NPCOp_out(idex_NPCOp),
        .B_WDSel_out(idex_WDSel),
        .B_ALUOp_out(idex_ALUOp),
        .B_ALUCtrl_out(idex_ALUCtrl),
        .EX_PCA4_out(),
        .EX_store_data_out(),
        .EX_WR_out(),
        .EX_WDSel_out(),
        .EX_valid_out(),
        .EX_RFWrite_out(),
        .EX_DMCtrl_out()
    );

    MUX_2to1_A U_MUX_2to1_A(
        .X(ForwardValueA),
        .Y(32'h0),
        .control(ALUSrcA),
        .out(A)
    );

    MUX_3to1_B U_MUX_3to1_B(
        .X(ForwardValueB),
        .Y(Imm32),
        .Z(Offset),
        .control(ALUSrcB),
        .out(B),
        .PipeImm32(idex_Imm32),
        .PipeOffset(idex_Offset),
        .StoreDataOut(StoreData_ex)
    );

    ALU U_ALU(
        .A(A),
        .B(B),
        .ALUOp(ALUOp),
        .ALUCtrl(ALUCtrl),
        .zero(zero),
        .ALU_result(ALU_result),
        .Addr_result(Addr_result)
    );

    Flopr U_ALUOut(
        .clk(clk),
        .rst(rst),
        .in_data(ALU_result),
        .PipeFlush(1'b0),
        .PipeEn(exmem_pipe_en),
        .A_PC_in(32'b0),
        .A_PCA4_in(32'b0),
        .A_rs1_in(5'b0),
        .A_valid_in(1'b0),
        .A_RFWrite_in(1'b0),
        .A_DMCtrl_in(`DMCtrl_RD),
        .A_ALUSrcA_in(`ALUSrcA_A),
        .B_Imm32_in(32'b0),
        .B_Offset_in(12'b0),
        .B_Offset20_in(20'b0),
        .B_opcode_in(7'b0),
        .B_Funct3_in(3'b0),
        .B_rs2_in(5'b0),
        .B_WR_in(5'b0),
        .B_ALUSrcB_in(`ALUSrcB_B),
        .B_NPCOp_in(`NPC_PC),
        .B_WDSel_in(`WDSel_FromALU),
        .B_ALUOp_in(`ALUOp_ADD),
        .B_ALUCtrl_in(`ALUCtrl_ADD),
        .EX_PCA4_in(idex_PCA4),
        .EX_store_data_in(StoreData_ex),
        .EX_WR_in(idex_WR),
        .EX_WDSel_in(idex_WDSel),
        .EX_valid_in(idex_valid),
        .EX_RFWrite_in(idex_RFWrite),
        .EX_DMCtrl_in(idex_DMCtrl),
        .out_data(ALU_result_r),
        .out_data_dup(ALU_result_dm_r),
        .A_PC_out(),
        .A_PCA4_out(),
        .A_rs1_out(),
        .A_valid_out(),
        .A_RFWrite_out(),
        .A_DMCtrl_out(),
        .A_ALUSrcA_out(),
        .B_Imm32_out(),
        .B_Offset_out(),
        .B_Offset20_out(),
        .B_opcode_out(),
        .B_Funct3_out(),
        .B_rs2_out(),
        .B_WR_out(),
        .B_ALUSrcB_out(),
        .B_NPCOp_out(),
        .B_WDSel_out(),
        .B_ALUOp_out(),
        .B_ALUCtrl_out(),
        .EX_PCA4_out(exmem_PCA4),
        .EX_store_data_out(exmem_store_data),
        .EX_WR_out(exmem_WR),
        .EX_WDSel_out(exmem_WDSel),
        .EX_valid_out(exmem_valid),
        .EX_RFWrite_out(exmem_RFWrite),
        .EX_DMCtrl_out(exmem_DMCtrl)
    );

    DM U_DM(
        .Addr(ALU_result_dm_r[11:2]),
        .ExAddr(Addr_result[11:2]),
        .ExPipeValid(idex_valid),
        .ExPipeEn(exmem_pipe_en),
        .ExDMCtrl(idex_DMCtrl),
        .ExWDSel(idex_WDSel),
        .ExPipeWD(StoreData_ex),
        .WD(RD2_r),
        .clk(clk),
        .DMCtrl(DMCtrl),
        .RD(RD),
        .rst(rst),
        .mmio_key_n(mmio_key_n),
        .mmio_led(mmio_led),
        .display_square_x(display_square_x),
        .display_square_y(display_square_y),
        .display_square_rgb(display_square_rgb),
        .display_tile_busy(display_tile_busy),
        .display_tile_we(display_tile_we),
        .display_tile_addr(display_tile_addr),
        .display_tile_value(display_tile_value),
        .PipeWD(exmem_store_data),
        .PipeValid(exmem_valid),
        .PipeRFWrite(exmem_RFWrite),
        .PipeWR(exmem_WR),
        .PipeWDSel(exmem_WDSel),
        .PipePCA4(exmem_PCA4),
        .PipeALUResult(ALU_result_dm_r),
        .memwb_valid(memwb_valid),
        .memwb_RFWrite(memwb_RFWrite),
        .memwb_WR(memwb_WR),
        .memwb_WDSel(memwb_WDSel),
        .memwb_PCA4(memwb_PCA4),
        .memwb_ALU_result(memwb_ALU_result)
    );

endmodule

//ID部分的译码，冲突信号生成，以及各阶段需要的信号生成


module ControlUnit(
    input rst,
    input clk,
    input zero,
    input [6:0] opcode,
    input [6:0] Funct7,
    input [2:0] Funct3,
    input ifid_valid,
    input [4:0] rs1_curr,
    input [4:0] rs2_curr,
    input idex_valid,
    input idex_RFWrite_in,
    input idex_ALUSrcA_in,
    input [1:0] idex_ALUSrcB_in,
    input [1:0] idex_NPCOp_in,
    input [1:0] idex_WDSel_in,
    input [3:0] idex_ALUOp_in,
    input [8:0] idex_ALUCtrl_in,
    input [4:0] idex_rs1_in,
    input [4:0] idex_rs2_in,
    input [4:0] idex_WR_in,
    input [31:0] idex_RD1_in,
    input [31:0] idex_RD2_in,
    input exmem_valid,
    input exmem_RFWrite_in,
    input exmem_DMCtrl_in,
    input [4:0] exmem_WR_in,
    input [1:0] exmem_WDSel_in,
    input [31:0] exmem_ALU_in,
    input [31:0] exmem_PCA4_in,
    input memwb_valid,
    input memwb_RFWrite_in,
    input [4:0] memwb_WR_in,
    input [1:0] memwb_WDSel_in,
    input [31:0] memwb_value_in,
    input PipeRedirect,
    output reg Dec_RFWrite,
    output reg Dec_DMCtrl,
    output reg Dec_ALUSrcA,
    output reg [1:0] Dec_ALUSrcB,
    output reg [1:0] Dec_NPCOp,
    output reg [1:0] Dec_WDSel,
    output reg [3:0] Dec_ALUOp,
    output reg [8:0] Dec_ALUCtrl,
    output reg PCWrite,
    output reg InsMemRW,
    output reg IRWrite,
    output reg RFWrite,
    output reg DMCtrl,
    output reg ExtSel,
    output reg ALUSrcA,
    output reg [1:0] ALUSrcB,
    output reg [1:0] RegSel,
    output reg [1:0] NPCOp,
    output reg [1:0] WDSel,
    output reg [3:0] ALUOp,
    output reg [8:0] ALUCtrl,
    output reg PipeFlushIDEX,
    output [31:0] ForwardValueA,
    output [31:0] ForwardValueB,
    output reg [31:0] WBHoldValue,
    output reg BranchStall,
    output idex_pipe_en,
    output exmem_pipe_en
);
    reg d_RFWrite;
    reg d_DMCtrl;
    reg d_ExtSel;
    reg d_ALUSrcA;
    reg [1:0] d_ALUSrcB;
    reg [1:0] d_RegSel;
    reg [1:0] d_NPCOp;
    reg [1:0] d_WDSel;
    reg [3:0] d_ALUOp;
    reg [8:0] d_ALUCtrl;
    reg id_uses_rs1;
    reg id_uses_rs2;
    reg id_is_ctrl_flow;
    reg id_is_jump;
    reg load_use_stall;
    reg exmem_load_use_stall;
    reg branch_data_stall;
    reg stall;
    reg [31:0] exmem_forward_value;
    reg wb_hold_valid;
    reg wb_hold_RFWrite;
    reg [4:0] wb_hold_WR;
    wire wb_hold_en;

    assign wb_hold_en = memwb_valid || wb_hold_valid;

    //门控时钟信号
    assign idex_pipe_en = PipeFlushIDEX || ifid_valid || idex_valid;
    assign exmem_pipe_en = idex_valid || exmem_valid;

//综合WB阶段写入寄存器的信号打一拍，以解决时序路径过长的问题
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wb_hold_valid <= 1'b0;
            wb_hold_RFWrite <= 1'b0;
            wb_hold_WR <= 5'b0;
            WBHoldValue <= 32'b0;
        end
        else if (wb_hold_en) begin
            wb_hold_valid <= memwb_valid;
            wb_hold_RFWrite <= memwb_RFWrite_in;
            wb_hold_WR <= memwb_WR_in;
            WBHoldValue <= memwb_value_in;
        end
    end


    //ID阶段译码逻辑
    always @(*) begin
        d_RFWrite = 1'b0;
        d_DMCtrl = `DMCtrl_RD;
        d_ExtSel = `ExtSel_SIGNED;
        d_ALUSrcA = `ALUSrcA_A;
        d_ALUSrcB = `ALUSrcB_B;
        d_RegSel = `RegSel_rd;
        d_NPCOp = `NPC_PC;
        d_WDSel = `WDSel_FromALU;
        d_ALUOp = `ALUOp_ADD;
        d_ALUCtrl = `ALUCtrl_ADD;

        case (opcode)
            `INSTR_RTYPE_OP: begin
                d_RFWrite = 1'b1;
                case ({Funct7, Funct3})
                    `INSTR_ADD_FUNCT: d_ALUOp = `ALUOp_ADD;
                    `INSTR_SUB_FUNCT: d_ALUOp = `ALUOp_SUB;
                    `INSTR_AND_FUNCT: d_ALUOp = `ALUOp_AND;
                    `INSTR_OR_FUNCT:  d_ALUOp = `ALUOp_OR;
                    `INSTR_XOR_FUNCT: d_ALUOp = `ALUOp_XOR;
                    `INSTR_SLL_FUNCT: d_ALUOp = `ALUOp_SLL;
                    `INSTR_SRL_FUNCT: d_ALUOp = `ALUOp_SRL;
                    `INSTR_SRA_FUNCT: d_ALUOp = `ALUOp_SRA;
                    default: d_RFWrite = 1'b0;
                endcase
            end
            `INSTR_ITYPE_OP: begin
                d_ALUSrcB = `ALUSrcB_Imm;
                case (Funct3)
                    `INSTR_ADDI_FUNCT: begin
                        d_RFWrite = 1'b1;
                        d_ExtSel = `ExtSel_SIGNED;
                        d_ALUOp = `ALUOp_ADD;
                    end
                    `INSTR_ORI_FUNCT: begin
                        d_RFWrite = 1'b1;
                        d_ExtSel = `ExtSel_SIGNED;
                        d_ALUOp = `ALUOp_OR;
                    end
                    default: d_RFWrite = 1'b0;
                endcase
            end
            `INSTR_LW_OP: begin
                d_RFWrite = 1'b1;
                d_ExtSel = `ExtSel_SIGNED;
                d_ALUSrcB = `ALUSrcB_Imm;
                d_WDSel = `WDSel_FromMEM;
                d_ALUOp = `ALUOp_ADD;
            end
            `INSTR_SW_OP: begin
                d_DMCtrl = `DMCtrl_WR;
                d_ALUSrcB = `ALUSrcB_Offset;
                d_ALUOp = `ALUOp_ADD;
            end
            `INSTR_BTYPE_OP: begin
                d_NPCOp = `NPC_Offset12;
                d_ALUOp = `ALUOp_BR;
            end
            `INSTR_JAL_OP: begin
                d_RFWrite = 1'b1;
                d_NPCOp = `NPC_Offset20;
                d_WDSel = `WDSel_FromPC;
            end
            `INSTR_JALR_OP: begin
                if (Funct3 == 3'b000) begin
                    d_RFWrite = 1'b1;
                    d_ExtSel = `ExtSel_SIGNED;
                    d_ALUSrcB = `ALUSrcB_Imm;
                    d_NPCOp = `NPC_rs;
                    d_WDSel = `WDSel_FromPC;
                end
            end
            default: begin
            end
        endcase

        case (d_ALUOp)
            `ALUOp_ADD: d_ALUCtrl = `ALUCtrl_ADD;
            `ALUOp_SUB: d_ALUCtrl = `ALUCtrl_SUB;
            `ALUOp_AND: d_ALUCtrl = `ALUCtrl_AND;
            `ALUOp_OR : d_ALUCtrl = `ALUCtrl_OR;
            `ALUOp_XOR: d_ALUCtrl = `ALUCtrl_XOR;
            `ALUOp_SRA: d_ALUCtrl = `ALUCtrl_SRA;
            `ALUOp_SLL: d_ALUCtrl = `ALUCtrl_SLL;
            `ALUOp_SRL: d_ALUCtrl = `ALUCtrl_SRL;
            `ALUOp_BR : d_ALUCtrl = `ALUCtrl_BR;
            default   : d_ALUCtrl = `ALUCtrl_ADD;
        endcase

        id_uses_rs1 = (opcode == `INSTR_RTYPE_OP) ||
                      (opcode == `INSTR_ITYPE_OP) ||
                      (opcode == `INSTR_LW_OP) ||
                      (opcode == `INSTR_SW_OP) ||
                      (opcode == `INSTR_BTYPE_OP) ||
                      (opcode == `INSTR_JALR_OP);
        id_uses_rs2 = (opcode == `INSTR_RTYPE_OP) ||
                      (opcode == `INSTR_SW_OP) ||
                      (opcode == `INSTR_BTYPE_OP);
        id_is_ctrl_flow = (opcode == `INSTR_BTYPE_OP) || (opcode == `INSTR_JALR_OP);
        id_is_jump = ifid_valid &&
                     ((opcode == `INSTR_JAL_OP) ||
                      ((opcode == `INSTR_JALR_OP) && (Funct3 == 3'b000)));

        load_use_stall = ifid_valid &&
                         idex_valid &&
                         idex_RFWrite_in &&
                         (idex_WDSel_in == `WDSel_FromMEM) &&
                         (idex_WR_in != 5'b0) &&
                         ((id_uses_rs1 && (rs1_curr == idex_WR_in)) ||
                          (id_uses_rs2 && (rs2_curr == idex_WR_in)));

        exmem_load_use_stall = ifid_valid &&
                               id_is_ctrl_flow &&
                               exmem_valid &&
                               exmem_RFWrite_in &&
                               (exmem_WDSel_in == `WDSel_FromMEM) &&
                               (exmem_WR_in != 5'b0) &&
                               ((id_uses_rs1 && (rs1_curr == exmem_WR_in)) ||
                                (id_uses_rs2 && (rs2_curr == exmem_WR_in)));

        branch_data_stall = ifid_valid &&
                            id_is_ctrl_flow &&
                            idex_valid &&
                            idex_RFWrite_in &&
                            (idex_WR_in != 5'b0) &&
                            ((id_uses_rs1 && (rs1_curr == idex_WR_in)) ||
                             (id_uses_rs2 && (rs2_curr == idex_WR_in)));

        stall = (load_use_stall || exmem_load_use_stall || branch_data_stall) && !PipeRedirect;//stall和PipeRedirect不能同时发生，优先级PipeRedirect

        PCWrite = !stall;
        InsMemRW = 1'b1;
        IRWrite = !stall;
        Dec_RFWrite = d_RFWrite;
        Dec_DMCtrl = d_DMCtrl;
        Dec_ALUSrcA = d_ALUSrcA;
        Dec_ALUSrcB = d_ALUSrcB;
        Dec_NPCOp = d_NPCOp;
        Dec_WDSel = d_WDSel;
        Dec_ALUOp = d_ALUOp;
        Dec_ALUCtrl = d_ALUCtrl;
        RFWrite = memwb_valid && memwb_RFWrite_in;
        DMCtrl = exmem_valid && exmem_DMCtrl_in;
        ExtSel = d_ExtSel;
        ALUSrcA = idex_ALUSrcA_in;
        ALUSrcB = idex_ALUSrcB_in;
        RegSel = d_RegSel;
        NPCOp = idex_NPCOp_in;
        WDSel = memwb_valid ? memwb_WDSel_in : `WDSel_FromALU;
        ALUOp = idex_ALUOp_in;
        ALUCtrl = idex_ALUCtrl_in;
        PipeFlushIDEX = stall || (PipeRedirect && !id_is_jump);
        BranchStall = branch_data_stall;
        exmem_forward_value = (exmem_WDSel_in == `WDSel_FromPC) ? exmem_PCA4_in : exmem_ALU_in;
    end

// Forwarding is allowed only from valid writers to non-x0 destinations.
// EX/MEM load data is not ready yet, so loads are intentionally excluded here.
wire exmem_can_fwd = exmem_valid && exmem_RFWrite_in && (exmem_WR_in != 5'b0) &&
                     (exmem_WDSel_in != `WDSel_FromMEM);
wire memwb_can_fwd = memwb_valid && memwb_RFWrite_in && (memwb_WR_in != 5'b0);
wire wb_hold_can_fwd = wb_hold_valid && wb_hold_RFWrite && (wb_hold_WR != 5'b0);

wire match_ex_rs1_exmem = exmem_can_fwd   && (exmem_WR_in == idex_rs1_in);
wire match_ex_rs1_memwb = memwb_can_fwd   && (memwb_WR_in == idex_rs1_in);
wire match_ex_rs1_wb    = wb_hold_can_fwd && (wb_hold_WR  == idex_rs1_in);

wire match_ex_rs2_exmem = exmem_can_fwd   && (exmem_WR_in == idex_rs2_in);
wire match_ex_rs2_memwb = memwb_can_fwd   && (memwb_WR_in == idex_rs2_in);
wire match_ex_rs2_wb    = wb_hold_can_fwd && (wb_hold_WR  == idex_rs2_in);


// EX 阶段 ALU A口前递控制与数据
assign ForwardValueA   = match_ex_rs1_exmem ? exmem_forward_value :
                         match_ex_rs1_memwb ? memwb_value_in      :
                         match_ex_rs1_wb    ? WBHoldValue         :
                                              idex_RD1_in;

// EX 阶段 ALU B口前递控制与数据
assign ForwardValueB   = match_ex_rs2_exmem ? exmem_forward_value :
                         match_ex_rs2_memwb ? memwb_value_in      :
                         match_ex_rs2_wb    ? WBHoldValue         :
                                              idex_RD2_in;
                                      
endmodule



module ALU(A, B, ALUOp, ALUCtrl, zero, ALU_result, Addr_result);
    input signed [31:0] A;
    input signed [31:0] B;
    input [3:0] ALUOp;
    input [8:0] ALUCtrl;
    output zero;
    output reg signed [31:0] ALU_result;
    output [31:0] Addr_result;

    assign zero = (ALU_result == 32'b0);
    assign Addr_result = A + B;

    always @(*) begin
        case (1'b1)
            ALUCtrl[0]: ALU_result = A + B;
            ALUCtrl[1]: ALU_result = A - B;
            ALUCtrl[2]: ALU_result = A & B;
            ALUCtrl[3]: ALU_result = A | B;
            ALUCtrl[4]: ALU_result = A ^ B;
            ALUCtrl[5]: ALU_result = A >>> B[4:0];
            ALUCtrl[6]: ALU_result = A << B[4:0];
            ALUCtrl[7]: ALU_result = A >> B[4:0];
            ALUCtrl[8]: ALU_result = (A == B) ? 32'b0 : 32'b1;
            default:    ALU_result = 32'b0;
        endcase
    end
endmodule

//承担MEM/WB寄存器的功能


module DM(
    Addr,
    ExAddr,
    ExPipeValid,
    ExPipeEn,
    ExDMCtrl,
    ExWDSel,
    ExPipeWD,
    WD,
    clk,
    DMCtrl,
    RD,
    rst,
    mmio_key_n,
    mmio_led,
    display_square_x,
    display_square_y,
    display_square_rgb,
    display_tile_busy,
    display_tile_we,
    display_tile_addr,
    display_tile_value,
    PipeWD,
    PipeValid,
    PipeRFWrite,
    PipeWR,
    PipeWDSel,
    PipePCA4,
    PipeALUResult,
    memwb_valid,
    memwb_RFWrite,
    memwb_WR,
    memwb_WDSel,
    memwb_PCA4,
    memwb_ALU_result
);
    input [11:2] Addr;
    input [11:2] ExAddr;
    input ExPipeValid;
    input ExPipeEn;
    input ExDMCtrl;
    input [1:0] ExWDSel;
    input [31:0] ExPipeWD;
    input [31:0] WD;
    input clk;
    input DMCtrl;
    output [31:0] RD;

    input rst;
    input [3:0] mmio_key_n;
    output reg [3:0] mmio_led;
    output reg [9:0] display_square_x;
    output reg [9:0] display_square_y;
    output reg [11:0] display_square_rgb;
    input display_tile_busy;
    output reg display_tile_we;
    output reg [10:0] display_tile_addr;
    output reg [3:0] display_tile_value;
    input [31:0] PipeWD;
    input PipeValid;
    input PipeRFWrite;
    input [4:0] PipeWR;
    input [1:0] PipeWDSel;
    input [31:0] PipePCA4;
    input [31:0] PipeALUResult;
    output reg memwb_valid;
    output reg memwb_RFWrite;
    output reg [4:0] memwb_WR;
    output reg [1:0] memwb_WDSel;
    output reg [31:0] memwb_PCA4;
    output reg [31:0] memwb_ALU_result;
    reg [31:0] memwb_mem_data;

    wire write_en;
    wire [63:0] sram_q;
    wire [63:0] sram_d;
    wire [63:0] sram_bweb;
    wire [10:0] sram_addr;
    wire [1:0] sram_tsel;
    wire ex_mem_req;
    reg [31:0] mmio_timer;
    reg [31:0] mmio_lfsr;
    reg [10:0] display_tile_addr_reg;
    reg tile_write_pending;
    reg [10:0] pending_tile_addr;
    reg [3:0] pending_tile_value;

    localparam [9:0] MMIO_LED_WORD   = 10'h3c0; // byte address 0xf00
    localparam [9:0] MMIO_KEY_WORD   = 10'h3c1; // byte address 0xf04
    localparam [9:0] MMIO_TIMER_WORD = 10'h3c2; // byte address 0xf08
    localparam [9:0] MMIO_LFSR_WORD  = 10'h3c3; // byte address 0xf0c
    localparam [9:0] MMIO_DISPLAY_X_WORD   = 10'h3c4; // byte address 0xf10
    localparam [9:0] MMIO_DISPLAY_Y_WORD   = 10'h3c5; // byte address 0xf14
    localparam [9:0] MMIO_DISPLAY_RGB_WORD = 10'h3c6; // byte address 0xf18
    localparam [9:0] MMIO_TILE_ADDR_WORD   = 10'h3c7; // byte address 0xf1c
    localparam [9:0] MMIO_TILE_DATA_WORD   = 10'h3c8; // byte address 0xf20
    localparam [9:0] MMIO_TILE_STATUS_WORD = 10'h3c9; // byte address 0xf24

    wire ex_is_mmio_addr = (ExAddr == MMIO_LED_WORD) ||
                           (ExAddr == MMIO_KEY_WORD) ||
                           (ExAddr == MMIO_TIMER_WORD) ||
                           (ExAddr == MMIO_LFSR_WORD) ||
                           (ExAddr == MMIO_DISPLAY_X_WORD) ||
                           (ExAddr == MMIO_DISPLAY_Y_WORD) ||
                           (ExAddr == MMIO_DISPLAY_RGB_WORD) ||
                           (ExAddr == MMIO_TILE_ADDR_WORD) ||
                           (ExAddr == MMIO_TILE_DATA_WORD) ||
                           (ExAddr == MMIO_TILE_STATUS_WORD);
    wire ram_write_en;
    wire mmio_write_en;
    wire mmio_read_en;
    wire mmio_lfsr_tick;
    wire [31:0] mmio_lfsr_next;
    wire display_tile_status_busy;
    reg [31:0] mmio_rdata;
    reg mmio_read_pending;
    reg [31:0] mmio_read_pending_data;

    assign ex_mem_req = ExPipeValid && ExPipeEn &&
                        (ExDMCtrl || (ExWDSel == `WDSel_FromMEM));
    assign write_en = !rst && ExPipeValid && ExPipeEn && ExDMCtrl;
    assign ram_write_en = write_en && !ex_is_mmio_addr;
    assign mmio_write_en = write_en && ex_is_mmio_addr;
    assign mmio_read_en = ExPipeValid && ExPipeEn && !ExDMCtrl &&
                          (ExWDSel == `WDSel_FromMEM) && ex_is_mmio_addr;
    assign mmio_lfsr_tick = (mmio_timer[22:0] == 23'h7fffff);
    assign mmio_lfsr_next = {mmio_lfsr[30:0],
                             mmio_lfsr[31] ^ mmio_lfsr[21] ^
                             mmio_lfsr[1] ^ mmio_lfsr[0]};
    assign display_tile_status_busy = display_tile_busy || tile_write_pending;

    always @(*) begin
        case (ExAddr)
            MMIO_LED_WORD:   mmio_rdata = {28'b0, mmio_led};
            MMIO_KEY_WORD:   mmio_rdata = {28'b0, ~mmio_key_n};
            MMIO_TIMER_WORD: mmio_rdata = mmio_timer;
            MMIO_LFSR_WORD:  mmio_rdata = mmio_lfsr;
            MMIO_DISPLAY_X_WORD:   mmio_rdata = {22'b0, display_square_x};
            MMIO_DISPLAY_Y_WORD:   mmio_rdata = {22'b0, display_square_y};
            MMIO_DISPLAY_RGB_WORD: mmio_rdata = {20'b0, display_square_rgb};
            MMIO_TILE_ADDR_WORD:   mmio_rdata = {21'b0, display_tile_addr_reg};
            MMIO_TILE_DATA_WORD:   mmio_rdata = {28'b0, display_tile_value};
            MMIO_TILE_STATUS_WORD: mmio_rdata = {31'b0, display_tile_status_busy};
            default:         mmio_rdata = 32'b0;
        endcase
    end

    assign sram_addr = (ex_mem_req && !ex_is_mmio_addr) ? {1'b0, ExAddr} : {1'b0, Addr};
    assign sram_d = {32'b0, ExPipeWD};
    assign sram_bweb = ram_write_en ? 64'hffff_ffff_0000_0000 : 64'hffff_ffff_ffff_ffff;
    assign sram_tsel = 2'b01;
    assign RD = memwb_mem_data;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            memwb_valid <= 1'b0;
            memwb_RFWrite <= 1'b0;
            memwb_WR <= 5'b0;
            memwb_WDSel <= `WDSel_FromALU;
            memwb_PCA4 <= 32'b0;
            memwb_ALU_result <= 32'b0;
            memwb_mem_data <= 32'b0;
            mmio_led <= 4'b0000;
            mmio_timer <= 32'b0;
            mmio_lfsr <= 32'h0000_0001;
            display_square_x <= 10'd304;
            display_square_y <= 10'd224;
            display_square_rgb <= 12'h0f0;
            display_tile_we <= 1'b0;
            display_tile_addr <= 11'd0;
            display_tile_addr_reg <= 11'd0;
            display_tile_value <= 4'd0;
            tile_write_pending <= 1'b0;
            pending_tile_addr <= 11'd0;
            pending_tile_value <= 4'd0;
            mmio_read_pending <= 1'b0;
            mmio_read_pending_data <= 32'b0;
        end
        else begin
            display_tile_we <= 1'b0;
            mmio_timer <= mmio_timer + 32'd1;
            if (mmio_lfsr_tick) begin
                mmio_lfsr <= mmio_lfsr_next;
            end
            if (tile_write_pending && !display_tile_busy) begin
                display_tile_addr <= pending_tile_addr;
                display_tile_value <= pending_tile_value;
                display_tile_we <= 1'b1;
                tile_write_pending <= 1'b0;
            end
            mmio_read_pending <= mmio_read_en;
            mmio_read_pending_data <= mmio_rdata;
            if (mmio_write_en) begin
                case (ExAddr)
                    MMIO_LED_WORD:  mmio_led <= ExPipeWD[3:0];
                    MMIO_LFSR_WORD: mmio_lfsr <= (ExPipeWD == 32'b0) ? 32'h0000_0001 : ExPipeWD;
                    MMIO_DISPLAY_X_WORD: display_square_x <= ExPipeWD[9:0];
                    MMIO_DISPLAY_Y_WORD: display_square_y <= ExPipeWD[9:0];
                    MMIO_DISPLAY_RGB_WORD: display_square_rgb <= ExPipeWD[11:0];
                    MMIO_TILE_ADDR_WORD: display_tile_addr_reg <= ExPipeWD[10:0];
                    MMIO_TILE_DATA_WORD: begin
                        if (!display_tile_status_busy) begin
                            display_tile_addr <= display_tile_addr_reg;
                            display_tile_value <= ExPipeWD[3:0];
                            display_tile_we <= 1'b1;
                        end
                        else begin
                            pending_tile_addr <= display_tile_addr_reg;
                            pending_tile_value <= ExPipeWD[3:0];
                            tile_write_pending <= 1'b1;
                        end
                    end
                    default:        mmio_led <= mmio_led;
                endcase
            end
            memwb_valid <= PipeValid;
            memwb_RFWrite <= PipeRFWrite;
            memwb_WR <= PipeWR;
            memwb_WDSel <= PipeWDSel;
            memwb_PCA4 <= PipePCA4;
            memwb_ALU_result <= PipeALUResult;
            memwb_mem_data <= mmio_read_pending ? mmio_read_pending_data : sram_q[31:0];
        end
    end

    TS1N65LPLL2048X64M8 U_DM_SRAM(
        .CLK(clk),
        .CEB(1'b0),
        .WEB(~ram_write_en),
        .A(sram_addr),
        .D(sram_d),
        .BWEB(sram_bweb),
        .Q(sram_q),
        .TSEL(sram_tsel)
    );
endmodule



module EXT(imm_in, ExtSel, imm_out);
    input [11:0] imm_in;
    input ExtSel;
    output reg [31:0] imm_out;

    always @(imm_in or ExtSel) begin
        case (ExtSel)
            `ExtSel_ZERO:   imm_out = {20'b0, imm_in[11:0]};
            `ExtSel_SIGNED: imm_out = {{20{imm_in[11]}}, imm_in[11:0]};
            default:        imm_out = 32'b0;
        endcase
    end
endmodule


module Flopr(
    input clk,
    input rst,
    input [31:0] in_data,
    input PipeFlush,
    input PipeEn,
    input [31:0] A_PC_in,
    input [31:0] A_PCA4_in,
    input [4:0] A_rs1_in,
    input A_valid_in,
    input A_RFWrite_in,
    input A_DMCtrl_in,
    input A_ALUSrcA_in,
    input [31:0] B_Imm32_in,
    input [11:0] B_Offset_in,
    input [20:1] B_Offset20_in,
    input [6:0] B_opcode_in,
    input [2:0] B_Funct3_in,
    input [4:0] B_rs2_in,
    input [4:0] B_WR_in,
    input [1:0] B_ALUSrcB_in,
    input [1:0] B_NPCOp_in,
    input [1:0] B_WDSel_in,
    input [3:0] B_ALUOp_in,
    input [8:0] B_ALUCtrl_in,
    input [31:0] EX_PCA4_in,
    input [31:0] EX_store_data_in,
    input [4:0] EX_WR_in,
    input [1:0] EX_WDSel_in,
    input EX_valid_in,
    input EX_RFWrite_in,
    input EX_DMCtrl_in,
    output reg [31:0] out_data,
    output reg [31:0] out_data_dup,
    output reg [31:0] A_PC_out,
    output reg [31:0] A_PCA4_out,
    output reg [4:0] A_rs1_out,
    output reg A_valid_out,
    output reg A_RFWrite_out,
    output reg A_DMCtrl_out,
    output reg A_ALUSrcA_out,
    output reg [31:0] B_Imm32_out,
    output reg [11:0] B_Offset_out,
    output reg [20:1] B_Offset20_out,
    output reg [6:0] B_opcode_out,
    output reg [2:0] B_Funct3_out,
    output reg [4:0] B_rs2_out,
    output reg [4:0] B_WR_out,
    output reg [1:0] B_ALUSrcB_out,
    output reg [1:0] B_NPCOp_out,
    output reg [1:0] B_WDSel_out,
    output reg [3:0] B_ALUOp_out,
    output reg [8:0] B_ALUCtrl_out,
    output reg [31:0] EX_PCA4_out,
    output reg [31:0] EX_store_data_out,
    output reg [4:0] EX_WR_out,
    output reg [1:0] EX_WDSel_out,
    output reg EX_valid_out,
    output reg EX_RFWrite_out,
    output reg EX_DMCtrl_out
);
    always @(posedge clk or posedge rst) begin
        if (rst) begin
              out_data <= 32'b0;
            out_data_dup <= 32'b0;

            A_PC_out <= 32'b0;
            A_PCA4_out <= 32'b0;
            A_rs1_out <= 5'b0;
            A_valid_out <= 1'b0;
            A_RFWrite_out <= 1'b0;
            A_DMCtrl_out <= `DMCtrl_RD;
            A_ALUSrcA_out <= `ALUSrcA_A;

            B_Imm32_out <= 32'b0;
            B_Offset_out <= 12'b0;
            B_Offset20_out <= 20'b0;
            B_opcode_out <= 7'b0;
            B_Funct3_out <= 3'b0;
            B_rs2_out <= 5'b0;
            B_WR_out <= 5'b0;
            B_ALUSrcB_out <= `ALUSrcB_B;
            B_NPCOp_out <= `NPC_PC;
            B_WDSel_out <= `WDSel_FromALU;
            B_ALUOp_out <= `ALUOp_ADD;
            B_ALUCtrl_out <= `ALUCtrl_ADD;

            EX_PCA4_out <= 32'b0;
            EX_store_data_out <= 32'b0;
            EX_WR_out <= 5'b0;
            EX_WDSel_out <= `WDSel_FromALU;
            EX_valid_out <= 1'b0;
            EX_RFWrite_out <= 1'b0;
            EX_DMCtrl_out <= `DMCtrl_RD;
        end
        else if (PipeFlush) begin
            A_valid_out <= 1'b0;
            EX_valid_out <= 1'b0;
        end
        else if (PipeEn) begin
            out_data <= in_data;
            out_data_dup <= in_data;

            A_PC_out <= A_PC_in;
            A_PCA4_out <= A_PCA4_in;
            A_rs1_out <= A_rs1_in;
            A_valid_out <= A_valid_in;
            A_RFWrite_out <= A_RFWrite_in;
            A_DMCtrl_out <= A_DMCtrl_in;
            A_ALUSrcA_out <= A_ALUSrcA_in;

            B_Imm32_out <= B_Imm32_in;
            B_Offset_out <= B_Offset_in;
            B_Offset20_out <= B_Offset20_in;
            B_opcode_out <= B_opcode_in;
            B_Funct3_out <= B_Funct3_in;
            B_rs2_out <= B_rs2_in;
            B_WR_out <= B_WR_in;
            B_ALUSrcB_out <= B_ALUSrcB_in;
            B_NPCOp_out <= B_NPCOp_in;
            B_WDSel_out <= B_WDSel_in;
            B_ALUOp_out <= B_ALUOp_in;
            B_ALUCtrl_out <= B_ALUCtrl_in;

            EX_PCA4_out <= EX_PCA4_in;
            EX_store_data_out <= EX_store_data_in;
            EX_WR_out <= EX_WR_in;
            EX_WDSel_out <= EX_WDSel_in;
            EX_valid_out <= EX_valid_in;
            EX_RFWrite_out <= EX_RFWrite_in;
            EX_DMCtrl_out <= EX_DMCtrl_in;
        end
    end
endmodule



module IM(
    input clk,
    input rst,
    input InsMemRW,
    input PCWrite,
    input [11:2] addr,
    output [31:0] Ins
);
    localparam [31:0] PIPELINE_NOP = 32'h0000_0013;

    wire read_en;
    wire [63:0] sram_q;
    wire [63:0] sram_d;
    wire [63:0] sram_bweb;
    wire [10:0] sram_addr;
    wire [1:0] sram_tsel;
    reg read_valid;
    reg hold_valid;
    reg [31:0] hold_ins;

    assign read_en = !rst && InsMemRW && PCWrite; //删掉rst
    assign sram_d = 64'b0;
    assign sram_bweb = 64'hffff_ffff_ffff_ffff;
    assign sram_addr = {1'b0, addr};
    assign sram_tsel = 2'b01;
    assign Ins = hold_valid ? hold_ins :
                 (read_valid ? sram_q[31:0] : PIPELINE_NOP);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            read_valid <= 1'b1;
            hold_valid <= 1'b0;
            hold_ins <= PIPELINE_NOP;
        end
        else begin
            if (read_en) begin
                read_valid <= 1'b1;
                hold_valid <= 1'b0;
            end
            else if (read_valid && !hold_valid) begin
                hold_valid <= 1'b1;
                hold_ins <= sram_q[31:0];
            end
        end
    end

    TS1N65LPLL2048X64M8 #(.INIT_NOP(1), .INIT_LED_MMIO(1)) U_IM_SRAM(
        .CLK(clk),
        .CEB(1'b0),
        .WEB(1'b1),
        .A(sram_addr),
        .D(sram_d),
        .BWEB(sram_bweb),
        .Q(sram_q),
        .TSEL(sram_tsel)
    );
endmodule




module IR(
    input [31:0] in_ins,
    input clk,
    input rst,
    input IRWrite,
    input PipeFlush,
    output reg [31:0] out_ins,
    output [6:0] opcode,
    output [2:0] Funct3,
    output [6:0] Funct7,
    output [4:0] rs1,
    output [4:0] rs2,
    output [4:0] rd,
    output [11:0] Imm12,
    output [20:1] Offset20,
    output [11:0] Offset
);


    always @(posedge clk or posedge rst) begin
        if (rst) begin
            out_ins <= 32'h0000_0013;
        end
        else if (PipeFlush) begin
            out_ins <= 32'h0000_0013;
        end
        else if (IRWrite) begin
            out_ins <= in_ins;
        end
    end

    assign opcode   = out_ins[6:0];
    assign Funct3   = out_ins[14:12];
    assign Funct7   = out_ins[31:25];
    assign rs1      = out_ins[19:15];
    assign rs2      = out_ins[24:20];
    assign rd       = out_ins[11:7];
    assign Imm12    = out_ins[31:20];
    assign Offset20 = {out_ins[31], out_ins[19:12], out_ins[20], out_ins[30:21]};
    assign Offset   = (opcode == `INSTR_BTYPE_OP) ? {out_ins[31], out_ins[7], out_ins[30:25], out_ins[11:8]} :
                      (opcode == `INSTR_SW_OP)    ? {out_ins[31:25], out_ins[11:7]} :
                                                     Imm12;
endmodule



module MUX_2to1_A(
    X,
    Y,
    control,
    out
);
    input [31:0] X;
    input [31:0] Y;
    input control;
    output reg [31:0] out;

    always @(*) begin
        out = control ? Y : X;
    end
endmodule



module MUX_3to1(
    X,
    Y,
    Z,
    control,
    out,
    PipeWR,
    DecodeWR
);
    input [4:0] X;
    input [4:0] Y;
    input [4:0] Z;
    input [1:0] control;
    output [4:0] out;
    input [4:0] PipeWR;
    output reg [4:0] DecodeWR;

    assign out = PipeWR;

    always @(*) begin
        case(control)
            `RegSel_rd   : DecodeWR = X;
            `RegSel_rt   : DecodeWR = Y;
            `RegSel_31   : DecodeWR = Z;
            default:      DecodeWR = 5'b0;
        endcase
    end
endmodule



module MUX_3to1_B(
    X,
    Y,
    Z,
    control,
    out,
    PipeImm32,
    PipeOffset,
    StoreDataOut
);
    input [31:0] X;
    input [31:0] Y;
    input [11:0] Z;
    input [1:0] control;
    output reg signed [31:0] out;

    input [31:0] PipeImm32;
    input [11:0] PipeOffset;
    output [31:0] StoreDataOut;

    assign StoreDataOut = X;

    always @(*) begin
        case(control)
            `ALUSrcB_B      : out = X;
            `ALUSrcB_Imm    : out = PipeImm32;
            `ALUSrcB_Offset : out = $signed(PipeOffset);
            `ALUSrcB_else   : out = X;
        endcase
    end
endmodule


module MUX_3to1_LMD(
    X,
    Y,
    Z,
    control,
    out,
    PipeALUResult
);
    input [31:0] X;
    input [31:0] Y;
    input [31:0] Z;
    input [1:0] control;
    output reg [31:0] out;
    input [31:0] PipeALUResult;

    always @(*) begin
        case (control)
            `WDSel_FromALU: out = PipeALUResult;
            `WDSel_FromMEM: out = Y;
            `WDSel_FromPC:  out = Z;
            default:        out = 32'b0;
        endcase
    end
endmodule


module NPC(
    input clk,
    input rst,
    input [31:0] PC,
    output reg [31:0] PCA4,
    output reg [31:0] NPC,
    input zero,
    input [31:0] idex_PC,
    input [31:0] idex_PCA4,
    input [11:0] idex_Offset,
    input [20:1] idex_Offset20,
    input [31:0] idex_Imm32,
    input [6:0] idex_opcode,
    input [2:0] idex_Funct3,
    input idex_valid,
    input [31:0] rs_ex,
    input [31:0] if_PC,
    input [31:0] if_inst,
    input [31:0] id_PC,
    input [31:0] id_PCA4,
    input [11:0] id_Offset,
    input [20:1] id_Offset20,
    input [31:0] id_Imm32,
    input [6:0] id_opcode,
    input [2:0] id_Funct3,
    input id_valid,
    input [4:0] id_rs1,
    input [4:0] id_rs2,
    input [31:0] id_RD1,
    input [31:0] id_RD2,
    input id_branch_stall,
    input exmem_valid,
    input exmem_RFWrite,
    input [4:0] exmem_WR,
    input [1:0] exmem_WDSel,
    input [31:0] exmem_ALU,
    input [31:0] exmem_PCA4,
    input memwb_valid,
    input memwb_RFWrite,
    input [4:0] memwb_WR,
    input [31:0] memwb_value,
    input [31:0] wb_PCA4_in,
    input id_predict_taken,
    output PipeRedirect,
    output fetch_predict_taken
);
    reg btb_valid;
    reg [31:0] btb_pc;
    reg [31:0] btb_target;
    wire [31:0] id_offset13_ext;
    wire [31:0] id_offset21_ext;
    wire [31:0] exmem_forward_value;
    wire [31:0] id_rs1_value;
    wire [31:0] id_rs2_value;
    wire is_jal_id;
    wire is_jalr_id;
    wire is_btype_id;
    wire branch_taken_id;
    wire branch_redirect_id;
    wire jal_redirect_id;
    wire jalr_redirect_id;
    wire branch_predict_taken_id;
    wire branch_mispredict_id;
    wire [31:0] branch_target_id;
    wire [31:0] branch_recover_target_id;
    wire [31:0] actual_target_id;
    wire btb_hit;

    assign id_offset13_ext = {{19{id_Offset[11]}}, id_Offset, 1'b0};
    assign id_offset21_ext = {{11{id_Offset20[20]}}, id_Offset20, 1'b0};
    assign exmem_forward_value = (exmem_WDSel == `WDSel_FromPC) ? exmem_PCA4 : exmem_ALU;
    assign id_rs1_value = (exmem_valid && exmem_RFWrite && (exmem_WR != 5'b0) &&
                           (exmem_WDSel != `WDSel_FromMEM) && (exmem_WR == id_rs1)) ? exmem_forward_value :
                          (memwb_valid && memwb_RFWrite && (memwb_WR != 5'b0) &&
                           (memwb_WR == id_rs1)) ? memwb_value :
                          id_RD1;
    assign id_rs2_value = (exmem_valid && exmem_RFWrite && (exmem_WR != 5'b0) &&
                           (exmem_WDSel != `WDSel_FromMEM) && (exmem_WR == id_rs2)) ? exmem_forward_value :
                          (memwb_valid && memwb_RFWrite && (memwb_WR != 5'b0) &&
                           (memwb_WR == id_rs2)) ? memwb_value :
                          id_RD2;

    assign is_jal_id   = id_valid && !id_branch_stall && (id_opcode == `INSTR_JAL_OP);
    assign is_jalr_id  = id_valid && !id_branch_stall && (id_opcode == `INSTR_JALR_OP);
    assign is_btype_id = id_valid && !id_branch_stall && (id_opcode == `INSTR_BTYPE_OP);

    assign branch_taken_id = is_btype_id &&
                             (((id_Funct3 == `INSTR_BEQ_FUNCT) && (id_rs1_value == id_rs2_value)) ||
                              ((id_Funct3 == `INSTR_BNE_FUNCT) && (id_rs1_value != id_rs2_value)));

    assign branch_predict_taken_id = id_predict_taken;
    assign branch_mispredict_id = is_btype_id && (branch_taken_id != branch_predict_taken_id);
    assign branch_target_id = id_PC + id_offset13_ext;
    assign branch_recover_target_id = branch_taken_id ? branch_target_id : id_PCA4;
    assign branch_redirect_id = branch_mispredict_id;
    assign jal_redirect_id    = is_jal_id;
    assign jalr_redirect_id   = is_jalr_id;
    assign actual_target_id = jalr_redirect_id   ? ((id_rs1_value + id_Imm32) & 32'hffff_fffe) :
                              jal_redirect_id    ? (id_PC + id_offset21_ext) :
                              branch_redirect_id ? branch_recover_target_id :
                                                   id_PCA4;

    assign PipeRedirect    = branch_redirect_id || jal_redirect_id || jalr_redirect_id;
    assign btb_hit = btb_valid && (PC == btb_pc);
    assign fetch_predict_taken = btb_hit;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            btb_valid <= 1'b0;
            btb_pc <= 32'b0;
            btb_target <= 32'b0;
        end
        else if (is_btype_id && id_Offset[11]) begin
            btb_valid <= 1'b1;
            btb_pc <= id_PC;
            btb_target <= branch_target_id;
        end
    end

    always @(*) begin
        PCA4 = wb_PCA4_in;
        NPC = PipeRedirect ? actual_target_id :
              btb_hit      ? btb_target :
                             (PC + 32'd4);
    end




endmodule



module PC(
    input clk,
    input rst,
    input PCWrite,
    input [31:0] NPC,
    input PipeFlush,
    input PredictTaken,
    output reg [31:0] PC,
    output reg [31:0] ifid_PC,
    output reg [31:0] ifid_PCA4,
    output reg ifid_valid,
    output reg ifid_predict_taken,
    output [31:0] if_req_pc
);
    reg [31:0] req_pc;
    reg req_valid;

    assign if_req_pc = req_pc;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            PC <= 32'hffff_fffc;
            req_pc <= 32'b0;
            req_valid <= 1'b1;
            ifid_PC <= 32'b0;
            ifid_PCA4 <= 32'b0;
            ifid_valid <= 1'b0;
            ifid_predict_taken <= 1'b0;
        end
        else begin
            if (PipeFlush) begin
                ifid_valid <= 1'b0;
                ifid_predict_taken <= 1'b0;
            end
            else if (PCWrite) begin
                ifid_PC <= req_pc;
                ifid_PCA4 <= req_pc + 32'd4;
                ifid_valid <= req_valid;
                ifid_predict_taken <= PredictTaken;
            end

            if (PCWrite) begin
                PC <= NPC;
                req_pc <= NPC;
                req_valid <= 1'b1;
            end
        end
    end
endmodule



module RF(
    input  [4:0]  RR1,
    input  [4:0]  RR2,
    input  [4:0]  WR,
    input  [31:0] WD,
    input         RFWrite,
    input         clk,
    output [31:0] RD1,
    output [31:0] RD2
);

    reg [31:0] register [0:31];

    always @(posedge clk) begin
        if (RFWrite && (WR != 5'b0)) begin
            register[WR] <= WD;
            `ifdef DEBUG
                $display("-------------------------------------------------------------------------");
                $display("R[00-07]=%8X %8X %8X %8X %8X %8X %8X %8X", 0, register[1], register[2], register[3], register[4], register[5], register[6], register[7]);
                $display("R[08-15]=%8X %8X %8X %8X %8X %8X %8X %8X", register[8], register[9], register[10], register[11], register[12], register[13], register[14], register[15]);
                $display("R[16-23]=%8X %8X %8X %8X %8X %8X %8X %8X", register[16], register[17], register[18], register[19], register[20], register[21], register[22], register[23]);
                $display("R[24-31]=%8X %8X %8X %8X %8X %8X %8X %8X", register[24], register[25], register[26], register[27], register[28], register[29], register[30], register[31]);
            `endif
        end
    end

    assign RD1 = (RR1 == 5'b0) ? 32'h0 : register[RR1];
    assign RD2 = (RR2 == 5'b0) ? 32'h0 : register[RR2];

endmodule

