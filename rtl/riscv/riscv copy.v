`timescale 1ns / 1ps

`define DEBUG 1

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

module riscv(
    input clk,
    input rst
);

    wire RFWrite, DMCtrl, PCWrite, IRWrite, InsMemRW, ExtSel, zero, ALUSrcA;
    wire [1:0] ALUSrcB, NPCOp, WDSel, RegSel;
    wire [3:0] ALUOp;
    wire Dec_RFWrite, Dec_DMCtrl, Dec_ALUSrcA;
    wire [1:0] Dec_ALUSrcB, Dec_NPCOp, Dec_WDSel;
    wire [3:0] Dec_ALUOp;

    wire PipeFlushIDEX;
    wire [31:0] ForwardValueA, ForwardValueB, IDForwardValue1, WBHoldValue;
    wire IDJalrPredEn;

    wire [6:0] opcode;
    wire [2:0] Funct3;
    wire [6:0] Funct7;
    wire [4:0] rs1, rs2, rd;
    wire [11:0] Imm12;
    wire [31:0] Imm32;
    wire [20:1] Offset20;
    wire [11:0] Offset;

    wire [31:0] PC, NPC, PCA4;
    wire [31:0] in_ins, out_ins;
    wire [31:0] RD1, RD2, RD1_r, RD2_r;
    wire [31:0] WD, A, B;
    wire [31:0] ALU_result, ALU_result_r;
    wire [31:0] RD, DR_out;
    wire [31:0] StoreData_ex;
    wire [4:0] WR;
    wire [4:0] WR_d;

    wire [31:0] ifid_PC, ifid_PCA4;
    wire ifid_valid;
    wire ifid_pred_taken;
    wire [31:0] ifid_pred_target;

    wire [31:0] idex_PC, idex_PCA4, idex_Imm32;
    wire [31:0] idex_pred_target;
    wire [11:0] idex_Offset;
    wire [20:1] idex_Offset20;
    wire [6:0] idex_opcode;
    wire [2:0] idex_Funct3;
    wire [4:0] idex_rs1, idex_rs2, idex_WR;
    wire idex_valid, idex_RFWrite, idex_DMCtrl, idex_ALUSrcA;
    wire idex_pred_taken;
    wire [1:0] idex_ALUSrcB, idex_NPCOp, idex_WDSel;
    wire [3:0] idex_ALUOp;

    wire [31:0] exmem_PCA4, exmem_store_data;
    wire [4:0] exmem_WR;
    wire [1:0] exmem_WDSel;
    wire exmem_valid, exmem_RFWrite, exmem_DMCtrl;

    wire memwb_valid, memwb_RFWrite;
    wire [4:0] memwb_WR;
    wire [1:0] memwb_WDSel;
    wire [31:0] memwb_PCA4, memwb_ALU_result;

    wire PredTaken_id;
    wire [31:0] PredTarget_id;
    wire PipeRedirect;
    wire idex_pipe_en;
    wire exmem_pipe_en;



    assign opcode   = out_ins[6:0];
    assign Funct3   = out_ins[14:12];
    assign Funct7   = out_ins[31:25];
    assign rs1      = out_ins[19:15];
    assign rs2      = out_ins[24:20];
    assign rd       = out_ins[11:7];
    assign Imm12    = out_ins[31:20];

    assign Offset20 = {out_ins[31], out_ins[19:12], out_ins[20], out_ins[30:21]};//专门给jal指令用
    assign Offset = (opcode == `INSTR_BTYPE_OP) ? {out_ins[31], out_ins[7], out_ins[30:25], out_ins[11:8]} :
                    (opcode == `INSTR_SW_OP)    ? {out_ins[31:25], out_ins[11:7]} :
                    Imm12;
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
        .id_RD1_in(RD1),
        .idex_valid(idex_valid),
        .idex_RFWrite_in(idex_RFWrite),
        .idex_ALUSrcA_in(idex_ALUSrcA),
        .idex_ALUSrcB_in(idex_ALUSrcB),
        .idex_NPCOp_in(idex_NPCOp),
        .idex_WDSel_in(idex_WDSel),
        .idex_ALUOp_in(idex_ALUOp),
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
        .PipeFlushIDEX(PipeFlushIDEX),
        .IDForwardValue1(IDForwardValue1),
        .IDJalrPredEn(IDJalrPredEn),
        .ForwardValueA(ForwardValueA),
        .ForwardValueB(ForwardValueB),
        .WBHoldValue(WBHoldValue),
        .idex_pipe_en(idex_pipe_en),
        .exmem_pipe_en(exmem_pipe_en)
    );

    PC U_PC(
        .clk(clk),
        .rst(rst),
        .PCWrite(PCWrite),
        .NPC(NPC),
        .PipeFlush(PipeRedirect),
        .IDPredTaken_in(PredTaken_id),
        .IDPredTarget_in(PredTarget_id),
        .PC(PC),
        .ifid_PC(ifid_PC),
        .ifid_PCA4(ifid_PCA4),
        .ifid_valid(ifid_valid),
        .ifid_pred_taken(ifid_pred_taken),
        .ifid_pred_target(ifid_pred_target)
    );

    NPC U_NPC(
        .NPCOp(NPCOp),
        .Offset12(Offset),
        .Offset20(Offset20),
        .PC(PC),
        .rs(RD1),
        .PCA4(PCA4),
        .NPC(NPC),
        .ImmJalr(idex_Imm32),
        .IDOpcode(opcode),
        .IDFunct3(Funct3),
        .IDPC(ifid_PC),
        .IDValid(ifid_valid),
        .IDRsValue(IDForwardValue1),
        .IDImm32(Imm32),
        .IDJalrPredEn(IDJalrPredEn),
        .zero(zero),
        .idex_PC(idex_PC),
        .idex_PCA4(idex_PCA4),
        .idex_Offset(idex_Offset),
        .idex_Offset20(idex_Offset20),
        .idex_Imm32(idex_Imm32),
        .idex_opcode(idex_opcode),
        .idex_Funct3(idex_Funct3),
        .idex_valid(idex_valid),
        .idex_pred_taken(idex_pred_taken),
        .idex_pred_target(idex_pred_target),
        .rs_ex(A),
        .wb_PCA4_in(memwb_PCA4),
        .PredTaken_id(PredTaken_id),
        .PredTarget_id(PredTarget_id),
        .PipeRedirect(PipeRedirect)
    );

    IM U_IM(
        .clk(clk),
        .rst(rst),
        .InsMemRW(InsMemRW),
        .PCWrite(PCWrite),
        .addr(PC[11:2]),
        .Ins(in_ins)
    );

    IR U_IR(
        .clk(clk),
        .IRWrite(IRWrite),
        .in_ins(in_ins),
        .out_ins(out_ins)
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
        .Y(DR_out),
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
        .A_pred_target_in(ifid_pred_target),
        .A_rs1_in(rs1),
        .A_valid_in(ifid_valid),
        .A_RFWrite_in(Dec_RFWrite),
        .A_DMCtrl_in(Dec_DMCtrl),
        .A_ALUSrcA_in(Dec_ALUSrcA),
        .A_pred_taken_in(ifid_pred_taken),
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
        .A_pred_target_out(idex_pred_target),
        .A_rs1_out(idex_rs1),
        .A_valid_out(idex_valid),
        .A_RFWrite_out(idex_RFWrite),
        .A_DMCtrl_out(idex_DMCtrl),
        .A_ALUSrcA_out(idex_ALUSrcA),
        .A_pred_taken_out(idex_pred_taken),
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
        .A_pred_target_in(32'b0),
        .A_rs1_in(5'b0),
        .A_valid_in(1'b0),
        .A_RFWrite_in(1'b0),
        .A_DMCtrl_in(`DMCtrl_RD),
        .A_ALUSrcA_in(`ALUSrcA_A),
        .A_pred_taken_in(1'b0),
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
        .A_pred_target_out(),
        .A_rs1_out(),
        .A_valid_out(),
        .A_RFWrite_out(),
        .A_DMCtrl_out(),
        .A_ALUSrcA_out(),
        .A_pred_taken_out(),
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
        .Z(Offset),   //这两个信号不能用，因为要的是id/ex寄存器中的值，而不是立即数生成模块的输出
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
        .zero(zero),
        .ALU_result(ALU_result)
    );

    Flopr U_ALUOut(
        .clk(clk),
        .rst(rst),
        .in_data(ALU_result),
        .PipeFlush(1'b0),
        .PipeEn(exmem_pipe_en),
        .A_PC_in(32'b0),
        .A_PCA4_in(32'b0),
        .A_pred_target_in(32'b0),
        .A_rs1_in(5'b0),
        .A_valid_in(1'b0),
        .A_RFWrite_in(1'b0),
        .A_DMCtrl_in(`DMCtrl_RD),
        .A_ALUSrcA_in(`ALUSrcA_A),
        .A_pred_taken_in(1'b0),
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
        .EX_PCA4_in(idex_PCA4),
        .EX_store_data_in(StoreData_ex),
        .EX_WR_in(idex_WR),
        .EX_WDSel_in(idex_WDSel),
        .EX_valid_in(idex_valid),
        .EX_RFWrite_in(idex_RFWrite),
        .EX_DMCtrl_in(idex_DMCtrl),
        .out_data(ALU_result_r),
        .A_PC_out(),
        .A_PCA4_out(),
        .A_pred_target_out(),
        .A_rs1_out(),
        .A_valid_out(),
        .A_RFWrite_out(),
        .A_DMCtrl_out(),
        .A_ALUSrcA_out(),
        .A_pred_taken_out(),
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
        .EX_PCA4_out(exmem_PCA4),
        .EX_store_data_out(exmem_store_data),
        .EX_WR_out(exmem_WR),
        .EX_WDSel_out(exmem_WDSel),
        .EX_valid_out(exmem_valid),
        .EX_RFWrite_out(exmem_RFWrite),
        .EX_DMCtrl_out(exmem_DMCtrl)
    );

    DM U_DM(
        .Addr(ALU_result_r[11:2]),
        .WD(RD2_r),
        .clk(clk),
        .DMCtrl(DMCtrl),
        .RD(RD),
        .rst(rst),
        .PipeWD(exmem_store_data),
        .PipeValid(exmem_valid),
        .PipeRFWrite(exmem_RFWrite),
        .PipeWR(exmem_WR),
        .PipeWDSel(exmem_WDSel),
        .PipePCA4(exmem_PCA4),
        .PipeALUResult(ALU_result_r),
        .memwb_valid(memwb_valid),
        .memwb_RFWrite(memwb_RFWrite),
        .memwb_WR(memwb_WR),
        .memwb_WDSel(memwb_WDSel),
        .memwb_PCA4(memwb_PCA4),
        .memwb_ALU_result(memwb_ALU_result)
    );

    assign DR_out = RD;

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
    input [31:0] id_RD1_in,
    input idex_valid,
    input idex_RFWrite_in,
    input idex_ALUSrcA_in,
    input [1:0] idex_ALUSrcB_in,
    input [1:0] idex_NPCOp_in,
    input [1:0] idex_WDSel_in,
    input [3:0] idex_ALUOp_in,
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
    output reg PipeFlushIDEX,
    output [31:0] IDForwardValue1,
    output reg IDJalrPredEn,
    output [31:0] ForwardValueA,
    output [31:0] ForwardValueB,
    output reg [31:0] WBHoldValue,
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
    reg id_uses_rs1;
    reg id_uses_rs2;
    reg id_is_ctrl_flow;
    reg load_use_stall;
    reg jalr_id_stall;
    reg exmem_load_use_stall;
    reg id_jalr_load_hazard;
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

//给wb阶段写入寄存器的信号打一拍，以解决时序路径过长的问题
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


    //id阶段译码逻辑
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

        load_use_stall = ifid_valid &&
                         idex_valid &&
                         idex_RFWrite_in &&
                         (idex_WDSel_in == `WDSel_FromMEM) &&
                         (idex_WR_in != 5'b0) &&
                         ((id_uses_rs1 && (rs1_curr == idex_WR_in)) ||
                          (id_uses_rs2 && (rs2_curr == idex_WR_in)));

        exmem_load_use_stall = ifid_valid &&
                               exmem_valid &&
                               exmem_RFWrite_in &&
                               (exmem_WDSel_in == `WDSel_FromMEM) &&
                               (exmem_WR_in != 5'b0) &&
                               ((id_uses_rs1 && (rs1_curr == exmem_WR_in)) ||
                                (id_uses_rs2 && (rs2_curr == exmem_WR_in)));

        id_jalr_load_hazard = ifid_valid &&
                              (opcode == `INSTR_JALR_OP) &&
                              (Funct3 == 3'b000) &&
                              (((idex_valid && idex_RFWrite_in &&
                                 (idex_WDSel_in == `WDSel_FromMEM) &&
                                 (idex_WR_in != 5'b0) &&
                                 (rs1_curr == idex_WR_in))) ||
                               ((exmem_valid && exmem_RFWrite_in &&
                                 (exmem_WDSel_in == `WDSel_FromMEM) &&
                                 (exmem_WR_in != 5'b0) &&
                                 (rs1_curr == exmem_WR_in))) ||
                               ((memwb_valid && memwb_RFWrite_in &&
                                 (memwb_WDSel_in == `WDSel_FromMEM) &&
                                 (memwb_WR_in != 5'b0) &&
                                 (rs1_curr == memwb_WR_in))));

        jalr_id_stall = ifid_valid &&
                        (opcode == `INSTR_JALR_OP) &&
                        idex_valid &&
                        idex_RFWrite_in &&
                        (idex_WR_in != 5'b0) &&
                        (rs1_curr == idex_WR_in);

        stall = (load_use_stall || exmem_load_use_stall ||
                 jalr_id_stall) && !PipeRedirect;//stall和PipeRedirect不能同时发生，优先级PipeRedirect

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
        RFWrite = memwb_valid && memwb_RFWrite_in;
        DMCtrl = exmem_valid && exmem_DMCtrl_in;
        ExtSel = d_ExtSel;
        ALUSrcA = idex_ALUSrcA_in;
        ALUSrcB = idex_ALUSrcB_in;
        RegSel = d_RegSel;
        NPCOp = idex_NPCOp_in;
        WDSel = memwb_valid ? memwb_WDSel_in : `WDSel_FromALU;
        ALUOp = idex_ALUOp_in;
        PipeFlushIDEX = stall || PipeRedirect;
        IDJalrPredEn = !id_jalr_load_hazard;
        exmem_forward_value = (exmem_WDSel_in == `WDSel_FromPC) ? exmem_PCA4_in : exmem_ALU_in;
    end


// EX/MEM 级能前递的前提：有效指令 && 需要写回寄存器 && 目标不是 x0 && 不是 Load (因为 Load 数据还没出来)
wire exmem_can_fwd = exmem_valid && exmem_RFWrite_in && (exmem_WR_in != 5'b0) && (exmem_WDSel_in != `WDSel_FromMEM);

// MEM/WB 级能前递的前提：有效指令 && 需要写回寄存器 && 目标不是 x0 && load_use时，为了让
wire memwb_can_fwd = memwb_valid && memwb_RFWrite_in && (memwb_WR_in != 5'b0) && (memwb_WDSel_in != `WDSel_FromMEM); 

// WB_hold 级能前递的前提：
wire wb_hold_can_fwd = wb_hold_valid && wb_hold_RFWrite && (wb_hold_WR != 5'b0);

wire match_id_rs1_exmem = exmem_can_fwd   && (exmem_WR_in == rs1_curr);
wire match_id_rs1_memwb = memwb_can_fwd   && (memwb_WR_in == rs1_curr);
wire match_id_rs1_wb    = wb_hold_can_fwd && (wb_hold_WR  == rs1_curr);

wire match_ex_rs1_exmem = exmem_can_fwd   && (exmem_WR_in == idex_rs1_in);
wire match_ex_rs1_memwb = memwb_can_fwd   && (memwb_WR_in == idex_rs1_in);
wire match_ex_rs1_wb    = wb_hold_can_fwd && (wb_hold_WR  == idex_rs1_in);

wire match_ex_rs2_exmem = exmem_can_fwd   && (exmem_WR_in == idex_rs2_in);
wire match_ex_rs2_memwb = memwb_can_fwd   && (memwb_WR_in == idex_rs2_in);
wire match_ex_rs2_wb    = wb_hold_can_fwd && (wb_hold_WR  == idex_rs2_in);


// ID 阶段前递数据
assign IDForwardValue1 = match_id_rs1_exmem ? exmem_forward_value :
                         match_id_rs1_memwb ? memwb_value_in      :
                         match_id_rs1_wb    ? WBHoldValue         :
                                              id_RD1_in;

// EX 阶段 ALU A口 前递控制与数据
assign ForwardValueA   = match_ex_rs1_exmem ? exmem_forward_value :
                         match_ex_rs1_memwb ? memwb_value_in      :
                         match_ex_rs1_wb    ? WBHoldValue         :
                                              idex_RD1_in;

// EX 阶段 ALU B口 前递控制与数据
assign ForwardValueB   = match_ex_rs2_exmem ? exmem_forward_value :
                         match_ex_rs2_memwb ? memwb_value_in      :
                         match_ex_rs2_wb    ? WBHoldValue         :
                                              idex_RD2_in;
                                      
endmodule

module ALU(A, B, ALUOp, zero, ALU_result);
    input signed [31:0] A;
    input signed [31:0] B;
    input [3:0] ALUOp;
    output zero;
    output reg signed [31:0] ALU_result;

    assign zero = (ALU_result == 32'b0);

    always @(*) begin
        case (ALUOp)
            `ALUOp_ADD: ALU_result = A + B;
            `ALUOp_SUB: ALU_result = A - B;
            `ALUOp_AND: ALU_result = A & B;
            `ALUOp_OR:  ALU_result = A | B;
            `ALUOp_XOR: ALU_result = A ^ B;
            `ALUOp_SRA: ALU_result = A >>> B[4:0];
            `ALUOp_SLL: ALU_result = A << B[4:0];
            `ALUOp_SRL: ALU_result = A >> B[4:0];
            `ALUOp_BR:  ALU_result = (A == B) ? 32'b0 : 32'b1;
            default:    ALU_result = 32'b0;
        endcase
    end
endmodule

//承担MEM/WB寄存器的功能
module DM(
    Addr,
    WD,
    clk,
    DMCtrl,
    RD,
    rst,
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
    input [31:0] WD;
    input clk;
    input DMCtrl;
    output reg [31:0] RD;

    input rst;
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

    reg [31:0] memory [0:1023];
    wire memwb_en;

    assign memwb_en = PipeValid || memwb_valid;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            RD <= 32'b0;
            memwb_valid <= 1'b0;
            memwb_RFWrite <= 1'b0;
            memwb_WR <= 5'b0;
            memwb_WDSel <= `WDSel_FromALU;
            memwb_PCA4 <= 32'b0;
            memwb_ALU_result <= 32'b0;
        end
        else begin
            if (DMCtrl) begin
                memory[Addr] <= PipeWD;
            end
            else if (PipeValid && (PipeWDSel == `WDSel_FromMEM)) begin
                RD <= memory[Addr];
            end

            if (memwb_en) begin
                memwb_valid <= PipeValid;
                memwb_RFWrite <= PipeRFWrite;
                memwb_WR <= PipeWR;
                memwb_WDSel <= PipeWDSel;
                memwb_PCA4 <= PipePCA4;
                memwb_ALU_result <= PipeALUResult;
            end
        end
    end
endmodule

module EXT(imm_in, ExtSel, imm_out);
    input [11:0] imm_in;
    input ExtSel;
    output reg [31:0] imm_out;

    always @(imm_in or ExtSel) begin
        case(ExtSel)
            `ExtSel_ZERO  : imm_out = {20'b0, imm_in[11:0]}; // 零扩展
            `ExtSel_SIGNED: imm_out = {imm_in[11] ? 20'hfffff : 20'h00000, imm_in[11:0]}; // 符号扩展
            default: imm_out = 32'b0;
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
    input [31:0] A_pred_target_in,
    input [4:0] A_rs1_in,
    input A_valid_in,
    input A_RFWrite_in,
    input A_DMCtrl_in,
    input A_ALUSrcA_in,
    input A_pred_taken_in,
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
    input [31:0] EX_PCA4_in,
    input [31:0] EX_store_data_in,
    input [4:0] EX_WR_in,
    input [1:0] EX_WDSel_in,
    input EX_valid_in,
    input EX_RFWrite_in,
    input EX_DMCtrl_in,
    output reg [31:0] out_data,
    output reg [31:0] A_PC_out,
    output reg [31:0] A_PCA4_out,
    output reg [31:0] A_pred_target_out,
    output reg [4:0] A_rs1_out,
    output reg A_valid_out,
    output reg A_RFWrite_out,
    output reg A_DMCtrl_out,
    output reg A_ALUSrcA_out,
    output reg A_pred_taken_out,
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

            A_PC_out <= 32'b0;
            A_PCA4_out <= 32'b0;
            A_pred_target_out <= 32'b0;
            A_rs1_out <= 5'b0;
            A_valid_out <= 1'b0;
            A_RFWrite_out <= 1'b0;
            A_DMCtrl_out <= `DMCtrl_RD;
            A_ALUSrcA_out <= `ALUSrcA_A;
            A_pred_taken_out <= 1'b0;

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

            EX_PCA4_out <= 32'b0;
            EX_store_data_out <= 32'b0;
            EX_WR_out <= 5'b0;
            EX_WDSel_out <= `WDSel_FromALU;
            EX_valid_out <= 1'b0;
            EX_RFWrite_out <= 1'b0;
            EX_DMCtrl_out <= `DMCtrl_RD;
        end
        else if (PipeFlush) begin
              out_data <= 32'b0;

            A_PC_out <= 32'b0;
            A_PCA4_out <= 32'b0;
            A_pred_target_out <= 32'b0;
            A_rs1_out <= 5'b0;
            A_valid_out <= 1'b0;
            A_RFWrite_out <= 1'b0;
            A_DMCtrl_out <= `DMCtrl_RD;
            A_ALUSrcA_out <= `ALUSrcA_A;
            A_pred_taken_out <= 1'b0;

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

            EX_PCA4_out <= 32'b0;
            EX_store_data_out <= 32'b0;
            EX_WR_out <= 5'b0;
            EX_WDSel_out <= `WDSel_FromALU;
            EX_valid_out <= 1'b0;
            EX_RFWrite_out <= 1'b0;
            EX_DMCtrl_out <= `DMCtrl_RD;
        end
        else if (PipeEn) begin
            out_data <= in_data;

            A_PC_out <= A_PC_in;
            A_PCA4_out <= A_PCA4_in;
            A_pred_target_out <= A_pred_target_in;
            A_rs1_out <= A_rs1_in;
            A_valid_out <= A_valid_in;
            A_RFWrite_out <= A_RFWrite_in;
            A_DMCtrl_out <= A_DMCtrl_in;
            A_ALUSrcA_out <= A_ALUSrcA_in;
            A_pred_taken_out <= A_pred_taken_in;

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
    output reg [31:0] Ins
);
    localparam [31:0] PIPELINE_NOP = 32'h0000_0013;

    reg [31:0] memory [0:1023];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            Ins <= PIPELINE_NOP;
        end
        else if (InsMemRW && PCWrite) begin
            Ins <= memory[addr];
        end
    end
endmodule

module IR(
    input [31:0] in_ins,
    input clk,
    input IRWrite,
    output reg [31:0] out_ins
);


    always @(*) begin
            out_ins = in_ins;
    end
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

//load_memory_data的多路选择器，负责选择最终写回寄存器的数据来源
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
    input [1:0] NPCOp,
    input [12:1] Offset12,
    input [20:1] Offset20,
    input [31:0] PC,
    input [31:0] rs,
    output reg [31:0] PCA4,
    output reg [31:0] NPC,
    input [31:0] ImmJalr,
    input [6:0] IDOpcode,
    input [2:0] IDFunct3,
    input [31:0] IDPC,
    input IDValid,
    input [31:0] IDRsValue,
    input [31:0] IDImm32,
    input IDJalrPredEn,
    input zero,
    input [31:0] idex_PC,
    input [31:0] idex_PCA4,
    input [11:0] idex_Offset,
    input [20:1] idex_Offset20,
    input [31:0] idex_Imm32,
    input [6:0] idex_opcode,
    input [2:0] idex_Funct3,
    input idex_valid,
    input idex_pred_taken,
    input [31:0] idex_pred_target,
    input [31:0] rs_ex,
    input [31:0] wb_PCA4_in,
    output PredTaken_id,
    output [31:0] PredTarget_id,
    output PipeRedirect
);
    wire [31:0] id_offset13_ext;
    wire [31:0] id_offset21_ext;
    wire [31:0] ex_offset13_ext;
    wire [31:0] ex_offset21_ext;
    wire [31:0] rs_ex_value;
    wire [31:0] actual_target_ex;
    wire branch_taken_ex;
    wire is_jal_ex;
    wire is_jalr_ex;
    wire branch_mispredict;
    wire jal_mispredict;
    wire jalr_mispredict;

    assign id_offset13_ext = {{19{Offset12[12]}}, Offset12, 1'b0};
    assign id_offset21_ext = {{11{Offset20[20]}}, Offset20, 1'b0};
    assign ex_offset13_ext = {{19{idex_Offset[11]}}, idex_Offset, 1'b0};
    assign ex_offset21_ext = {{11{idex_Offset20[20]}}, idex_Offset20, 1'b0};
    assign rs_ex_value = rs_ex;

    


// 提取指令特征
wire id_is_jal   = IDValid && (IDOpcode == `INSTR_JAL_OP);
wire id_is_jalr  = IDValid && (IDOpcode == `INSTR_JALR_OP) && (IDFunct3 == 3'b000);
wire id_is_btype = IDValid && (IDOpcode == `INSTR_BTYPE_OP);

// 预测逻辑：JAL 必跳；JALR 视使能而定；B-Type 采用 BTFN (向后跳转则预测为跳)
wire id_pred_jal_taken   = id_is_jal;
wire id_pred_jalr_taken  = id_is_jalr && IDJalrPredEn;
wire id_pred_btype_taken = id_is_btype && id_offset13_ext[31]; // offset为负代表向后跳

assign PredTaken_id = id_pred_jal_taken || id_pred_jalr_taken || id_pred_btype_taken;

// 目标地址计算 (Datapath，并行算好)
wire [31:0] id_target_jal   = IDPC + id_offset21_ext;
wire [31:0] id_target_jalr  = (IDRsValue + IDImm32) & 32'hffff_fffe;
wire [31:0] id_target_btype = IDPC + id_offset13_ext;

// ID 级预测地址多路复用
assign PredTarget_id = id_is_jal   ? id_target_jal :
                       id_is_jalr  ? id_target_jalr :
                       id_is_btype ? id_target_btype :
                                     (IDPC + 32'd4);



// 提取执行级指令特征
assign is_jal_ex   = idex_valid && (idex_opcode == `INSTR_JAL_OP);
assign is_jalr_ex  = idex_valid && (idex_opcode == `INSTR_JALR_OP);
wire   is_btype_ex = idex_valid && (idex_opcode == `INSTR_BTYPE_OP);

// 计算实际是否应该跳转
assign branch_taken_ex = is_btype_ex &&
                         (((idex_Funct3 == `INSTR_BEQ_FUNCT) && zero) ||
                          ((idex_Funct3 == `INSTR_BNE_FUNCT) && !zero));

// 计算实际的跳转目标地址 (消除原有的 case 语句，用三元运算符展开为纯组合逻辑 MUX)
assign actual_target_ex = (NPCOp == `NPC_rs)       ? ((rs_ex_value + idex_Imm32) & 32'hffff_fffe) :
                          (NPCOp == `NPC_Offset20) ? (idex_PC + ex_offset21_ext) :
                          (NPCOp == `NPC_Offset12) ? (idex_PC + ex_offset13_ext) :
                                                     idex_PCA4;



// 分支指令预测错误：跳错方向，或者方向对但地址不对
assign branch_mispredict = is_btype_ex && 
                           ((idex_pred_taken != branch_taken_ex) || 
                            (branch_taken_ex && (idex_pred_target != actual_target_ex)));

// 绝对跳转指令预测错误：没预测跳，或者跳的地址不对
assign jal_mispredict  = is_jal_ex  && (!idex_pred_taken || (idex_pred_target != actual_target_ex));
assign jalr_mispredict = is_jalr_ex && (!idex_pred_taken || (idex_pred_target != actual_target_ex));

assign PipeRedirect = branch_mispredict || jal_mispredict || jalr_mispredict;


wire [31:0] ex_recovery_pc = (branch_mispredict && !branch_taken_ex) ? idex_PCA4 : actual_target_ex;
always @(*) begin
    PCA4 = wb_PCA4_in;
// 最终的 NPC 优先级选择：
// 优先级 1: EX 级纠错请求 (冲刷流水线)
// 优先级 2: ID 级预测请求 (前端顺畅取指)
// 优先级 3: 默认 PC + 4
    NPC = PipeRedirect ? ex_recovery_pc :
             PredTaken_id ? PredTarget_id :
                            (PC + 32'd4);
end
// 计算 EX 级纠错时应该恢复的 PC
// 如果是条件分支且实际不该跳，则恢复到顺序执行的 PC (idex_PCA4)；否则修正为实际目标地址




endmodule

module PC(
    input clk,
    input rst,
    input PCWrite,
    input [31:0] NPC,
    input PipeFlush,
    input IDPredTaken_in,
    input [31:0] IDPredTarget_in,
    output reg [31:0] PC,
    output reg [31:0] ifid_PC,
    output reg [31:0] ifid_PCA4,
    output reg ifid_valid,
    output ifid_pred_taken,
    output [31:0] ifid_pred_target
);
    assign ifid_pred_taken = ifid_valid && IDPredTaken_in;
    assign ifid_pred_target = ifid_valid ? IDPredTarget_in : 32'b0;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            PC <= 32'h0000_0000;      //记得要改回来
            ifid_PC <= 32'b0;
            ifid_PCA4 <= 32'b0;
            ifid_valid <= 1'b0;
        end
        else begin
            if (PCWrite) begin
                PC <= NPC;
            end

            if (PipeFlush) begin
                ifid_PC <= 32'b0;
                ifid_PCA4 <= 32'b0;
                ifid_valid <= 1'b0;
            end
            else if (PCWrite) begin
                ifid_PC <= PC;
                ifid_PCA4 <= PC + 32'd4;
                ifid_valid <= !IDPredTaken_in;  //如果跳转的指令就是下一条指令，predtaken_in必然为0，此时ifid_valid为1，下一条指令可以进入流水线；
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
