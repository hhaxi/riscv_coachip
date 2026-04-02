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
    output reg [3:0] ALUOp,
    output reg MemAccess,
    output reg IllegalInstr
);

    parameter FETCH     = 3'd0;
    parameter DECODE    = 3'd1;
    parameter EXECUTE   = 3'd2;
    parameter MEMORY    = 3'd3;
    parameter WRITEBACK = 3'd4;
    parameter BRANCH    = 3'd5;
    parameter JUMP      = 3'd6;

    reg [2:0] state;
    reg [2:0] next_state;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= FETCH;
        end
        else begin
            state <= next_state;
        end
    end

    always @(*) begin
        case (state)
            FETCH: next_state = DECODE;
            DECODE: begin
                case (opcode)
                    `INSTR_RTYPE_OP: next_state = EXECUTE;
                    `INSTR_ITYPE_OP: next_state = EXECUTE;
                    `INSTR_LW_OP:    next_state = EXECUTE;
                    `INSTR_SW_OP:    next_state = EXECUTE;
                    `INSTR_BTYPE_OP: next_state = BRANCH;
                    `INSTR_JAL_OP:   next_state = JUMP;
                    `INSTR_JALR_OP:  next_state = JUMP;
                    default:         next_state = FETCH;
                endcase
            end
            EXECUTE: begin
                case (opcode)
                    `INSTR_RTYPE_OP: next_state = WRITEBACK;
                    `INSTR_ITYPE_OP: next_state = WRITEBACK;
                    `INSTR_LW_OP:    next_state = MEMORY;
                    `INSTR_SW_OP:    next_state = MEMORY;
                    default:         next_state = FETCH;
                endcase
            end
            MEMORY: begin
                case (opcode)
                    `INSTR_LW_OP:    next_state = WRITEBACK;
                    `INSTR_SW_OP:    next_state = FETCH;
                    default:         next_state = FETCH;
                endcase
            end
            WRITEBACK: next_state = FETCH;
            BRANCH:    next_state = FETCH;
            JUMP:      next_state = FETCH;
            default:   next_state = FETCH;
        endcase
    end

    always @(*) begin
        PCWrite  = 1'b0;
        InsMemRW = 1'b0;
        IRWrite  = 1'b0;
        RFWrite  = 1'b0;
        DMCtrl   = `DMCtrl_RD;
        ExtSel   = `ExtSel_ZERO;
        ALUSrcA  = `ALUSrcA_A;
        ALUSrcB  = `ALUSrcB_B;
        RegSel   = `RegSel_rd;
        NPCOp    = `NPC_PC;
        WDSel    = `WDSel_FromALU;
        ALUOp    = `ALUOp_ADD;
        MemAccess = 1'b0;
        IllegalInstr = 1'b0;

        case (state)
            FETCH: begin
                InsMemRW = 1'b1;
                IRWrite  = 1'b1;
            end
            DECODE: begin
                case (opcode)
                    `INSTR_RTYPE_OP,
                    `INSTR_ITYPE_OP,
                    `INSTR_LW_OP,
                    `INSTR_SW_OP,
                    `INSTR_BTYPE_OP,
                    `INSTR_JAL_OP,
                    `INSTR_JALR_OP: begin
                    end
                    default: begin
                        IllegalInstr = 1'b1;
                    end
                endcase
            end
            EXECUTE: begin
                case (opcode)
                    `INSTR_RTYPE_OP: begin
                        ALUSrcB = `ALUSrcB_B;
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
                                ALUOp = `ALUOp_ADD;
                                IllegalInstr = 1'b1;
                            end
                        endcase
                    end
                    `INSTR_ITYPE_OP: begin
                        ALUSrcB = `ALUSrcB_Imm;
                        ExtSel  = `ExtSel_SIGNED;
                        case (Funct3)
                            `INSTR_ADDI_FUNCT: ALUOp = `ALUOp_ADD;
                            `INSTR_ORI_FUNCT:  ALUOp = `ALUOp_OR;
                            default: begin
                                ALUOp = `ALUOp_ADD;
                                IllegalInstr = 1'b1;
                            end
                        endcase
                    end
                    `INSTR_LW_OP: begin
                        if (Funct3 == 3'b010) begin
                            ALUSrcB = `ALUSrcB_Imm;
                            ExtSel  = `ExtSel_SIGNED;
                            ALUOp   = `ALUOp_ADD;
                        end
                        else begin
                            IllegalInstr = 1'b1;
                        end
                    end
                    `INSTR_SW_OP: begin
                        if (Funct3 == 3'b010) begin
                            ALUSrcB = `ALUSrcB_Offset;
                            ALUOp   = `ALUOp_ADD;
                        end
                        else begin
                            IllegalInstr = 1'b1;
                        end
                    end
                    default: begin
                    end
                endcase
            end
            MEMORY: begin
                case (opcode)
                    `INSTR_LW_OP: begin
                        MemAccess = 1'b1;
                        DMCtrl = `DMCtrl_RD;
                    end
                    `INSTR_SW_OP: begin
                        MemAccess = 1'b1;
                        DMCtrl  = `DMCtrl_WR;
                        NPCOp   = `NPC_PC;
                        PCWrite = 1'b1;
                    end
                    default: begin
                    end
                endcase
            end
            WRITEBACK: begin
                case (opcode)
                    `INSTR_RTYPE_OP,
                    `INSTR_ITYPE_OP: begin
                        RegSel  = `RegSel_rd;
                        WDSel   = `WDSel_FromALU;
                        RFWrite = 1'b1;
                        NPCOp   = `NPC_PC;
                        PCWrite = 1'b1;
                    end
                    `INSTR_LW_OP: begin
                        RegSel  = `RegSel_rd;
                        WDSel   = `WDSel_FromMEM;
                        RFWrite = 1'b1;
                        NPCOp   = `NPC_PC;
                        PCWrite = 1'b1;
                    end
                    default: begin
                    end
                endcase
            end
            BRANCH: begin
                ALUOp   = `ALUOp_BR;
                PCWrite = 1'b1;
                case (Funct3)
                    `INSTR_BEQ_FUNCT: begin
                        if (zero) begin
                            NPCOp = `NPC_Offset12;
                        end
                        else begin
                            NPCOp = `NPC_PC;
                        end
                    end
                    `INSTR_BNE_FUNCT: begin
                        if (!zero) begin
                            NPCOp = `NPC_Offset12;
                        end
                        else begin
                            NPCOp = `NPC_PC;
                        end
                    end
                    default: begin
                        IllegalInstr = 1'b1;
                    end
                endcase
            end
            JUMP: begin
                RegSel  = `RegSel_rd;
                WDSel   = `WDSel_FromPC;
                RFWrite = 1'b1;
                PCWrite = 1'b1;
                case (opcode)
                    `INSTR_JAL_OP: begin
                        NPCOp = `NPC_Offset20;
                    end
                    `INSTR_JALR_OP: begin
                        if (Funct3 == 3'b000) begin
                            NPCOp = `NPC_rs;
                        end
                        else begin
                            IllegalInstr = 1'b1;
                        end
                    end
                    default: begin
                        NPCOp = `NPC_PC;
                    end
                endcase
            end
            default: begin
            end
        endcase
    end
endmodule
