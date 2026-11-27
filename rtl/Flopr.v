`include "ctrl_signal_def.v"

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
