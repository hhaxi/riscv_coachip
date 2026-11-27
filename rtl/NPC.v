`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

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

