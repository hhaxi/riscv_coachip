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
    wire [8:0] ALUCtrl;
    wire Dec_RFWrite, Dec_DMCtrl, Dec_ALUSrcA;
    wire [1:0] Dec_ALUSrcB, Dec_NPCOp, Dec_WDSel;
    wire [3:0] Dec_ALUOp;
    wire [8:0] Dec_ALUCtrl;

    wire PipeFlushIDEX;
    wire [31:0] ForwardValueA, ForwardValueB, WBHoldValue;

    wire [6:0] opcode;
    wire [2:0] Funct3;
    wire [6:0] Funct7;
    wire [4:0] rs1, rs2, rd;
    wire [11:0] Imm12;
    wire [31:0] Imm32;
    wire [20:1] Offset20;
    wire [11:0] Offset;

    wire [31:0] PC, NPC, PCA4, if_req_pc;
    wire [31:0] in_ins, out_ins;
    wire [31:0] RD1, RD2, RD1_r, RD2_r;
    wire [31:0] WD, A, B;
    wire [31:0] ALU_result, ALU_result_r, ALU_result_dm_r, Addr_result;
    wire [31:0] RD;
    wire [31:0] StoreData_ex;
    wire [4:0] WR;
    wire [4:0] WR_d;
    wire BranchStall;

    wire [31:0] ifid_PC, ifid_PCA4;
    wire ifid_valid;

    wire [31:0] idex_PC, idex_PCA4, idex_Imm32;
    wire [11:0] idex_Offset;
    wire [20:1] idex_Offset20;
    wire [6:0] idex_opcode;
    wire [2:0] idex_Funct3;
    wire [4:0] idex_rs1, idex_rs2, idex_WR;
    wire idex_valid, idex_RFWrite, idex_DMCtrl, idex_ALUSrcA;
    wire [1:0] idex_ALUSrcB, idex_NPCOp, idex_WDSel;
    wire [3:0] idex_ALUOp;
    wire [8:0] idex_ALUCtrl;

    wire [31:0] exmem_PCA4, exmem_store_data;
    wire [4:0] exmem_WR;
    wire [1:0] exmem_WDSel;
    wire exmem_valid, exmem_RFWrite, exmem_DMCtrl;

    wire memwb_valid, memwb_RFWrite;
    wire [4:0] memwb_WR;
    wire [1:0] memwb_WDSel;
    wire [31:0] memwb_PCA4, memwb_ALU_result;

    wire PipeRedirect;
    wire fetch_predict_taken, ifid_predict_taken;
    wire idex_pipe_en;
    wire exmem_pipe_en;

    reg [1:0] rst_sr;
    wire rst_sync;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            rst_sr <= 2'b11;
        end else begin
            rst_sr <= {rst_sr[0], 1'b0};
        end
    end
    assign rst_sync = rst_sr[1];


    ControlUnit U_ControlUnit(
        .clk(clk),
        .rst(rst_sync),
        .zero(zero),
        .opcode(opcode),
        .Funct7(Funct7),
        .Funct3(Funct3),
        .ifid_valid(ifid_valid),
        .rs1_curr(rs1),
        .rs2_curr(rs2),
        .idex_valid(idex_valid),
        .idex_RFWrite_in(idex_RFWrite),
        .idex_ALUSrcA_in(idex_ALUSrcA),
        .idex_ALUSrcB_in(idex_ALUSrcB),
        .idex_NPCOp_in(idex_NPCOp),
        .idex_WDSel_in(idex_WDSel),
        .idex_ALUOp_in(idex_ALUOp),
        .idex_ALUCtrl_in(idex_ALUCtrl),
        .idex_rs1_in(idex_rs1),
        .idex_rs2_in(idex_rs2),
        .idex_WR_in(idex_WR),
        .idex_RD1_in(RD1_r),
        .idex_RD2_in(RD2_r),
        .exmem_valid(exmem_valid),
        .exmem_RFWrite_in(exmem_RFWrite),
        .exmem_DMCtrl_in(exmem_DMCtrl),
        .exmem_WR_in(exmem_WR),
        .exmem_WDSel_in(exmem_WDSel),
        .exmem_ALU_in(ALU_result_r),
        .exmem_PCA4_in(exmem_PCA4),
        .memwb_valid(memwb_valid),
        .memwb_RFWrite_in(memwb_RFWrite),
        .memwb_WR_in(memwb_WR),
        .memwb_WDSel_in(memwb_WDSel),
        .memwb_value_in(WD),
        .PipeRedirect(PipeRedirect),
        .Dec_RFWrite(Dec_RFWrite),
        .Dec_DMCtrl(Dec_DMCtrl),
        .Dec_ALUSrcA(Dec_ALUSrcA),
        .Dec_ALUSrcB(Dec_ALUSrcB),
        .Dec_NPCOp(Dec_NPCOp),
        .Dec_WDSel(Dec_WDSel),
        .Dec_ALUOp(Dec_ALUOp),
        .Dec_ALUCtrl(Dec_ALUCtrl),
        .PCWrite(PCWrite),
        .InsMemRW(InsMemRW),
        .IRWrite(IRWrite),
        .RFWrite(RFWrite),
        .DMCtrl(DMCtrl),
        .ExtSel(ExtSel),
        .ALUSrcA(ALUSrcA),
        .ALUSrcB(ALUSrcB),
        .RegSel(RegSel),
        .NPCOp(NPCOp),
        .WDSel(WDSel),
        .ALUOp(ALUOp),
        .ALUCtrl(ALUCtrl),
        .PipeFlushIDEX(PipeFlushIDEX),
        .ForwardValueA(ForwardValueA),
        .ForwardValueB(ForwardValueB),
        .WBHoldValue(WBHoldValue),
        .BranchStall(BranchStall),
        .idex_pipe_en(idex_pipe_en),
        .exmem_pipe_en(exmem_pipe_en)
    );

    PC U_PC(
        .clk(clk),
        .rst(rst_sync),
        .PCWrite(PCWrite),
        .NPC(NPC),
        .PipeFlush(PipeRedirect),
        .PredictTaken(fetch_predict_taken),
        .PC(PC),
        .ifid_PC(ifid_PC),
        .ifid_PCA4(ifid_PCA4),
        .ifid_valid(ifid_valid),
        .ifid_predict_taken(ifid_predict_taken),
        .if_req_pc(if_req_pc)
    );

    NPC U_NPC(
        .clk(clk),
        .rst(rst_sync),
        .PC(PC),
        .PCA4(PCA4),
        .NPC(NPC),
        .zero(zero),
        .idex_PC(idex_PC),
        .idex_PCA4(idex_PCA4),
        .idex_Offset(idex_Offset),
        .idex_Offset20(idex_Offset20),
        .idex_Imm32(idex_Imm32),
        .idex_opcode(idex_opcode),
        .idex_Funct3(idex_Funct3),
        .idex_valid(idex_valid),
        .rs_ex(A),
        .if_PC(32'b0),
        .if_inst(32'b0),
        .id_PC(ifid_PC),
        .id_PCA4(ifid_PCA4),
        .id_Offset(Offset),
        .id_Offset20(Offset20),
        .id_Imm32(Imm32),
        .id_opcode(opcode),
        .id_Funct3(Funct3),
        .id_valid(ifid_valid),
        .id_rs1(rs1),
        .id_rs2(rs2),
        .id_RD1(RD1),
        .id_RD2(RD2),
        .id_branch_stall(BranchStall),
        .exmem_valid(exmem_valid),
        .exmem_RFWrite(exmem_RFWrite),
        .exmem_WR(exmem_WR),
        .exmem_WDSel(exmem_WDSel),
        .exmem_ALU(ALU_result_r),
        .exmem_PCA4(exmem_PCA4),
        .memwb_valid(memwb_valid),
        .memwb_RFWrite(memwb_RFWrite),
        .memwb_WR(memwb_WR),
        .memwb_value(WD),
        .wb_PCA4_in(memwb_PCA4),
        .id_predict_taken(ifid_predict_taken),
        .PipeRedirect(PipeRedirect),
        .fetch_predict_taken(fetch_predict_taken)
    );

    IM U_IM(
        .clk(clk),
        .rst(rst_sync),
        .InsMemRW(InsMemRW),
        .PCWrite(PCWrite),
        .addr(NPC[11:2]),
        .Ins(in_ins)
    );

    IR U_IR(
        .clk(clk),
        .rst(rst_sync),
        .IRWrite(IRWrite),
        .PipeFlush(PipeRedirect),
        .in_ins(in_ins),
        .out_ins(out_ins),
        .opcode(opcode),
        .Funct3(Funct3),
        .Funct7(Funct7),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .Imm12(Imm12),
        .Offset20(Offset20),
        .Offset(Offset)
    );

    RF U_RF(
        .RR1(rs1),
        .RR2(rs2),
        .WR(WR),
        .WD(WD),
        .RFWrite(RFWrite),
        .clk(clk),
        .RD1(RD1),
        .RD2(RD2)
    );

    MUX_3to1 U_MUX_3to1(
        .X(rd),
        .Y(5'd0),
        .Z(5'd31),
        .control(RegSel),
        .out(WR),
        .PipeWR(memwb_WR),
        .DecodeWR(WR_d)
    );

    MUX_3to1_LMD U_MUX_3to1_LMD(
        .X(ALU_result_r),
        .Y(RD),
        .Z(PCA4),
        .control(WDSel),
        .out(WD),
        .PipeALUResult(memwb_ALU_result)
    );

    Flopr U_A(
        .clk(clk),
        .rst(rst_sync),
        .in_data(RD1),
        .PipeFlush(PipeFlushIDEX),
        .PipeEn(idex_pipe_en),
        .A_PC_in(ifid_PC),
        .A_PCA4_in(ifid_PCA4),
        .A_rs1_in(rs1),
        .A_valid_in(ifid_valid),
        .A_RFWrite_in(Dec_RFWrite),
        .A_DMCtrl_in(Dec_DMCtrl),
        .A_ALUSrcA_in(Dec_ALUSrcA),
        .B_Imm32_in(32'b0),
        .B_Offset_in(12'b0),
        .B_Offset20_in(20'b0),
        .B_opcode_in(7'b0),
        .B_Funct3_in(3'b0),
        .B_rs2_in(5'b0),
        .B_WR_in(5'b0),
        .B_ALUSrcB_in(`ALUSrcB_B),
        .B_NPCOp_in(`NPC_PC),
        .B_WDSel_in(`WDSel_FromALU),
        .B_ALUOp_in(`ALUOp_ADD),
        .B_ALUCtrl_in(`ALUCtrl_ADD),
        .EX_PCA4_in(32'b0),
        .EX_store_data_in(32'b0),
        .EX_WR_in(5'b0),
        .EX_WDSel_in(`WDSel_FromALU),
        .EX_valid_in(1'b0),
        .EX_RFWrite_in(1'b0),
        .EX_DMCtrl_in(`DMCtrl_RD),
        .out_data(RD1_r),
        .A_PC_out(idex_PC),
        .A_PCA4_out(idex_PCA4),
        .A_rs1_out(idex_rs1),
        .A_valid_out(idex_valid),
        .A_RFWrite_out(idex_RFWrite),
        .A_DMCtrl_out(idex_DMCtrl),
        .A_ALUSrcA_out(idex_ALUSrcA),
        .B_Imm32_out(),
        .B_Offset_out(),
        .B_Offset20_out(),
        .B_opcode_out(),
        .B_Funct3_out(),
        .B_rs2_out(),
        .B_WR_out(),
        .B_ALUSrcB_out(),
        .B_NPCOp_out(),
        .B_WDSel_out(),
        .B_ALUOp_out(),
        .B_ALUCtrl_out(),
        .EX_PCA4_out(),
        .EX_store_data_out(),
        .EX_WR_out(),
        .EX_WDSel_out(),
        .EX_valid_out(),
        .EX_RFWrite_out(),
        .EX_DMCtrl_out()
    );

    EXT U_EXT(
        .imm_in(Imm12),
        .ExtSel(ExtSel),
        .imm_out(Imm32)
    );

    Flopr U_B(
        .clk(clk),
        .rst(rst_sync),
        .in_data(RD2),
        .PipeFlush(PipeFlushIDEX),
        .PipeEn(idex_pipe_en),
        .A_PC_in(32'b0),
        .A_PCA4_in(32'b0),
        .A_rs1_in(5'b0),
        .A_valid_in(1'b0),
        .A_RFWrite_in(1'b0),
        .A_DMCtrl_in(`DMCtrl_RD),
        .A_ALUSrcA_in(`ALUSrcA_A),
        .B_Imm32_in(Imm32),
        .B_Offset_in(Offset),
        .B_Offset20_in(Offset20),
        .B_opcode_in(opcode),
        .B_Funct3_in(Funct3),
        .B_rs2_in(rs2),
        .B_WR_in(WR_d),
        .B_ALUSrcB_in(Dec_ALUSrcB),
        .B_NPCOp_in(Dec_NPCOp),
        .B_WDSel_in(Dec_WDSel),
        .B_ALUOp_in(Dec_ALUOp),
        .B_ALUCtrl_in(Dec_ALUCtrl),
        .EX_PCA4_in(32'b0),
        .EX_store_data_in(32'b0),
        .EX_WR_in(5'b0),
        .EX_WDSel_in(`WDSel_FromALU),
        .EX_valid_in(1'b0),
        .EX_RFWrite_in(1'b0),
        .EX_DMCtrl_in(`DMCtrl_RD),
        .out_data(RD2_r),
        .A_PC_out(),
        .A_PCA4_out(),
        .A_rs1_out(),
        .A_valid_out(),
        .A_RFWrite_out(),
        .A_DMCtrl_out(),
        .A_ALUSrcA_out(),
        .B_Imm32_out(idex_Imm32),
        .B_Offset_out(idex_Offset),
        .B_Offset20_out(idex_Offset20),
        .B_opcode_out(idex_opcode),
        .B_Funct3_out(idex_Funct3),
        .B_rs2_out(idex_rs2),
        .B_WR_out(idex_WR),
        .B_ALUSrcB_out(idex_ALUSrcB),
        .B_NPCOp_out(idex_NPCOp),
        .B_WDSel_out(idex_WDSel),
        .B_ALUOp_out(idex_ALUOp),
        .B_ALUCtrl_out(idex_ALUCtrl),
        .EX_PCA4_out(),
        .EX_store_data_out(),
        .EX_WR_out(),
        .EX_WDSel_out(),
        .EX_valid_out(),
        .EX_RFWrite_out(),
        .EX_DMCtrl_out()
    );

    MUX_2to1_A U_MUX_2to1_A(
        .X(ForwardValueA),
        .Y(32'h0),
        .control(ALUSrcA),
        .out(A)
    );

    MUX_3to1_B U_MUX_3to1_B(
        .X(ForwardValueB),
        .Y(Imm32),
        .Z(Offset),
        .control(ALUSrcB),
        .out(B),
        .PipeImm32(idex_Imm32),
        .PipeOffset(idex_Offset),
        .StoreDataOut(StoreData_ex)
    );

    ALU U_ALU(
        .A(A),
        .B(B),
        .ALUOp(ALUOp),
        .ALUCtrl(ALUCtrl),
        .zero(zero),
        .ALU_result(ALU_result),
        .Addr_result(Addr_result)
    );

    Flopr U_ALUOut(
        .clk(clk),
        .rst(rst_sync),
        .in_data(ALU_result),
        .PipeFlush(1'b0),
        .PipeEn(exmem_pipe_en),
        .A_PC_in(32'b0),
        .A_PCA4_in(32'b0),
        .A_rs1_in(5'b0),
        .A_valid_in(1'b0),
        .A_RFWrite_in(1'b0),
        .A_DMCtrl_in(`DMCtrl_RD),
        .A_ALUSrcA_in(`ALUSrcA_A),
        .B_Imm32_in(32'b0),
        .B_Offset_in(12'b0),
        .B_Offset20_in(20'b0),
        .B_opcode_in(7'b0),
        .B_Funct3_in(3'b0),
        .B_rs2_in(5'b0),
        .B_WR_in(5'b0),
        .B_ALUSrcB_in(`ALUSrcB_B),
        .B_NPCOp_in(`NPC_PC),
        .B_WDSel_in(`WDSel_FromALU),
        .B_ALUOp_in(`ALUOp_ADD),
        .B_ALUCtrl_in(`ALUCtrl_ADD),
        .EX_PCA4_in(idex_PCA4),
        .EX_store_data_in(StoreData_ex),
        .EX_WR_in(idex_WR),
        .EX_WDSel_in(idex_WDSel),
        .EX_valid_in(idex_valid),
        .EX_RFWrite_in(idex_RFWrite),
        .EX_DMCtrl_in(idex_DMCtrl),
        .out_data(ALU_result_r),
        .out_data_dup(ALU_result_dm_r),
        .A_PC_out(),
        .A_PCA4_out(),
        .A_rs1_out(),
        .A_valid_out(),
        .A_RFWrite_out(),
        .A_DMCtrl_out(),
        .A_ALUSrcA_out(),
        .B_Imm32_out(),
        .B_Offset_out(),
        .B_Offset20_out(),
        .B_opcode_out(),
        .B_Funct3_out(),
        .B_rs2_out(),
        .B_WR_out(),
        .B_ALUSrcB_out(),
        .B_NPCOp_out(),
        .B_WDSel_out(),
        .B_ALUOp_out(),
        .B_ALUCtrl_out(),
        .EX_PCA4_out(exmem_PCA4),
        .EX_store_data_out(exmem_store_data),
        .EX_WR_out(exmem_WR),
        .EX_WDSel_out(exmem_WDSel),
        .EX_valid_out(exmem_valid),
        .EX_RFWrite_out(exmem_RFWrite),
        .EX_DMCtrl_out(exmem_DMCtrl)
    );

    DM U_DM(
        .Addr(ALU_result_dm_r[11:2]),
        .ExAddr(Addr_result[11:2]),
        .ExPipeValid(idex_valid),
        .ExPipeEn(exmem_pipe_en),
        .ExDMCtrl(idex_DMCtrl),
        .ExWDSel(idex_WDSel),
        .ExPipeWD(StoreData_ex),
        .WD(RD2_r),
        .clk(clk),
        .DMCtrl(DMCtrl),
        .RD(RD),
        .rst(rst_sync),
        .PipeWD(exmem_store_data),
        .PipeValid(exmem_valid),
        .PipeRFWrite(exmem_RFWrite),
        .PipeWR(exmem_WR),
        .PipeWDSel(exmem_WDSel),
        .PipePCA4(exmem_PCA4),
        .PipeALUResult(ALU_result_dm_r),
        .memwb_valid(memwb_valid),
        .memwb_RFWrite(memwb_RFWrite),
        .memwb_WR(memwb_WR),
        .memwb_WDSel(memwb_WDSel),
        .memwb_PCA4(memwb_PCA4),
        .memwb_ALU_result(memwb_ALU_result)
    );

endmodule

//ID部分的译码，冲突信号生成，以及各阶段需要的信号生成
