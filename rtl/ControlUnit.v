`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"
//ID部分的译码，冲突信号生成，以及各阶段需要的信号生成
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
    input [31:0] id_RD1_in,
    input idex_valid,
    input idex_RFWrite_in,
    input idex_ALUSrcA_in,
    input [1:0] idex_ALUSrcB_in,
    input [1:0] idex_NPCOp_in,
    input [1:0] idex_WDSel_in,
    input [3:0] idex_ALUOp_in,
    input [4:0] idex_rs1_in,
    input [4:0] idex_rs2_in,
    input [4:0] idex_WR_in,
    input [31:0] idex_RD1_in,
    input [31:0] idex_RD2_in,
    input exmem_valid,
    input exmem_RFWrite_in,
    input exmem_DMCtrl_in,
    input [4:0] exmem_WR_in,
    input [1:0] exmem_WDSel_in,
    input [31:0] exmem_ALU_in,
    input [31:0] exmem_PCA4_in,
    input memwb_valid,
    input memwb_RFWrite_in,
    input [4:0] memwb_WR_in,
    input [1:0] memwb_WDSel_in,
    input [31:0] memwb_value_in,
    input PipeRedirect,
    output reg Dec_RFWrite,
    output reg Dec_DMCtrl,
    output reg Dec_ALUSrcA,
    output reg [1:0] Dec_ALUSrcB,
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
    output [31:0] IDForwardValue1,
    output reg IDJalrPredEn,
    output [31:0] ForwardValueA,
    output [31:0] ForwardValueB,
    output reg [31:0] WBHoldValue,
    output idex_pipe_en,
    output exmem_pipe_en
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
    reg jalr_id_stall;
    reg exmem_load_use_stall;
    reg id_jalr_load_hazard;
    reg stall;
    reg [31:0] exmem_forward_value;
    reg wb_hold_valid;
    reg wb_hold_RFWrite;
    reg [4:0] wb_hold_WR;
    wire wb_hold_en;

    assign wb_hold_en = memwb_valid || wb_hold_valid;

    //门控时钟信号
    assign idex_pipe_en = PipeFlushIDEX || ifid_valid || idex_valid;
    assign exmem_pipe_en = idex_valid || exmem_valid;

//给wb阶段写入寄存器的信号打一拍，以解决时序路径过长的问题
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wb_hold_valid <= 1'b0;
            wb_hold_RFWrite <= 1'b0;
            wb_hold_WR <= 5'b0;
            WBHoldValue <= 32'b0;
        end
        else if (wb_hold_en) begin
            wb_hold_valid <= memwb_valid;
            wb_hold_RFWrite <= memwb_RFWrite_in;
            wb_hold_WR <= memwb_WR_in;
            WBHoldValue <= memwb_value_in;
        end
    end


    //id阶段译码逻辑
    always @(*) begin
        d_RFWrite = 1'b0;
        d_DMCtrl = `DMCtrl_RD;
        d_ExtSel = `ExtSel_SIGNED;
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
                        d_ExtSel = `ExtSel_SIGNED;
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

        exmem_load_use_stall = ifid_valid &&
                               exmem_valid &&
                               exmem_RFWrite_in &&
                               (exmem_WDSel_in == `WDSel_FromMEM) &&
                               (exmem_WR_in != 5'b0) &&
                               ((id_uses_rs1 && (rs1_curr == exmem_WR_in)) ||
                                (id_uses_rs2 && (rs2_curr == exmem_WR_in)));

        id_jalr_load_hazard = ifid_valid &&
                              (opcode == `INSTR_JALR_OP) &&
                              (Funct3 == 3'b000) &&
                              (((idex_valid && idex_RFWrite_in &&
                                 (idex_WDSel_in == `WDSel_FromMEM) &&
                                 (idex_WR_in != 5'b0) &&
                                 (rs1_curr == idex_WR_in))) ||
                               ((exmem_valid && exmem_RFWrite_in &&
                                 (exmem_WDSel_in == `WDSel_FromMEM) &&
                                 (exmem_WR_in != 5'b0) &&
                                 (rs1_curr == exmem_WR_in))) ||
                               ((memwb_valid && memwb_RFWrite_in &&
                                 (memwb_WDSel_in == `WDSel_FromMEM) &&
                                 (memwb_WR_in != 5'b0) &&
                                 (rs1_curr == memwb_WR_in))));

        jalr_id_stall = ifid_valid &&
                        (opcode == `INSTR_JALR_OP) &&
                        idex_valid &&
                        idex_RFWrite_in &&
                        (idex_WR_in != 5'b0) &&
                        (rs1_curr == idex_WR_in);

        stall = (load_use_stall || exmem_load_use_stall ||
                 jalr_id_stall) && !PipeRedirect;//stall和PipeRedirect不能同时发生，优先级PipeRedirect

        PCWrite = !stall;
        InsMemRW = 1'b1;
        IRWrite = !stall;
        Dec_RFWrite = d_RFWrite;
        Dec_DMCtrl = d_DMCtrl;
        Dec_ALUSrcA = d_ALUSrcA;
        Dec_ALUSrcB = d_ALUSrcB;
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
        IDJalrPredEn = !id_jalr_load_hazard;
        exmem_forward_value = (exmem_WDSel_in == `WDSel_FromPC) ? exmem_PCA4_in : exmem_ALU_in;
    end


// EX/MEM 级能前递的前提：有效指令 && 需要写回寄存器 && 目标不是 x0 && 不是 Load (因为 Load 数据还没出来)
wire exmem_can_fwd = exmem_valid && exmem_RFWrite_in && (exmem_WR_in != 5'b0) && (exmem_WDSel_in != `WDSel_FromMEM);

// MEM/WB 级能前递的前提：有效指令 && 需要写回寄存器 && 目标不是 x0 && load_use时，为了让
wire memwb_can_fwd = memwb_valid && memwb_RFWrite_in && (memwb_WR_in != 5'b0) && (memwb_WDSel_in != `WDSel_FromMEM); 

// WB_hold 级能前递的前提：
wire wb_hold_can_fwd = wb_hold_valid && wb_hold_RFWrite && (wb_hold_WR != 5'b0);

wire match_id_rs1_exmem = exmem_can_fwd   && (exmem_WR_in == rs1_curr);
wire match_id_rs1_memwb = memwb_can_fwd   && (memwb_WR_in == rs1_curr);
wire match_id_rs1_wb    = wb_hold_can_fwd && (wb_hold_WR  == rs1_curr);

wire match_ex_rs1_exmem = exmem_can_fwd   && (exmem_WR_in == idex_rs1_in);
wire match_ex_rs1_memwb = memwb_can_fwd   && (memwb_WR_in == idex_rs1_in);
wire match_ex_rs1_wb    = wb_hold_can_fwd && (wb_hold_WR  == idex_rs1_in);

wire match_ex_rs2_exmem = exmem_can_fwd   && (exmem_WR_in == idex_rs2_in);
wire match_ex_rs2_memwb = memwb_can_fwd   && (memwb_WR_in == idex_rs2_in);
wire match_ex_rs2_wb    = wb_hold_can_fwd && (wb_hold_WR  == idex_rs2_in);


// ID 阶段前递数据
assign IDForwardValue1 = match_id_rs1_exmem ? exmem_forward_value :
                         match_id_rs1_memwb ? memwb_value_in      :
                         match_id_rs1_wb    ? WBHoldValue         :
                                              id_RD1_in;

// EX 阶段 ALU A口 前递控制与数据
assign ForwardValueA   = match_ex_rs1_exmem ? exmem_forward_value :
                         match_ex_rs1_memwb ? memwb_value_in      :
                         match_ex_rs1_wb    ? WBHoldValue         :
                                              idex_RD1_in;

// EX 阶段 ALU B口 前递控制与数据
assign ForwardValueB   = match_ex_rs2_exmem ? exmem_forward_value :
                         match_ex_rs2_memwb ? memwb_value_in      :
                         match_ex_rs2_wb    ? WBHoldValue         :
                                              idex_RD2_in;
                                      
endmodule
