`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module riscv(
    input clk,
    input rst
);

    localparam [31:0] PIPELINE_NOP = 32'h0000_0013;
    localparam integer BP_ENTRIES = 16;
    localparam [1:0] BP_WEAK_NT = 2'b01;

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
    wire [31:0] ALU_result_compat;
    wire [31:0] RD, DR_out;
    wire [4:0] WR;
    wire [4:0] WR_d;

    reg [31:0] im_PC, im_PCA4;
    reg im_valid;

    reg [31:0] ifid_PC, ifid_PCA4;
    wire [31:0] ifid_ins;
    reg ifid_valid;
    reg ifid_pred_taken, ifid_pred_is_branch, ifid_pred_is_jal;
    reg [31:0] ifid_pred_target;

    reg [31:0] idex_PC, idex_PCA4, idex_RD1, idex_RD2, idex_Imm32;
    reg [11:0] idex_Offset;
    reg [20:1] idex_Offset20;
    reg [6:0] idex_opcode, idex_Funct7;
    reg [2:0] idex_Funct3;
    reg [4:0] idex_rs1, idex_rs2, idex_rd, idex_WR;
    reg idex_valid, idex_RFWrite, idex_DMCtrl, idex_ExtSel, idex_ALUSrcA;
    reg idex_pred_taken, idex_pred_is_branch, idex_pred_is_jal;
    reg [31:0] idex_pred_target;
    reg [1:0] idex_ALUSrcB, idex_RegSel, idex_NPCOp, idex_WDSel;
    reg [3:0] idex_ALUOp;

    reg [31:0] exmem_PC, exmem_PCA4, exmem_ALU_result, exmem_store_data;
    reg [4:0] exmem_WR;
    reg [1:0] exmem_WDSel;
    reg exmem_valid, exmem_RFWrite, exmem_DMCtrl;

    reg [31:0] memwb_PCA4, memwb_ALU_result;
    reg [4:0] memwb_WR;
    reg [1:0] memwb_WDSel;
    reg memwb_valid, memwb_RFWrite;

    reg [1:0] bht [0:BP_ENTRIES-1];
    reg btb_valid [0:BP_ENTRIES-1];
    reg btb_is_jal [0:BP_ENTRIES-1];
    reg [25:0] btb_tag [0:BP_ENTRIES-1];
    reg [31:0] btb_target [0:BP_ENTRIES-1];
    integer bp_i;

    wire [31:0] fetch_pc_plus4;
    wire [31:0] next_pc_if, next_pc;
    wire [31:0] RD1_id, RD2_id;
    wire [31:0] decode_ins;
    wire [31:0] exmem_forward_value;
    wire [31:0] forward_a_ex, forward_b_ex;
    wire [31:0] npc_pc_src, npc_rs_src;
    wire [31:0] actual_target_ex, redirect_target;
    wire load_use_stall, load_ctrl_stall, stall;
    wire is_branch_ex, is_jal_ex, is_jalr_ex, branch_taken, pc_redirect;
    wire branch_mispredict, jal_mispredict;
    wire id_uses_rs1, id_uses_rs2, id_is_ctrl_flow;
    wire [3:0] bp_index_if, bp_index_ex;
    wire [25:0] bp_tag_if, bp_tag_ex;
    wire bp_hit_if;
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
    assign bp_index_if = PC[5:2];
    assign bp_tag_if = PC[31:6];
    assign bp_index_ex = idex_PC[5:2];
    assign bp_tag_ex = idex_PC[31:6];
    assign bp_hit_if = btb_valid[bp_index_if] && (btb_tag[bp_index_if] == bp_tag_if);
    assign pred_is_jal_if = bp_hit_if && btb_is_jal[bp_index_if];
    assign pred_is_branch_if = bp_hit_if && !btb_is_jal[bp_index_if];
    assign pred_taken_if = bp_hit_if && (btb_is_jal[bp_index_if] || bht[bp_index_if][1]);
    assign pred_target_if = bp_hit_if ? btb_target[bp_index_if] : 32'b0;
    assign next_pc_if = pred_taken_if ? pred_target_if : fetch_pc_plus4;
    assign decode_ins = ifid_valid ? in_ins : PIPELINE_NOP;
    assign ifid_ins = decode_ins;

    assign RFWrite = memwb_valid && memwb_RFWrite;
    assign DMCtrl = exmem_valid && exmem_DMCtrl;
    assign PCWrite = !stall;
    assign IRWrite = !stall;
    assign InsMemRW = 1'b1;
    assign ExtSel = ExtSel_d;
    assign ALUSrcA = idex_ALUSrcA;
    assign ALUSrcB = idex_ALUSrcB;
    assign RegSel = RegSel_d;
    assign NPCOp = pc_redirect ? idex_NPCOp :
                   (pred_taken_if ? (pred_is_jal_if ? `NPC_Offset20 : `NPC_Offset12) : `NPC_PC);
    assign WDSel = memwb_WDSel;
    assign ALUOp = idex_ALUOp;

    assign WR = memwb_WR;
    assign DR_out = RD;
    assign RD1_r = idex_RD1;
    assign RD2_r = idex_RD2;
    assign ALU_result_r = memwb_ALU_result;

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

    // Keep load data off the same-cycle control-flow path by holding
    // dependent beq/bne/jalr in ID one extra cycle when the load is in EX/MEM.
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
                             (branch_mispredict ? (branch_taken ? actual_target_ex : idex_PCA4) :
                              (jal_mispredict ? actual_target_ex : next_pc_if));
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

    ControlUnit U_ControlUnit(
        .clk(clk), .rst(rst), .zero(zero), .opcode(opcode), .Funct7(Funct7), .Funct3(Funct3),
        .PCWrite(PCWrite_d), .InsMemRW(InsMemRW_d), .IRWrite(IRWrite_d), .RFWrite(RFWrite_d),
        .DMCtrl(DMCtrl_d), .ExtSel(ExtSel_d), .ALUSrcA(ALUSrcA_d), .ALUSrcB(ALUSrcB_d),
        .RegSel(RegSel_d), .NPCOp(NPCOp_d), .WDSel(WDSel_d), .ALUOp(ALUOp_d)
    );

    PC U_PC(
        .clk(clk), .rst(rst), .PCWrite(PCWrite), .NPC(next_pc), .PC(PC)
    );

    NPC U_NPC(
        .NPCOp(resolve_NPCOp), .Offset12(idex_Offset), .Offset20(idex_Offset20), .ImmJalr(idex_Imm32),
        .PC(npc_pc_src), .rs(npc_rs_src), .PCA4(PCA4), .NPC(actual_target_ex)
    );

    IM U_IM(
        .clk(clk), .InsMemRW(InsMemRW), .FetchEn(!stall), .addr(PC[11:2]), .Ins(in_ins)
    );

    IR U_IR(
        .clk(clk), .IRWrite(IRWrite), .in_ins(decode_ins), .out_ins(out_ins)
    );

    RF U_RF(
        .RR1(rs1), .RR2(rs2), .WR(WR), .WD(WD),
        .RFWrite(RFWrite), .clk(clk), .RD1(RD1), .RD2(RD2)
    );

    MUX_3to1 U_MUX_3to1(
        .X(rd), .Y(5'd0), .Z(5'd31), .control(RegSel), .out(WR_d)
    );

    MUX_3to1_LMD U_MUX_3to1_LMD(
        .X(ALU_result_r), .Y(DR_out), .Z(memwb_PCA4[31:2]), .control(WDSel), .out(WD)
    );

    EXT U_EXT(
        .imm_in(Imm12), .ExtSel(ExtSel), .imm_out(Imm32)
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
        .clk(clk), .rst(rst), .in_data(ALU_result), .out_data(ALU_result_compat)
    );

    DM U_DM(
        .Addr(exmem_ALU_result[11:2]), .WD(exmem_store_data), .clk(clk), .DMCtrl(DMCtrl), .RD(RD)
    );

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            im_PC <= 32'b0;
            im_PCA4 <= 32'b0;
            im_valid <= 1'b0;
        end
        else if (pc_redirect) begin
            im_PC <= 32'b0;
            im_PCA4 <= 32'b0;
            im_valid <= 1'b0;
        end
        else if (!stall) begin
            im_PC <= PC;
            im_PCA4 <= fetch_pc_plus4;
            im_valid <= 1'b1;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ifid_PC <= 32'b0;
            ifid_PCA4 <= 32'b0;
            ifid_valid <= 1'b0;
            ifid_pred_taken <= 1'b0;
            ifid_pred_is_branch <= 1'b0;
            ifid_pred_is_jal <= 1'b0;
            ifid_pred_target <= 32'b0;
        end
        else if (pc_redirect) begin
            ifid_PC <= 32'b0;
            ifid_PCA4 <= 32'b0;
            ifid_valid <= 1'b0;
            ifid_pred_taken <= 1'b0;
            ifid_pred_is_branch <= 1'b0;
            ifid_pred_is_jal <= 1'b0;
            ifid_pred_target <= 32'b0;
        end
        else if (!stall) begin
            ifid_PC <= PC;
            ifid_PCA4 <= fetch_pc_plus4;
            ifid_valid <= 1'b1;
            ifid_pred_taken <= pred_taken_if;
            ifid_pred_is_branch <= pred_is_branch_if;
            ifid_pred_is_jal <= pred_is_jal_if;
            ifid_pred_target <= pred_target_if;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            idex_PC <= 32'b0;
            idex_PCA4 <= 32'b0;
            idex_RD1 <= 32'b0;
            idex_RD2 <= 32'b0;
            idex_Imm32 <= 32'b0;
            idex_Offset <= 12'b0;
            idex_Offset20 <= 20'b0;
            idex_opcode <= 7'b0;
            idex_Funct7 <= 7'b0;
            idex_Funct3 <= 3'b0;
            idex_rs1 <= 5'b0;
            idex_rs2 <= 5'b0;
            idex_rd <= 5'b0;
            idex_WR <= 5'b0;
            idex_valid <= 1'b0;
            idex_RFWrite <= 1'b0;
            idex_DMCtrl <= `DMCtrl_RD;
            idex_ExtSel <= `ExtSel_ZERO;
            idex_ALUSrcA <= `ALUSrcA_A;
            idex_pred_taken <= 1'b0;
            idex_pred_is_branch <= 1'b0;
            idex_pred_is_jal <= 1'b0;
            idex_pred_target <= 32'b0;
            idex_ALUSrcB <= `ALUSrcB_B;
            idex_RegSel <= `RegSel_rd;
            idex_NPCOp <= `NPC_PC;
            idex_WDSel <= `WDSel_FromALU;
            idex_ALUOp <= `ALUOp_ADD;
        end
        else if (pc_redirect || stall) begin
            idex_PC <= 32'b0;
            idex_PCA4 <= 32'b0;
            idex_RD1 <= 32'b0;
            idex_RD2 <= 32'b0;
            idex_Imm32 <= 32'b0;
            idex_Offset <= 12'b0;
            idex_Offset20 <= 20'b0;
            idex_opcode <= 7'b0;
            idex_Funct7 <= 7'b0;
            idex_Funct3 <= 3'b0;
            idex_rs1 <= 5'b0;
            idex_rs2 <= 5'b0;
            idex_rd <= 5'b0;
            idex_WR <= 5'b0;
            idex_valid <= 1'b0;
            idex_RFWrite <= 1'b0;
            idex_DMCtrl <= `DMCtrl_RD;
            idex_ExtSel <= `ExtSel_ZERO;
            idex_ALUSrcA <= `ALUSrcA_A;
            idex_pred_taken <= 1'b0;
            idex_pred_is_branch <= 1'b0;
            idex_pred_is_jal <= 1'b0;
            idex_pred_target <= 32'b0;
            idex_ALUSrcB <= `ALUSrcB_B;
            idex_RegSel <= `RegSel_rd;
            idex_NPCOp <= `NPC_PC;
            idex_WDSel <= `WDSel_FromALU;
            idex_ALUOp <= `ALUOp_ADD;
        end
        else begin
            idex_PC <= ifid_PC;
            idex_PCA4 <= ifid_PCA4;
            idex_RD1 <= RD1_id;
            idex_RD2 <= RD2_id;
            idex_Imm32 <= Imm32;
            idex_Offset <= Offset;
            idex_Offset20 <= Offset20;
            idex_opcode <= opcode;
            idex_Funct7 <= Funct7;
            idex_Funct3 <= Funct3;
            idex_rs1 <= rs1;
            idex_rs2 <= rs2;
            idex_rd <= rd;
            idex_WR <= WR_d;
            idex_valid <= ifid_valid;
            idex_RFWrite <= ifid_valid ? RFWrite_d : 1'b0;
            idex_DMCtrl <= ifid_valid ? DMCtrl_d : `DMCtrl_RD;
            idex_ExtSel <= ifid_valid ? ExtSel_d : `ExtSel_ZERO;
            idex_ALUSrcA <= ifid_valid ? ALUSrcA_d : `ALUSrcA_A;
            idex_pred_taken <= ifid_valid ? ifid_pred_taken : 1'b0;
            idex_pred_is_branch <= ifid_valid ? ifid_pred_is_branch : 1'b0;
            idex_pred_is_jal <= ifid_valid ? ifid_pred_is_jal : 1'b0;
            idex_pred_target <= ifid_valid ? ifid_pred_target : 32'b0;
            idex_ALUSrcB <= ifid_valid ? ALUSrcB_d : `ALUSrcB_B;
            idex_RegSel <= ifid_valid ? RegSel_d : `RegSel_rd;
            idex_NPCOp <= ifid_valid ? NPCOp_d : `NPC_PC;
            idex_WDSel <= ifid_valid ? WDSel_d : `WDSel_FromALU;
            idex_ALUOp <= ifid_valid ? ALUOp_d : `ALUOp_ADD;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (bp_i = 0; bp_i < BP_ENTRIES; bp_i = bp_i + 1) begin
                bht[bp_i] <= BP_WEAK_NT;
                btb_valid[bp_i] <= 1'b0;
                btb_is_jal[bp_i] <= 1'b0;
                btb_tag[bp_i] <= 26'b0;
                btb_target[bp_i] <= 32'b0;
            end
        end
        else if (is_branch_ex) begin
            btb_valid[bp_index_ex] <= 1'b1;
            btb_is_jal[bp_index_ex] <= 1'b0;
            btb_tag[bp_index_ex] <= bp_tag_ex;
            btb_target[bp_index_ex] <= actual_target_ex;

            case (bht[bp_index_ex])
                2'b00: bht[bp_index_ex] <= branch_taken ? 2'b01 : 2'b00;
                2'b01: bht[bp_index_ex] <= branch_taken ? 2'b10 : 2'b00;
                2'b10: bht[bp_index_ex] <= branch_taken ? 2'b11 : 2'b01;
                default: bht[bp_index_ex] <= branch_taken ? 2'b11 : 2'b10;
            endcase
        end
        else if (is_jal_ex) begin
            btb_valid[bp_index_ex] <= 1'b1;
            btb_is_jal[bp_index_ex] <= 1'b1;
            btb_tag[bp_index_ex] <= bp_tag_ex;
            btb_target[bp_index_ex] <= actual_target_ex;
            bht[bp_index_ex] <= 2'b11;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            exmem_PC <= 32'b0;
            exmem_PCA4 <= 32'b0;
            exmem_ALU_result <= 32'b0;
            exmem_store_data <= 32'b0;
            exmem_WR <= 5'b0;
            exmem_WDSel <= `WDSel_FromALU;
            exmem_valid <= 1'b0;
            exmem_RFWrite <= 1'b0;
            exmem_DMCtrl <= `DMCtrl_RD;
        end
        else begin
            exmem_PC <= idex_PC;
            exmem_PCA4 <= idex_PCA4;
            exmem_ALU_result <= ALU_result;
            exmem_store_data <= forward_b_ex;
            exmem_WR <= idex_WR;
            exmem_WDSel <= idex_WDSel;
            exmem_valid <= idex_valid;
            exmem_RFWrite <= idex_valid ? idex_RFWrite : 1'b0;
            exmem_DMCtrl <= idex_valid ? idex_DMCtrl : `DMCtrl_RD;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            memwb_PCA4 <= 32'b0;
            memwb_ALU_result <= 32'b0;
            memwb_WR <= 5'b0;
            memwb_WDSel <= `WDSel_FromALU;
            memwb_valid <= 1'b0;
            memwb_RFWrite <= 1'b0;
        end
        else begin
            memwb_PCA4 <= exmem_PCA4;
            memwb_ALU_result <= exmem_ALU_result;
            memwb_WR <= exmem_WR;
            memwb_WDSel <= exmem_WDSel;
            memwb_valid <= exmem_valid;
            memwb_RFWrite <= exmem_valid ? exmem_RFWrite : 1'b0;
        end
    end

endmodule
