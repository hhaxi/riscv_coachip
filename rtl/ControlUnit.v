`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module ControlUnit(
    input rst,
    input clk,
    input zero,
    input [6:0] opcode,
    input [6:0] Funct7,
    input [2:0] Funct3,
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
    output reg [3:0] ALUOp
);

    always @(*) begin
        PCWrite  = 1'b1;
        InsMemRW = 1'b1;
        IRWrite  = 1'b1;
        RFWrite  = 1'b0;
        DMCtrl   = `DMCtrl_RD;
        ExtSel   = `ExtSel_ZERO;
        ALUSrcA  = `ALUSrcA_A;
        ALUSrcB  = `ALUSrcB_B;
        RegSel   = `RegSel_rd;
        NPCOp    = `NPC_PC;
        WDSel    = `WDSel_FromALU;
        ALUOp    = `ALUOp_ADD;

        case (opcode)
            `INSTR_RTYPE_OP: begin
                RFWrite = 1'b1;
                case ({Funct7, Funct3})
                    `INSTR_ADD_FUNCT: ALUOp = `ALUOp_ADD;
                    `INSTR_SUB_FUNCT: ALUOp = `ALUOp_SUB;
                    `INSTR_AND_FUNCT: ALUOp = `ALUOp_AND;
                    `INSTR_OR_FUNCT:  ALUOp = `ALUOp_OR;
                    `INSTR_XOR_FUNCT: ALUOp = `ALUOp_XOR;
                    `INSTR_SLL_FUNCT: ALUOp = `ALUOp_SLL;
                    `INSTR_SRL_FUNCT: ALUOp = `ALUOp_SRL;
                    `INSTR_SRA_FUNCT: ALUOp = `ALUOp_SRA;
                    default: begin
                        RFWrite = 1'b0;
                        ALUOp   = `ALUOp_ADD;
                    end
                endcase
            end
            `INSTR_ITYPE_OP: begin
                ALUSrcB = `ALUSrcB_Imm;
                case (Funct3)
                    `INSTR_ADDI_FUNCT: begin
                        RFWrite = 1'b1;
                        ExtSel  = `ExtSel_SIGNED;
                        ALUOp   = `ALUOp_ADD;
                    end
                    `INSTR_ORI_FUNCT: begin
                        RFWrite = 1'b1;
                        ExtSel  = `ExtSel_ZERO;
                        ALUOp   = `ALUOp_OR;
                    end
                    default: begin
                        RFWrite = 1'b0;
                    end
                endcase
            end
            `INSTR_LW_OP: begin
                RFWrite = 1'b1;
                ExtSel  = `ExtSel_SIGNED;
                ALUSrcB = `ALUSrcB_Imm;
                WDSel   = `WDSel_FromMEM;
                ALUOp   = `ALUOp_ADD;
            end
            `INSTR_SW_OP: begin
                DMCtrl  = `DMCtrl_WR;
                ALUSrcB = `ALUSrcB_Offset;
                ALUOp   = `ALUOp_ADD;
            end
            `INSTR_BTYPE_OP: begin
                NPCOp = `NPC_Offset12;
                ALUOp = `ALUOp_BR;
            end
            `INSTR_JAL_OP: begin
                RFWrite = 1'b1;
                NPCOp   = `NPC_Offset20;
                WDSel   = `WDSel_FromPC;
            end
            `INSTR_JALR_OP: begin
                if (Funct3 == 3'b000) begin
                    RFWrite = 1'b1;
                    ExtSel  = `ExtSel_SIGNED;
                    ALUSrcB = `ALUSrcB_Imm;
                    NPCOp   = `NPC_rs;
                    WDSel   = `WDSel_FromPC;
                end
            end
            default: begin
            end
        endcase
    end

endmodule
