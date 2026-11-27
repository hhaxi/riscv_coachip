`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module riscv(
    input clk,
    input rst
);

    wire RFWrite, DMCtrl, PCWrite, IRWrite, InsMemRW, ExtSel, zero, ALUSrcA;
    wire [1:0] ALUSrcB, NPCOp, WDSel, RegSel;
    wire [3:0] ALUOp;
    wire Dec_RFWrite, Dec_DMCtrl, Dec_ExtSel, Dec_ALUSrcA;
    wire [1:0] Dec_ALUSrcB, Dec_RegSel, Dec_NPCOp, Dec_WDSel;
    wire [3:0] Dec_ALUOp;

    wire PipeFlushIDEX;
    wire [1:0] ForwardSelA, ForwardSelB;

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
    wire ifid_pred_taken, ifid_pred_is_branch, ifid_pred_is_jal;
    wire [31:0] ifid_pred_target;

    wire [31:0] idex_PC, idex_PCA4, idex_Imm32;
    wire [31:0] idex_pred_target;
    wire [11:0] idex_Offset;
    wire [20:1] idex_Offset20;
    wire [6:0] idex_opcode, idex_Funct7;
    wire [2:0] idex_Funct3;
    wire [4:0] idex_rs1, idex_rs2, idex_rd, idex_WR;
    wire idex_valid, idex_RFWrite, idex_DMCtrl, idex_ExtSel, idex_ALUSrcA;
    wire idex_pred_taken, idex_pred_is_branch, idex_pred_is_jal;
    wire [1:0] idex_ALUSrcB, idex_RegSel, idex_NPCOp, idex_WDSel;
    wire [3:0] idex_ALUOp;

    wire [31:0] exmem_PCA4, exmem_store_data;
    wire [4:0] exmem_WR;
    wire [1:0] exmem_WDSel;
    wire exmem_valid, exmem_RFWrite, exmem_DMCtrl;

    wire memwb_valid, memwb_RFWrite;
    wire [4:0] memwb_WR;
    wire [1:0] memwb_WDSel;
    wire [31:0] memwb_PCA4, memwb_ALU_result;

    wire PredTaken_if, PredIsBranch_if, PredIsJal_if;
    wire [31:0] PredTarget_if;
    wire PipeRedirect;
    wire branch_taken_ex, is_jal_ex, is_jalr_ex;

    assign opcode   = out_ins[6:0];
    assign Funct3   = out_ins[14:12];
    assign Funct7   = out_ins[31:25];
    assign rs1      = out_ins[19:15];
    assign rs2      = out_ins[24:20];
    assign rd       = out_ins[11:7];
    assign Imm12    = out_ins[31:20];

    assign Offset20 = {out_ins[31], out_ins[19:12], out_ins[20], out_ins[30:21]};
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
        .idex_valid(idex_valid),
        .idex_RFWrite_in(idex_RFWrite),
        .idex_DMCtrl_in(idex_DMCtrl),
        .idex_ExtSel_in(idex_ExtSel),
        .idex_ALUSrcA_in(idex_ALUSrcA),
        .idex_ALUSrcB_in(idex_ALUSrcB),
        .idex_RegSel_in(idex_RegSel),
        .idex_NPCOp_in(idex_NPCOp),
        .idex_WDSel_in(idex_WDSel),
        .idex_ALUOp_in(idex_ALUOp),
        .idex_opcode_in(idex_opcode),
        .idex_Funct3_in(idex_Funct3),
        .idex_rs1_in(idex_rs1),
        .idex_rs2_in(idex_rs2),
        .idex_WR_in(idex_WR),
        .exmem_valid(exmem_valid),
        .exmem_RFWrite_in(exmem_RFWrite),
        .exmem_DMCtrl_in(exmem_DMCtrl),
        .exmem_WR_in(exmem_WR),
        .exmem_WDSel_in(exmem_WDSel),
        .memwb_valid(memwb_valid),
        .memwb_RFWrite_in(memwb_RFWrite),
        .memwb_WR_in(memwb_WR),
        .memwb_WDSel_in(memwb_WDSel),
        .PipeRedirect(PipeRedirect),
        .Dec_RFWrite(Dec_RFWrite),
        .Dec_DMCtrl(Dec_DMCtrl),
        .Dec_ExtSel(Dec_ExtSel),
        .Dec_ALUSrcA(Dec_ALUSrcA),
        .Dec_ALUSrcB(Dec_ALUSrcB),
        .Dec_RegSel(Dec_RegSel),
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
        .ForwardSelA(ForwardSelA),
        .ForwardSelB(ForwardSelB)
    );

    PC U_PC(
        .clk(clk),
        .rst(rst),
        .PCWrite(PCWrite),
        .NPC(NPC),
        .PipeFlush(PipeRedirect),
        .PredTaken_in(PredTaken_if),
        .PredIsBranch_in(PredIsBranch_if),
        .PredIsJal_in(PredIsJal_if),
        .PredTarget_in(PredTarget_if),
        .PC(PC),
        .ifid_PC(ifid_PC),
        .ifid_PCA4(ifid_PCA4),
        .ifid_valid(ifid_valid),
        .ifid_pred_taken(ifid_pred_taken),
        .ifid_pred_is_branch(ifid_pred_is_branch),
        .ifid_pred_is_jal(ifid_pred_is_jal),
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
        .FetchIns(in_ins),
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
        .idex_pred_is_branch(idex_pred_is_branch),
        .idex_pred_is_jal(idex_pred_is_jal),
        .idex_pred_target(idex_pred_target),
        .rs_ex(A),
        .wb_PCA4_in(memwb_PCA4),
        .PredTaken_if(PredTaken_if),
        .PredIsBranch_if(PredIsBranch_if),
        .PredIsJal_if(PredIsJal_if),
        .PredTarget_if(PredTarget_if),
        .PipeRedirect(PipeRedirect),
        .branch_taken_ex(branch_taken_ex),
        .is_jal_ex(is_jal_ex),
        .is_jalr_ex(is_jalr_ex)
    );

    IM U_IM(
        .InsMemRW(InsMemRW),
        .addr(PC[11:2]),
        .Ins(in_ins)
    );

    IR U_IR(
        .clk(clk),
        .rst(rst),
        .IRWrite(IRWrite),
        .PipeFlush(PipeRedirect),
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
        .A_PC_in(ifid_PC),
        .A_PCA4_in(ifid_PCA4),
        .A_pred_target_in(ifid_pred_target),
        .A_rs1_in(rs1),
        .A_rd_in(rd),
        .A_valid_in(ifid_valid),
        .A_RFWrite_in(Dec_RFWrite),
        .A_DMCtrl_in(Dec_DMCtrl),
        .A_ExtSel_in(Dec_ExtSel),
        .A_ALUSrcA_in(Dec_ALUSrcA),
        .A_pred_taken_in(ifid_pred_taken),
        .A_pred_is_branch_in(ifid_pred_is_branch),
        .A_pred_is_jal_in(ifid_pred_is_jal),
        .B_Imm32_in(32'b0),
        .B_Offset_in(12'b0),
        .B_Offset20_in(20'b0),
        .B_opcode_in(7'b0),
        .B_Funct7_in(7'b0),
        .B_Funct3_in(3'b0),
        .B_rs2_in(5'b0),
        .B_WR_in(5'b0),
        .B_ALUSrcB_in(`ALUSrcB_B),
        .B_RegSel_in(`RegSel_rd),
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
        .A_rd_out(idex_rd),
        .A_valid_out(idex_valid),
        .A_RFWrite_out(idex_RFWrite),
        .A_DMCtrl_out(idex_DMCtrl),
        .A_ExtSel_out(idex_ExtSel),
        .A_ALUSrcA_out(idex_ALUSrcA),
        .A_pred_taken_out(idex_pred_taken),
        .A_pred_is_branch_out(idex_pred_is_branch),
        .A_pred_is_jal_out(idex_pred_is_jal),
        .B_Imm32_out(),
        .B_Offset_out(),
        .B_Offset20_out(),
        .B_opcode_out(),
        .B_Funct7_out(),
        .B_Funct3_out(),
        .B_rs2_out(),
        .B_WR_out(),
        .B_ALUSrcB_out(),
        .B_RegSel_out(),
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
        .A_PC_in(32'b0),
        .A_PCA4_in(32'b0),
        .A_pred_target_in(32'b0),
        .A_rs1_in(5'b0),
        .A_rd_in(5'b0),
        .A_valid_in(1'b0),
        .A_RFWrite_in(1'b0),
        .A_DMCtrl_in(`DMCtrl_RD),
        .A_ExtSel_in(`ExtSel_ZERO),
        .A_ALUSrcA_in(`ALUSrcA_A),
        .A_pred_taken_in(1'b0),
        .A_pred_is_branch_in(1'b0),
        .A_pred_is_jal_in(1'b0),
        .B_Imm32_in(Imm32),
        .B_Offset_in(Offset),
        .B_Offset20_in(Offset20),
        .B_opcode_in(opcode),
        .B_Funct7_in(Funct7),
        .B_Funct3_in(Funct3),
        .B_rs2_in(rs2),
        .B_WR_in(WR_d),
        .B_ALUSrcB_in(Dec_ALUSrcB),
        .B_RegSel_in(Dec_RegSel),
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
        .A_rd_out(),
        .A_valid_out(),
        .A_RFWrite_out(),
        .A_DMCtrl_out(),
        .A_ExtSel_out(),
        .A_ALUSrcA_out(),
        .A_pred_taken_out(),
        .A_pred_is_branch_out(),
        .A_pred_is_jal_out(),
        .B_Imm32_out(idex_Imm32),
        .B_Offset_out(idex_Offset),
        .B_Offset20_out(idex_Offset20),
        .B_opcode_out(idex_opcode),
        .B_Funct7_out(idex_Funct7),
        .B_Funct3_out(idex_Funct3),
        .B_rs2_out(idex_rs2),
        .B_WR_out(idex_WR),
        .B_ALUSrcB_out(idex_ALUSrcB),
        .B_RegSel_out(idex_RegSel),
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
        .X(RD1_r),
        .Y(32'h0),
        .control(ALUSrcA),
        .out(A),
        .ForwardSel(ForwardSelA),
        .ExMemALU(ALU_result_r),
        .ExMemPCA4(exmem_PCA4),
        .ExMemWDSel(exmem_WDSel),
        .MemWbValue(WD)
    );

    MUX_3to1_B U_MUX_3to1_B(
        .X(RD2_r),
        .Y(Imm32),
        .Z(Offset),
        .control(ALUSrcB),
        .out(B),
        .PipeImm32(idex_Imm32),
        .PipeOffset(idex_Offset),
        .ForwardSel(ForwardSelB),
        .ExMemALU(ALU_result_r),
        .ExMemPCA4(exmem_PCA4),
        .ExMemWDSel(exmem_WDSel),
        .MemWbValue(WD),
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
        .A_PC_in(32'b0),
        .A_PCA4_in(32'b0),
        .A_pred_target_in(32'b0),
        .A_rs1_in(5'b0),
        .A_rd_in(5'b0),
        .A_valid_in(1'b0),
        .A_RFWrite_in(1'b0),
        .A_DMCtrl_in(`DMCtrl_RD),
        .A_ExtSel_in(`ExtSel_ZERO),
        .A_ALUSrcA_in(`ALUSrcA_A),
        .A_pred_taken_in(1'b0),
        .A_pred_is_branch_in(1'b0),
        .A_pred_is_jal_in(1'b0),
        .B_Imm32_in(32'b0),
        .B_Offset_in(12'b0),
        .B_Offset20_in(20'b0),
        .B_opcode_in(7'b0),
        .B_Funct7_in(7'b0),
        .B_Funct3_in(3'b0),
        .B_rs2_in(5'b0),
        .B_WR_in(5'b0),
        .B_ALUSrcB_in(`ALUSrcB_B),
        .B_RegSel_in(`RegSel_rd),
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
        .A_rd_out(),
        .A_valid_out(),
        .A_RFWrite_out(),
        .A_DMCtrl_out(),
        .A_ExtSel_out(),
        .A_ALUSrcA_out(),
        .A_pred_taken_out(),
        .A_pred_is_branch_out(),
        .A_pred_is_jal_out(),
        .B_Imm32_out(),
        .B_Offset_out(),
        .B_Offset20_out(),
        .B_opcode_out(),
        .B_Funct7_out(),
        .B_Funct3_out(),
        .B_rs2_out(),
        .B_WR_out(),
        .B_ALUSrcB_out(),
        .B_RegSel_out(),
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
        .PipeAddr(ALU_result_r[11:2]),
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
