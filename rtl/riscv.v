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

    wire PCWrite_d, IRWrite_d, InsMemRW_d, RFWrite_d, DMCtrl_d, ExtSel_d, ALUSrcA_d;
    wire [1:0] ALUSrcB_d, RegSel_d, NPCOp_d, WDSel_d;
    wire [3:0] ALUOp_d;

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
    wire [4:0] WR;
    wire [4:0] WR_d;

    wire [31:0] ifid_PC, ifid_PCA4;
    wire ifid_valid;
    wire ifid_pred_taken, ifid_pred_is_branch, ifid_pred_is_jal;
    wire [31:0] ifid_pred_target;
    wire im_valid;

    wire [31:0] idex_PC, idex_PCA4, idex_RD1, idex_RD2, idex_Imm32;
    wire [11:0] idex_Offset;
    wire [20:1] idex_Offset20;
    wire [6:0] idex_opcode, idex_Funct7;
    wire [2:0] idex_Funct3;
    wire [4:0] idex_rs1, idex_rs2, idex_rd, idex_WR;
    wire idex_valid, idex_RFWrite, idex_DMCtrl, idex_ExtSel, idex_ALUSrcA;
    wire idex_pred_taken, idex_pred_is_branch, idex_pred_is_jal;
    wire [31:0] idex_pred_target;
    wire [1:0] idex_ALUSrcB, idex_RegSel, idex_NPCOp, idex_WDSel;
    wire [3:0] idex_ALUOp;

    wire [31:0] exmem_ALU_result, exmem_PCA4, exmem_store_data;
    wire [4:0] exmem_WR;
    wire [1:0] exmem_WDSel;
    wire exmem_valid, exmem_RFWrite, exmem_DMCtrl;

    wire [31:0] memwb_PCA4, memwb_ALU_result;
    wire [4:0] memwb_WR;
    wire [1:0] memwb_WDSel;
    wire memwb_valid, memwb_RFWrite;

    wire [31:0] fetch_pc_plus4;
    wire [31:0] next_pc_if, next_pc;
    wire [31:0] RD1_id, RD2_id;
    wire [31:0] exmem_forward_value;
    wire [31:0] forward_a_ex, forward_b_ex;
    wire [31:0] npc_pc_src, npc_rs_src;
    wire [31:0] actual_target_ex, redirect_target;
    wire load_use_stall, load_ctrl_stall, stall;
    wire is_branch_ex, is_jal_ex, is_jalr_ex, branch_taken, pc_redirect;
    wire branch_mispredict, jal_mispredict;
    wire id_uses_rs1, id_uses_rs2, id_is_ctrl_flow;
    wire pred_taken_if, pred_is_branch_if, pred_is_jal_if;
    wire [31:0] pred_target_if;
    wire [1:0] resolve_NPCOp;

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

    assign fetch_pc_plus4 = PC + 32'd4;
    assign im_valid = ifid_valid;

    assign RFWrite = memwb_valid && memwb_RFWrite;
    assign DMCtrl = exmem_valid && exmem_DMCtrl;
    assign PCWrite = !stall;
    assign IRWrite = !stall;
    assign InsMemRW = 1'b1;
    assign ExtSel = ExtSel_d;
    assign ALUSrcA = idex_ALUSrcA;
    assign ALUSrcB = idex_ALUSrcB;
    assign RegSel = RegSel_d;
    assign WDSel = memwb_WDSel;
    assign ALUOp = idex_ALUOp;
    assign WR = memwb_WR;
    assign DR_out = RD;
    assign ALU_result_r = memwb_ALU_result;
    assign idex_RD1 = RD1_r;
    assign idex_RD2 = RD2_r;

    assign RD1_id = (RFWrite && (WR != 5'b0) && (WR == rs1)) ? WD : RD1;
    assign RD2_id = (RFWrite && (WR != 5'b0) && (WR == rs2)) ? WD : RD2;

    assign id_uses_rs1 = (opcode == `INSTR_RTYPE_OP) ||
                         (opcode == `INSTR_ITYPE_OP) ||
                         (opcode == `INSTR_LW_OP)    ||
                         (opcode == `INSTR_SW_OP)    ||
                         (opcode == `INSTR_BTYPE_OP) ||
                         (opcode == `INSTR_JALR_OP);
    assign id_uses_rs2 = (opcode == `INSTR_RTYPE_OP) ||
                         (opcode == `INSTR_SW_OP)    ||
                         (opcode == `INSTR_BTYPE_OP);
    assign id_is_ctrl_flow = (opcode == `INSTR_BTYPE_OP) ||
                             (opcode == `INSTR_JALR_OP);

    assign load_use_stall = idex_valid &&
                            idex_RFWrite &&
                            (idex_WDSel == `WDSel_FromMEM) &&
                            (idex_WR != 5'b0) &&
                            ((id_uses_rs1 && (rs1 == idex_WR)) ||
                             (id_uses_rs2 && (rs2 == idex_WR)));

    assign load_ctrl_stall = id_is_ctrl_flow &&
                             exmem_valid &&
                             exmem_RFWrite &&
                             (exmem_WDSel == `WDSel_FromMEM) &&
                             (exmem_WR != 5'b0) &&
                             (((opcode == `INSTR_BTYPE_OP) &&
                               ((rs1 == exmem_WR) || (rs2 == exmem_WR))) ||
                              ((opcode == `INSTR_JALR_OP) &&
                               (rs1 == exmem_WR)));

    assign is_branch_ex = idex_valid && (idex_opcode == `INSTR_BTYPE_OP);
    assign is_jal_ex = idex_valid && (idex_opcode == `INSTR_JAL_OP);
    assign is_jalr_ex = idex_valid && (idex_opcode == `INSTR_JALR_OP);
    assign branch_taken = is_branch_ex &&
                          (((idex_Funct3 == `INSTR_BEQ_FUNCT) && zero) ||
                           ((idex_Funct3 == `INSTR_BNE_FUNCT) && !zero));
    assign resolve_NPCOp = is_jalr_ex ? `NPC_rs :
                           (is_jal_ex ? `NPC_Offset20 :
                            (is_branch_ex ? `NPC_Offset12 : `NPC_PC)); 
    assign branch_mispredict = is_branch_ex &&
                               ((idex_pred_taken != branch_taken) ||
                                (branch_taken && (idex_pred_target != actual_target_ex)));
    assign jal_mispredict = is_jal_ex &&
                            (!idex_pred_taken || (idex_pred_target != actual_target_ex));
    assign pc_redirect = is_jalr_ex || branch_mispredict || jal_mispredict;
    assign stall = (load_use_stall || load_ctrl_stall) && !pc_redirect;
    assign redirect_target = is_jalr_ex ? actual_target_ex :
                             (branch_mispredict ? (branch_taken ? actual_target_ex : PCA4) :
                              (jal_mispredict ? actual_target_ex : next_pc_if));
    assign next_pc_if = pred_taken_if ? pred_target_if : fetch_pc_plus4;
    assign next_pc = pc_redirect ? redirect_target : next_pc_if;

    assign exmem_forward_value = (exmem_WDSel == `WDSel_FromPC) ? exmem_PCA4 : exmem_ALU_result;
    assign forward_a_ex = (exmem_valid && exmem_RFWrite && (exmem_WR != 5'b0) &&
                           (exmem_WR == idex_rs1) && (exmem_WDSel != `WDSel_FromMEM)) ? exmem_forward_value :
                          (memwb_valid && memwb_RFWrite && (memwb_WR != 5'b0) &&
                           (memwb_WR == idex_rs1)) ? WD :
                          idex_RD1;

    assign forward_b_ex = (exmem_valid && exmem_RFWrite && (exmem_WR != 5'b0) &&
                           (exmem_WR == idex_rs2) && (exmem_WDSel != `WDSel_FromMEM)) ? exmem_forward_value :
                          (memwb_valid && memwb_RFWrite && (memwb_WR != 5'b0) &&
                           (memwb_WR == idex_rs2)) ? WD :
                          idex_RD2;

    assign npc_pc_src = idex_PC;
    assign npc_rs_src = forward_a_ex;
    assign NPCOp = pc_redirect ? resolve_NPCOp :
                   (pred_taken_if ? (pred_is_jal_if ? `NPC_Offset20 : `NPC_Offset12) : `NPC_PC);

    ControlUnit U_ControlUnit(
        .clk(clk), .rst(rst), .zero(zero), .opcode(opcode), .Funct7(Funct7), .Funct3(Funct3),
        .PCWrite(PCWrite_d), .InsMemRW(InsMemRW_d), .IRWrite(IRWrite_d), .RFWrite(RFWrite_d),
        .DMCtrl(DMCtrl_d), .ExtSel(ExtSel_d), .ALUSrcA(ALUSrcA_d), .ALUSrcB(ALUSrcB_d),
        .RegSel(RegSel_d), .NPCOp(NPCOp_d), .WDSel(WDSel_d), .ALUOp(ALUOp_d)
    );

    PC U_PC(
        .clk(clk),
        .rst(rst),
        .PCWrite(PCWrite),
        .NPC(next_pc),
        .Flush(pc_redirect),
        .bp_update_branch(is_branch_ex),
        .bp_update_jal(is_jal_ex),
        .bp_update_taken(branch_taken),
        .bp_update_pc(idex_PC),
        .bp_update_target(actual_target_ex),
        .PC(PC),
        .pred_taken_if(pred_taken_if),
        .pred_is_branch_if(pred_is_branch_if),
        .pred_is_jal_if(pred_is_jal_if),
        .pred_target_if(pred_target_if),
        .ifid_PC(ifid_PC),
        .ifid_PCA4(ifid_PCA4),
        .ifid_valid(ifid_valid),
        .ifid_pred_taken(ifid_pred_taken),
        .ifid_pred_is_branch(ifid_pred_is_branch),
        .ifid_pred_is_jal(ifid_pred_is_jal),
        .ifid_pred_target(ifid_pred_target)
    );

    NPC U_NPC(
        .NPCOp(resolve_NPCOp), .Offset12(idex_Offset), .Offset20(idex_Offset20), .ImmJalr(idex_Imm32),
        .PC(npc_pc_src), .rs(npc_rs_src), .PCA4(PCA4), .NPC(actual_target_ex)
    );

    IM U_IM(
        .clk(clk), .InsMemRW(InsMemRW), .FetchEn(!stall), .addr(PC[11:2]), .Ins(in_ins)
    );

    IR U_IR(
        .clk(clk), .IRWrite(IRWrite), .valid_in(ifid_valid), .in_ins(in_ins), .out_ins(out_ins)
    );

    RF U_RF(
        .RR1(rs1), .RR2(rs2), .WR(WR), .WD(WD),
        .RFWrite(RFWrite), .clk(clk), .RD1(RD1), .RD2(RD2)
    );

    MUX_3to1 U_MUX_3to1(
        .X(rd), .Y(5'd0), .Z(5'd31), .control(RegSel), .out(WR_d)
    );

    MUX_3to1_LMD U_MUX_3to1_LMD(
        .X(ALU_result_r), .Y(DR_out), .Z(memwb_PCA4), .control(WDSel), .out(WD)
    );

    Flopr U_A(
        .clk(clk),
        .rst(rst),
        .in_data(RD1_id),
        .PipeFlush(stall || pc_redirect),
        .A_PC_in(ifid_PC),
        .A_PCA4_in(ifid_PCA4),
        .A_pred_target_in(ifid_pred_target),
        .A_rs1_in(rs1),
        .A_rd_in(rd),
        .A_valid_in(ifid_valid),
        .A_RFWrite_in(ifid_valid ? RFWrite_d : 1'b0),
        .A_DMCtrl_in(ifid_valid ? DMCtrl_d : `DMCtrl_RD),
        .A_ExtSel_in(ifid_valid ? ExtSel_d : `ExtSel_ZERO),
        .A_ALUSrcA_in(ifid_valid ? ALUSrcA_d : `ALUSrcA_A),
        .A_pred_taken_in(ifid_valid ? ifid_pred_taken : 1'b0),
        .A_pred_is_branch_in(ifid_valid ? ifid_pred_is_branch : 1'b0),
        .A_pred_is_jal_in(ifid_valid ? ifid_pred_is_jal : 1'b0),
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
        .A_pred_is_jal_out(idex_pred_is_jal)
    );

    EXT U_EXT(
        .imm_in(Imm12), .ExtSel(ExtSel), .imm_out(Imm32)
    );

    Flopr U_B(
        .clk(clk),
        .rst(rst),
        .in_data(RD2_id),
        .PipeFlush(stall || pc_redirect),
        .B_Imm32_in(Imm32),
        .B_Offset_in(Offset),
        .B_Offset20_in(Offset20),
        .B_opcode_in(opcode),
        .B_Funct7_in(Funct7),
        .B_Funct3_in(Funct3),
        .B_rs2_in(rs2),
        .B_WR_in(WR_d),
        .B_ALUSrcB_in(ifid_valid ? ALUSrcB_d : `ALUSrcB_B),
        .B_RegSel_in(ifid_valid ? RegSel_d : `RegSel_rd),
        .B_NPCOp_in(ifid_valid ? NPCOp_d : `NPC_PC),
        .B_WDSel_in(ifid_valid ? WDSel_d : `WDSel_FromALU),
        .B_ALUOp_in(ifid_valid ? ALUOp_d : `ALUOp_ADD),
        .out_data(RD2_r),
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
        .B_ALUOp_out(idex_ALUOp)
    );

    MUX_2to1_A U_MUX_2to1_A(
        .X(forward_a_ex), .Y(5'b0), .control(ALUSrcA), .out(A)
    );

    MUX_3to1_B U_MUX_3to1_B(
        .X(forward_b_ex), .Y(idex_Imm32), .Z(idex_Offset), .control(ALUSrcB), .out(B)
    );

    ALU U_ALU(
        .A(A), .B(B), .ALUOp(ALUOp), .zero(zero), .ALU_result(ALU_result)
    );

    Flopr U_ALUOut(
        .clk(clk),
        .rst(rst),
        .in_data(ALU_result),
        .PipeFlush(1'b0),
        .EX_PCA4_in(PCA4),
        .EX_store_data_in(forward_b_ex),
        .EX_WR_in(idex_WR),
        .EX_WDSel_in(idex_WDSel),
        .EX_valid_in(idex_valid),
        .EX_RFWrite_in(idex_RFWrite),
        .EX_DMCtrl_in(idex_DMCtrl),
        .out_data(exmem_ALU_result),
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
        .PipeAddr(exmem_ALU_result[11:2]),
        .PipeWD(exmem_store_data),
        .PipeValid(exmem_valid),
        .PipeRFWrite(exmem_RFWrite),
        .PipeWR(exmem_WR),
        .PipeWDSel(exmem_WDSel),
        .PipePCA4(exmem_PCA4),
        .PipeALUResult(exmem_ALU_result),
        .memwb_valid(memwb_valid),
        .memwb_RFWrite(memwb_RFWrite),
        .memwb_WR(memwb_WR),
        .memwb_WDSel(memwb_WDSel),
        .memwb_PCA4(memwb_PCA4),
        .memwb_ALU_result(memwb_ALU_result)
    );

endmodule
