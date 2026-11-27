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
    input [4:0] rs1,
    input [4:0] rs2,
    input [4:0] rd,
    input [11:0] Imm12,
    input [11:0] Offset,
    input [20:1] Offset20,
    input PredictTakenID,
    input [31:0] PredNPCID,
    input PredictRedirectID,
    input ResolveRedirectEX,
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
    output reg Stall,
    output reg FlushIF,
    output reg FlushEX,
    output reg [1:0] ForwardA,
    output reg [1:0] ForwardB,
    output reg [31:0] Imm32EX,
    output reg [31:0] OffsetEX,
    output reg [31:0] Offset20EX,
    output reg [6:0] OpcodeEX,
    output reg [2:0] Funct3EX,
    output reg PredictTakenEX,
    output reg [31:0] PredNPCEX,
    output reg [4:0] WRPipe
);

    localparam FWD_REG = 2'b00;
    localparam FWD_MEM = 2'b01;
    localparam FWD_WB  = 2'b10;

    reg [6:0] id_ex_opcode;
    reg [2:0] id_ex_funct3;
    reg [6:0] id_ex_funct7;
    reg [4:0] id_ex_rs1;
    reg [4:0] id_ex_rs2;
    reg [4:0] id_ex_rd;
    reg       id_ex_regwrite;
    reg       id_ex_memread;
    reg       id_ex_memwrite;
    reg [1:0] id_ex_wdsel;
    reg [1:0] id_ex_regsel;
    reg       id_ex_alusrca;
    reg [1:0] id_ex_alusrcb;
    reg [3:0] id_ex_aluop;
    reg [31:0] id_ex_imm32;
    reg [31:0] id_ex_offset;
    reg [31:0] id_ex_offset20;
    reg       id_ex_pred_taken;
    reg [31:0] id_ex_pred_npc;

    reg [4:0] ex_mem_rd;
    reg       ex_mem_regwrite;
    reg       ex_mem_memread;
    reg       ex_mem_memwrite;
    reg [1:0] ex_mem_wdsel;
    reg [1:0] ex_mem_regsel;

    reg [4:0] mem_wb_rd;
    reg       mem_wb_regwrite;
    reg [1:0] mem_wb_wdsel;
    reg [1:0] mem_wb_regsel;

    reg       dec_regwrite;
    reg       dec_memread;
    reg       dec_memwrite;
    reg [1:0] dec_wdsel;
    reg [1:0] dec_regsel;
    reg       dec_alusrca;
    reg [1:0] dec_alusrcb;
    reg [3:0] dec_aluop;
    reg       dec_extsel;
    reg [31:0] dec_imm32;
    reg [31:0] dec_offset;
    reg [31:0] dec_offset20;
    reg       uses_rs1;
    reg       uses_rs2;

    wire insert_bubble;

    assign insert_bubble = Stall | ResolveRedirectEX;

    always @(*) begin
        dec_regwrite = 1'b0;
        dec_memread  = 1'b0;
        dec_memwrite = 1'b0;
        dec_wdsel    = `WDSel_FromALU;
        dec_regsel   = `RegSel_rd;
        dec_alusrca  = `ALUSrcA_A;
        dec_alusrcb  = `ALUSrcB_B;
        dec_aluop    = `ALUOp_ADD;
        dec_extsel   = `ExtSel_SIGNED;
        uses_rs1     = 1'b0;
        uses_rs2     = 1'b0;

        dec_imm32    = {{20{Imm12[11]}}, Imm12};
        dec_offset   = {{19{Offset[11]}}, Offset, 1'b0};
        dec_offset20 = {{11{Offset20[20]}}, Offset20, 1'b0};

        case (opcode)
            `INSTR_RTYPE_OP: begin
                dec_regwrite = 1'b1;
                uses_rs1     = 1'b1;
                uses_rs2     = 1'b1;
                dec_alusrcb  = `ALUSrcB_B;
                case ({Funct7, Funct3})
                    `INSTR_ADD_FUNCT: dec_aluop = `ALUOp_ADD;
                    `INSTR_SUB_FUNCT: dec_aluop = `ALUOp_SUB;
                    `INSTR_AND_FUNCT: dec_aluop = `ALUOp_AND;
                    `INSTR_OR_FUNCT:  dec_aluop = `ALUOp_OR;
                    `INSTR_XOR_FUNCT: dec_aluop = `ALUOp_XOR;
                    `INSTR_SLL_FUNCT: dec_aluop = `ALUOp_SLL;
                    `INSTR_SRL_FUNCT: dec_aluop = `ALUOp_SRL;
                    `INSTR_SRA_FUNCT: dec_aluop = `ALUOp_SRA;
                    default:          dec_aluop = `ALUOp_ADD;
                endcase
            end
            `INSTR_ITYPE_OP: begin
                dec_regwrite = 1'b1;
                uses_rs1     = 1'b1;
                dec_alusrcb  = `ALUSrcB_Imm;
                case (Funct3)
                    `INSTR_ADDI_FUNCT: dec_aluop = `ALUOp_ADD;
                    `INSTR_ORI_FUNCT:  dec_aluop = `ALUOp_OR;
                    default:           dec_aluop = `ALUOp_ADD;
                endcase
            end
            `INSTR_LW_OP: begin
                dec_regwrite = 1'b1;
                dec_memread  = 1'b1;
                dec_wdsel    = `WDSel_FromMEM;
                dec_alusrcb  = `ALUSrcB_Imm;
                uses_rs1     = 1'b1;
                dec_aluop    = `ALUOp_ADD;
            end
            `INSTR_SW_OP: begin
                dec_memwrite = 1'b1;
                dec_alusrcb  = `ALUSrcB_Imm;
                dec_imm32    = {{20{Offset[11]}}, Offset};
                uses_rs1     = 1'b1;
                uses_rs2     = 1'b1;
                dec_aluop    = `ALUOp_ADD;
            end
            `INSTR_BTYPE_OP: begin
                dec_alusrcb = `ALUSrcB_B;
                uses_rs1    = 1'b1;
                uses_rs2    = 1'b1;
                dec_aluop   = `ALUOp_BR;
            end
            `INSTR_JAL_OP: begin
                dec_regwrite = 1'b1;
                dec_wdsel    = `WDSel_FromPC;
            end
            `INSTR_JALR_OP: begin
                dec_regwrite = 1'b1;
                dec_wdsel    = `WDSel_FromPC;
                dec_alusrcb  = `ALUSrcB_Imm;
                uses_rs1     = 1'b1;
            end
            default: begin
            end
        endcase
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            id_ex_opcode      <= 7'b0;
            id_ex_funct3      <= 3'b0;
            id_ex_funct7      <= 7'b0;
            id_ex_rs1         <= 5'b0;
            id_ex_rs2         <= 5'b0;
            id_ex_rd          <= 5'b0;
            id_ex_regwrite    <= 1'b0;
            id_ex_memread     <= 1'b0;
            id_ex_memwrite    <= 1'b0;
            id_ex_wdsel       <= `WDSel_FromALU;
            id_ex_regsel      <= `RegSel_rd;
            id_ex_alusrca     <= `ALUSrcA_A;
            id_ex_alusrcb     <= `ALUSrcB_B;
            id_ex_aluop       <= `ALUOp_ADD;
            id_ex_imm32       <= 32'b0;
            id_ex_offset      <= 32'b0;
            id_ex_offset20    <= 32'b0;
            id_ex_pred_taken  <= 1'b0;
            id_ex_pred_npc    <= 32'b0;

            ex_mem_rd         <= 5'b0;
            ex_mem_regwrite   <= 1'b0;
            ex_mem_memread    <= 1'b0;
            ex_mem_memwrite   <= 1'b0;
            ex_mem_wdsel      <= `WDSel_FromALU;
            ex_mem_regsel     <= `RegSel_rd;

            mem_wb_rd         <= 5'b0;
            mem_wb_regwrite   <= 1'b0;
            mem_wb_wdsel      <= `WDSel_FromALU;
            mem_wb_regsel     <= `RegSel_rd;
        end
        else begin
            mem_wb_rd       <= ex_mem_rd;
            mem_wb_regwrite <= ex_mem_regwrite;
            mem_wb_wdsel    <= ex_mem_wdsel;
            mem_wb_regsel   <= ex_mem_regsel;

            ex_mem_rd       <= id_ex_rd;
            ex_mem_regwrite <= id_ex_regwrite;
            ex_mem_memread  <= id_ex_memread;
            ex_mem_memwrite <= id_ex_memwrite;
            ex_mem_wdsel    <= id_ex_wdsel;
            ex_mem_regsel   <= id_ex_regsel;

            if (insert_bubble) begin
                id_ex_opcode     <= 7'b0;
                id_ex_funct3     <= 3'b0;
                id_ex_funct7     <= 7'b0;
                id_ex_rs1        <= 5'b0;
                id_ex_rs2        <= 5'b0;
                id_ex_rd         <= 5'b0;
                id_ex_regwrite   <= 1'b0;
                id_ex_memread    <= 1'b0;
                id_ex_memwrite   <= 1'b0;
                id_ex_wdsel      <= `WDSel_FromALU;
                id_ex_regsel     <= `RegSel_rd;
                id_ex_alusrca    <= `ALUSrcA_A;
                id_ex_alusrcb    <= `ALUSrcB_B;
                id_ex_aluop      <= `ALUOp_ADD;
                id_ex_imm32      <= 32'b0;
                id_ex_offset     <= 32'b0;
                id_ex_offset20   <= 32'b0;
                id_ex_pred_taken <= 1'b0;
                id_ex_pred_npc   <= 32'b0;
            end
            else begin
                id_ex_opcode     <= opcode;
                id_ex_funct3     <= Funct3;
                id_ex_funct7     <= Funct7;
                id_ex_rs1        <= rs1;
                id_ex_rs2        <= rs2;
                id_ex_rd         <= rd;
                id_ex_regwrite   <= dec_regwrite;
                id_ex_memread    <= dec_memread;
                id_ex_memwrite   <= dec_memwrite;
                id_ex_wdsel      <= dec_wdsel;
                id_ex_regsel     <= dec_regsel;
                id_ex_alusrca    <= dec_alusrca;
                id_ex_alusrcb    <= dec_alusrcb;
                id_ex_aluop      <= dec_aluop;
                id_ex_imm32      <= dec_imm32;
                id_ex_offset     <= dec_offset;
                id_ex_offset20   <= dec_offset20;
                id_ex_pred_taken <= PredictTakenID;
                id_ex_pred_npc   <= PredNPCID;
            end
        end
    end

    always @(*) begin
        Stall = 1'b0;
        if (!ResolveRedirectEX && id_ex_memread && (id_ex_rd != 5'b0)) begin
            if ((uses_rs1 && (id_ex_rd == rs1)) || (uses_rs2 && (id_ex_rd == rs2))) begin
                Stall = 1'b1;
            end
        end

        PCWrite  = ~Stall;
        InsMemRW = ~Stall;
        IRWrite  = ~Stall;
        FlushIF  = ResolveRedirectEX | ((~Stall) & PredictRedirectID);
        FlushEX  = ResolveRedirectEX | Stall;

        RFWrite = mem_wb_regwrite;
        DMCtrl  = ex_mem_memwrite;
        ExtSel  = dec_extsel;
        ALUSrcA = id_ex_alusrca;
        ALUSrcB = id_ex_alusrcb;
        RegSel  = mem_wb_regsel;
        WDSel   = mem_wb_wdsel;
        ALUOp   = id_ex_aluop;

        case (id_ex_opcode)
            `INSTR_BTYPE_OP: NPCOp = `NPC_Offset12;
            `INSTR_JAL_OP:   NPCOp = `NPC_Offset20;
            `INSTR_JALR_OP:  NPCOp = `NPC_rs;
            default:         NPCOp = `NPC_PC;
        endcase

        ForwardA = FWD_REG;
        if (ex_mem_regwrite && !ex_mem_memread && (ex_mem_rd != 5'b0) && (ex_mem_rd == id_ex_rs1)) begin
            ForwardA = FWD_MEM;
        end
        else if (mem_wb_regwrite && (mem_wb_rd != 5'b0) && (mem_wb_rd == id_ex_rs1)) begin
            ForwardA = FWD_WB;
        end

        ForwardB = FWD_REG;
        if (ex_mem_regwrite && !ex_mem_memread && (ex_mem_rd != 5'b0) && (ex_mem_rd == id_ex_rs2)) begin
            ForwardB = FWD_MEM;
        end
        else if (mem_wb_regwrite && (mem_wb_rd != 5'b0) && (mem_wb_rd == id_ex_rs2)) begin
            ForwardB = FWD_WB;
        end

        Imm32EX      = id_ex_imm32;
        OffsetEX     = id_ex_offset;
        Offset20EX   = id_ex_offset20;
        OpcodeEX     = id_ex_opcode;
        Funct3EX     = id_ex_funct3;
        PredictTakenEX = id_ex_pred_taken;
        PredNPCEX    = id_ex_pred_npc;
        WRPipe       = mem_wb_rd;
    end
endmodule
