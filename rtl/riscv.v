`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module riscv(
    input clk,
    input rst
);

    wire PCWrite_ctl, InsMemRW_ctl, IRWrite_ctl, RFWrite_ctl, DMCtrl_ctl, ExtSel_ctl, zero, ALUSrcA_ctl;
    wire [1:0] ALUSrcB_ctl, NPCOp_ctl, WDSel_ctl, RegSel_ctl;
    wire [3:0] ALUOp_ctl;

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
    wire [31:0] rd1_id, rd2_id;
    wire [31:0] WD, A, B;
    wire [31:0] ALU_result, ALU_result_r;
    wire [31:0] RD, DR_out;
    wire [4:0] WR;

    wire if_id_valid;
    wire [31:0] if_id_pc;
    wire [31:0] if_id_pc4;

    wire id_ex_valid;
    wire [31:0] id_ex_pc;
    wire [31:0] id_ex_pc4;
    wire [31:0] id_ex_rd1;
    wire [31:0] id_ex_rd2;
    wire [31:0] id_ex_imm32;
    wire [11:0] id_ex_offset12;
    wire [20:1] id_ex_offset20;
    wire [6:0] id_ex_opcode;
    wire [2:0] id_ex_funct3;
    wire [4:0] id_ex_rs1;
    wire [4:0] id_ex_rs2;
    wire [4:0] id_ex_rd;
    wire id_ex_rfwrite;
    wire id_ex_dmctrl;
    wire id_ex_alusrca;
    wire [1:0] id_ex_alusrcb;
    wire [1:0] id_ex_regsel;
    wire [1:0] id_ex_npcop;
    wire [1:0] id_ex_wdsel;
    wire [3:0] id_ex_aluop;

    wire ex_mem_valid;
    wire [31:0] ex_mem_pc4;
    wire [31:0] ex_mem_alu_result;
    wire [31:0] ex_mem_store_data;
    wire [6:0] ex_mem_opcode;
    wire [4:0] ex_mem_rd;
    wire ex_mem_rfwrite;
    wire ex_mem_dmctrl;
    wire [1:0] ex_mem_regsel;
    wire [1:0] ex_mem_wdsel;

    wire mem_wb_valid;
    wire [31:0] mem_wb_pc4;
    wire [31:0] mem_wb_alu_result;
    wire [31:0] mem_wb_mem_data;
    wire [4:0] mem_wb_rd;
    wire mem_wb_rfwrite;
    wire [1:0] mem_wb_regsel;
    wire [1:0] mem_wb_wdsel;

    wire stall;
    wire flush_ifid;
    wire flush_idex;
    wire redirect_ex;
    wire branch_taken_ex;
    wire jump_taken_ex;
    wire id_use_rs1;
    wire id_use_rs2;
    wire mem_can_forward;
    wire wb_can_forward;
    wire [1:0] forward_a_sel;
    wire [1:0] forward_b_sel;
    wire [31:0] mem_forward_data;
    wire [31:0] wb_forward_data;
    wire [31:0] forward_rs1_ex;
    wire [31:0] forward_rs2_ex;
    wire [31:0] store_data_ex;
    wire [1:0] npc_op_actual;
    wire [31:0] npc_base_pc;
    wire [31:0] npc_rs_actual;
    wire pc_write_actual;
    wire ir_write_actual;
    wire rf_write_actual;
    wire dm_write_actual;

    assign opcode = out_ins[6:0];
    assign Funct3 = out_ins[14:12];
    assign Funct7 = out_ins[31:25];
    assign rs1 = out_ins[19:15];
    assign rs2 = out_ins[24:20];
    assign rd = out_ins[11:7];
    assign Imm12 = out_ins[31:20];

    assign Offset20 = {out_ins[31], out_ins[19:12], out_ins[20], out_ins[30:21]};
    assign Offset = (opcode == `INSTR_BTYPE_OP) ? {out_ins[31], out_ins[7], out_ins[30:25], out_ins[11:8]} :
                    (opcode == `INSTR_SW_OP)    ? {out_ins[31:25], out_ins[11:7]} :
                                                  Imm12;

    assign id_use_rs1 = (opcode == `INSTR_RTYPE_OP) ||
                        (opcode == `INSTR_ITYPE_OP) ||
                        (opcode == `INSTR_LW_OP) ||
                        (opcode == `INSTR_SW_OP) ||
                        (opcode == `INSTR_BTYPE_OP) ||
                        (opcode == `INSTR_JALR_OP);
    assign id_use_rs2 = (opcode == `INSTR_RTYPE_OP) ||
                        (opcode == `INSTR_SW_OP) ||
                        (opcode == `INSTR_BTYPE_OP);

    assign rd1_id = (rf_write_actual && (WR != 5'b0) && (WR == rs1)) ? WD : RD1;
    assign rd2_id = (rf_write_actual && (WR != 5'b0) && (WR == rs2)) ? WD : RD2;

    assign flush_ifid = redirect_ex;
    assign flush_idex = stall | redirect_ex;
    assign pc_write_actual = ~stall;
    assign ir_write_actual = ~stall;
    assign rf_write_actual = mem_wb_valid && mem_wb_rfwrite;
    assign dm_write_actual = ex_mem_valid && ex_mem_dmctrl;

    assign mem_can_forward = ex_mem_valid && ex_mem_rfwrite && (ex_mem_rd != 5'b0) &&
                             (ex_mem_wdsel != `WDSel_FromMEM);
    assign wb_can_forward = mem_wb_valid && mem_wb_rfwrite && (mem_wb_rd != 5'b0);

    assign mem_forward_data = (ex_mem_wdsel == `WDSel_FromPC) ? ex_mem_pc4 : ex_mem_alu_result;
    assign wb_forward_data = (mem_wb_wdsel == `WDSel_FromMEM) ? mem_wb_mem_data :
                             (mem_wb_wdsel == `WDSel_FromPC)  ? mem_wb_pc4 :
                                                                  mem_wb_alu_result;

    assign forward_rs1_ex = (forward_a_sel == 2'b01) ? mem_forward_data :
                            (forward_a_sel == 2'b10) ? wb_forward_data :
                                                       id_ex_rd1;
    assign forward_rs2_ex = (forward_b_sel == 2'b01) ? mem_forward_data :
                            (forward_b_sel == 2'b10) ? wb_forward_data :
                                                       id_ex_rd2;

    assign RD1_r = id_ex_rd1;
    assign RD2_r = id_ex_rd2;
    assign store_data_ex = forward_rs2_ex;

    assign branch_taken_ex = id_ex_valid && (id_ex_opcode == `INSTR_BTYPE_OP) &&
                             (((id_ex_funct3 == `INSTR_BEQ_FUNCT) && zero) ||
                              ((id_ex_funct3 == `INSTR_BNE_FUNCT) && !zero));
    assign jump_taken_ex = id_ex_valid &&
                           ((id_ex_opcode == `INSTR_JAL_OP) || (id_ex_opcode == `INSTR_JALR_OP));
    assign redirect_ex = branch_taken_ex || jump_taken_ex;

    assign npc_op_actual = redirect_ex ? id_ex_npcop : `NPC_PC;
    assign npc_base_pc = redirect_ex ? id_ex_pc : PC;
    assign npc_rs_actual = forward_rs1_ex;

    ControlUnit U_ControlUnit(
        .clk(clk), .rst(rst), .zero(zero), .opcode(opcode), .Funct7(Funct7), .Funct3(Funct3),
        .PCWrite(PCWrite_ctl), .InsMemRW(InsMemRW_ctl), .IRWrite(IRWrite_ctl), .RFWrite(RFWrite_ctl),
        .DMCtrl(DMCtrl_ctl), .ExtSel(ExtSel_ctl), .ALUSrcA(ALUSrcA_ctl), .ALUSrcB(ALUSrcB_ctl),
        .RegSel(RegSel_ctl), .NPCOp(NPCOp_ctl), .WDSel(WDSel_ctl), .ALUOp(ALUOp_ctl)
    );

    HazardUnit U_HazardUnit(
        .ex_valid(id_ex_valid),
        .ex_is_load(id_ex_opcode == `INSTR_LW_OP),
        .ex_rd(id_ex_rd),
        .id_rs1(rs1),
        .id_rs2(rs2),
        .id_use_rs1(id_use_rs1),
        .id_use_rs2(id_use_rs2),
        .stall(stall)
    );

    ForwardUnit U_ForwardUnit(
        .ex_rs1(id_ex_rs1),
        .ex_rs2(id_ex_rs2),
        .mem_can_forward(mem_can_forward),
        .mem_rd(ex_mem_rd),
        .wb_can_forward(wb_can_forward),
        .wb_rd(mem_wb_rd),
        .forward_a(forward_a_sel),
        .forward_b(forward_b_sel)
    );

    PC U_PC(
        .clk(clk), .rst(rst), .PCWrite(pc_write_actual), .NPC(NPC), .PC(PC)
    );

    NPC U_NPC(
        .NPCOp(npc_op_actual), .Offset12(id_ex_offset12), .Offset20(id_ex_offset20),
        .PC(npc_base_pc), .rs(npc_rs_actual), .PCA4(PCA4), .NPC(NPC)
    );

    IM U_IM(
        .InsMemRW(1'b1), .addr(PC[11:2]), .Ins(in_ins)
    );

    IR U_IR(
        .clk(clk), .rst(rst), .IRWrite(ir_write_actual), .flush(flush_ifid), .in_ins(in_ins), .out_ins(out_ins)
    );

    IF_ID U_IF_ID(
        .clk(clk),
        .rst(rst),
        .stall(stall),
        .flush(flush_ifid),
        .valid_in(1'b1),
        .pc_in(PC),
        .pc4_in(PC + 32'd4),
        .valid_out(if_id_valid),
        .pc_out(if_id_pc),
        .pc4_out(if_id_pc4)
    );

    RF U_RF(
        .RR1(rs1), .RR2(rs2), .WR(WR), .WD(WD),
        .RFWrite(rf_write_actual), .clk(clk), .RD1(RD1), .RD2(RD2)
    );

    EXT U_EXT(
        .imm_in(Imm12), .ExtSel(ExtSel_ctl), .imm_out(Imm32)
    );

    ID_EX U_ID_EX(
        .clk(clk),
        .rst(rst),
        .flush(flush_idex),
        .valid_in(if_id_valid),
        .pc_in(if_id_pc),
        .pc4_in(if_id_pc4),
        .rd1_in(rd1_id),
        .rd2_in(rd2_id),
        .imm32_in(Imm32),
        .offset12_in(Offset),
        .offset20_in(Offset20),
        .opcode_in(opcode),
        .funct3_in(Funct3),
        .rs1_in(rs1),
        .rs2_in(rs2),
        .rd_in(rd),
        .rfwrite_in(RFWrite_ctl),
        .dmctrl_in(DMCtrl_ctl),
        .alusrca_in(ALUSrcA_ctl),
        .alusrcb_in(ALUSrcB_ctl),
        .regsel_in(RegSel_ctl),
        .npcop_in(NPCOp_ctl),
        .wdsel_in(WDSel_ctl),
        .aluop_in(ALUOp_ctl),
        .valid_out(id_ex_valid),
        .pc_out(id_ex_pc),
        .pc4_out(id_ex_pc4),
        .rd1_out(id_ex_rd1),
        .rd2_out(id_ex_rd2),
        .imm32_out(id_ex_imm32),
        .offset12_out(id_ex_offset12),
        .offset20_out(id_ex_offset20),
        .opcode_out(id_ex_opcode),
        .funct3_out(id_ex_funct3),
        .rs1_out(id_ex_rs1),
        .rs2_out(id_ex_rs2),
        .rd_out(id_ex_rd),
        .rfwrite_out(id_ex_rfwrite),
        .dmctrl_out(id_ex_dmctrl),
        .alusrca_out(id_ex_alusrca),
        .alusrcb_out(id_ex_alusrcb),
        .regsel_out(id_ex_regsel),
        .npcop_out(id_ex_npcop),
        .wdsel_out(id_ex_wdsel),
        .aluop_out(id_ex_aluop)
    );

    MUX_2to1_A U_MUX_2to1_A(
        .X(forward_rs1_ex), .Y(32'h0), .control(id_ex_alusrca), .out(A)
    );

    MUX_3to1_B U_MUX_3to1_B(
        .X(forward_rs2_ex), .Y(id_ex_imm32), .Z(id_ex_offset12), .control(id_ex_alusrcb), .out(B)
    );

    ALU U_ALU(
        .A(A), .B(B), .ALUOp(id_ex_aluop), .zero(zero), .ALU_result(ALU_result)
    );

    Flopr U_ALUOut(.clk(clk), .rst(rst), .in_data(ALU_result), .out_data(ALU_result_r));

    EX_MEM U_EX_MEM(
        .clk(clk),
        .rst(rst),
        .valid_in(id_ex_valid),
        .pc4_in(id_ex_pc4),
        .alu_result_in(ALU_result),
        .store_data_in(store_data_ex),
        .opcode_in(id_ex_opcode),
        .rd_in(id_ex_rd),
        .rfwrite_in(id_ex_rfwrite),
        .dmctrl_in(id_ex_dmctrl),
        .regsel_in(id_ex_regsel),
        .wdsel_in(id_ex_wdsel),
        .valid_out(ex_mem_valid),
        .pc4_out(ex_mem_pc4),
        .alu_result_out(ex_mem_alu_result),
        .store_data_out(ex_mem_store_data),
        .opcode_out(ex_mem_opcode),
        .rd_out(ex_mem_rd),
        .rfwrite_out(ex_mem_rfwrite),
        .dmctrl_out(ex_mem_dmctrl),
        .regsel_out(ex_mem_regsel),
        .wdsel_out(ex_mem_wdsel)
    );

    DM U_DM(
        .Addr(ex_mem_alu_result[11:2]), .WD(ex_mem_store_data), .clk(clk), .DMCtrl(dm_write_actual), .RD(RD)
    );

    assign DR_out = RD;

    MEM_WB U_MEM_WB(
        .clk(clk),
        .rst(rst),
        .valid_in(ex_mem_valid),
        .pc4_in(ex_mem_pc4),
        .alu_result_in(ex_mem_alu_result),
        .mem_data_in(RD),
        .rd_in(ex_mem_rd),
        .rfwrite_in(ex_mem_rfwrite),
        .regsel_in(ex_mem_regsel),
        .wdsel_in(ex_mem_wdsel),
        .valid_out(mem_wb_valid),
        .pc4_out(mem_wb_pc4),
        .alu_result_out(mem_wb_alu_result),
        .mem_data_out(mem_wb_mem_data),
        .rd_out(mem_wb_rd),
        .rfwrite_out(mem_wb_rfwrite),
        .regsel_out(mem_wb_regsel),
        .wdsel_out(mem_wb_wdsel)
    );

    MUX_3to1 U_MUX_3to1(
        .X(mem_wb_rd), .Y(5'd0), .Z(5'd31), .control(mem_wb_regsel), .out(WR)
    );

    MUX_3to1_LMD U_MUX_3to1_LMD(
        .X(mem_wb_alu_result), .Y(mem_wb_mem_data), .Z(mem_wb_pc4), .control(mem_wb_wdsel), .out(WD)
    );

endmodule
