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
    input ifid_valid,
    input [4:0] rs1_curr,
    input [4:0] rs2_curr,
    input idex_valid,
    input idex_RFWrite_in,
    input idex_DMCtrl_in,
    input idex_ExtSel_in,
    input idex_ALUSrcA_in,
    input [1:0] idex_ALUSrcB_in,
    input [1:0] idex_RegSel_in,
    input [1:0] idex_NPCOp_in,
    input [1:0] idex_WDSel_in,
    input [3:0] idex_ALUOp_in,
    input [6:0] idex_opcode_in,
    input [2:0] idex_Funct3_in,
    input [4:0] idex_rs1_in,
    input [4:0] idex_rs2_in,
    input [4:0] idex_WR_in,
    input exmem_valid,
    input exmem_RFWrite_in,
    input exmem_DMCtrl_in,
    input [4:0] exmem_WR_in,
    input [1:0] exmem_WDSel_in,
    input memwb_valid,
    input memwb_RFWrite_in,
    input [4:0] memwb_WR_in,
    input [1:0] memwb_WDSel_in,
    input PipeRedirect,
    output reg Dec_RFWrite,
    output reg Dec_DMCtrl,
    output reg Dec_ExtSel,
    output reg Dec_ALUSrcA,
    output reg [1:0] Dec_ALUSrcB,
    output reg [1:0] Dec_RegSel,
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
    output reg [1:0] ForwardSelA,
    output reg [1:0] ForwardSelB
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
    reg load_ctrl_stall;
    reg stall;

    always @(*) begin
        d_RFWrite = 1'b0;
        d_DMCtrl = `DMCtrl_RD;
        d_ExtSel = `ExtSel_ZERO;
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
                        d_ExtSel = `ExtSel_ZERO;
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

        load_ctrl_stall = ifid_valid &&
                          id_is_ctrl_flow &&
                          exmem_valid &&
                          exmem_RFWrite_in &&
                          (exmem_WDSel_in == `WDSel_FromMEM) &&
                          (exmem_WR_in != 5'b0) &&
                          (((opcode == `INSTR_BTYPE_OP) &&
                            ((rs1_curr == exmem_WR_in) || (rs2_curr == exmem_WR_in))) ||
                           ((opcode == `INSTR_JALR_OP) &&
                            (rs1_curr == exmem_WR_in)));

        stall = (load_use_stall || load_ctrl_stall) && !PipeRedirect;

        PCWrite = !stall;
        InsMemRW = 1'b1;
        IRWrite = !stall;
        Dec_RFWrite = d_RFWrite;
        Dec_DMCtrl = d_DMCtrl;
        Dec_ExtSel = d_ExtSel;
        Dec_ALUSrcA = d_ALUSrcA;
        Dec_ALUSrcB = d_ALUSrcB;
        Dec_RegSel = d_RegSel;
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

        ForwardSelA = 2'b00;
        if (exmem_valid && exmem_RFWrite_in && (exmem_WR_in != 5'b0) &&
            (exmem_WR_in == idex_rs1_in) && (exmem_WDSel_in != `WDSel_FromMEM)) begin
            ForwardSelA = 2'b10;
        end
        else if (memwb_valid && memwb_RFWrite_in && (memwb_WR_in != 5'b0) &&
                 (memwb_WR_in == idex_rs1_in)) begin
            ForwardSelA = 2'b01;
        end

        ForwardSelB = 2'b00;
        if (exmem_valid && exmem_RFWrite_in && (exmem_WR_in != 5'b0) &&
            (exmem_WR_in == idex_rs2_in) && (exmem_WDSel_in != `WDSel_FromMEM)) begin
            ForwardSelB = 2'b10;
        end
        else if (memwb_valid && memwb_RFWrite_in && (memwb_WR_in != 5'b0) &&
                 (memwb_WR_in == idex_rs2_in)) begin
            ForwardSelB = 2'b01;
        end
    end

endmodule
