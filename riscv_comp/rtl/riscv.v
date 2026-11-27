`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module riscv(
    input clk,
    input rst
);

    // --- 内部连线定义 ---
    wire RFWrite, DMCtrl, PCWrite, IRWrite, InsMemRW, ExtSel, zero, ALUSrcA;
    wire [1:0] ALUSrcB, NPCOp, WDSel, RegSel;
    wire [3:0] ALUOp;
    
    wire [6:0]  opcode;
    wire [2:0]  Funct3;
    wire [6:0]  Funct7;
    wire [4:0]  rs1, rs2, rd;
    wire [11:0] Imm12;
    wire [31:0] Imm32;
    wire [20:1] Offset20;
    wire [11:0] Offset;
    
    wire [31:0] PC, NPC, PCA4;
    wire [31:0] in_ins, out_ins;
    wire [31:0] RD1, RD2, RD1_r, RD2_r;
    wire [31:0] WD, A, B;
    wire [31:0] ALU_result, ALU_result_r;
    wire [31:0] RD, DR_out;
    wire [4:0]  WR;

    // --- 指令字段切分 (基于 IR 输出) ---
    assign opcode   = out_ins[6:0];
    assign Funct3   = out_ins[14:12];
    assign Funct7   = out_ins[31:25];
    assign rs1      = out_ins[19:15];
    assign rs2      = out_ins[24:20];
    assign rd       = out_ins[11:7];
    assign Imm12    = out_ins[31:20];
    
    // B型和S型指令的偏移量拼接逻辑
    assign Offset20 = {out_ins[31], out_ins[19:12], out_ins[20], out_ins[30:21]};
    assign Offset   = (opcode == `INSTR_BTYPE_OP) ? {out_ins[31], out_ins[7], out_ins[30:25], out_ins[11:8]} : Imm12;

    // --- 模块实例化 ---

    // 1. 控制单元
    ControlUnit U_ControlUnit(
        .clk(clk), .rst(rst), .zero(zero), .opcode(opcode), .Funct7(Funct7), .Funct3(Funct3),
        .PCWrite(PCWrite), .InsMemRW(InsMemRW), .IRWrite(IRWrite), .RFWrite(RFWrite),
        .DMCtrl(DMCtrl), .ExtSel(ExtSel), .ALUSrcA(ALUSrcA), .ALUSrcB(ALUSrcB),
        .RegSel(RegSel), .NPCOp(NPCOp), .WDSel(WDSel), .ALUOp(ALUOp)
    );

    // 2. 程序计数器 (PC)
    PC U_PC(
        .clk(clk), .rst(rst), .PCWrite(PCWrite), .NPC(NPC), .PC(PC)
    );

    // 3. 次地址计算 (NPC)
    NPC U_NPC(
        .NPCOp(NPCOp), .Offset12(Offset), .Offset20(Offset20), 
        .PC(PC), .rs(RD1), .PCA4(PCA4), .NPC(NPC)
    );

    // 4. 指令存储器 (IM)
    IM U_IM(
        .InsMemRW(InsMemRW), .addr(PC[11:2]), .Ins(in_ins)
    );

    // 5. 指令寄存器 (IR)
    IR U_IR(
        .clk(clk), .IRWrite(IRWrite), .in_ins(in_ins), .out_ins(out_ins)
    );

    // 6. 寄存器堆 (RF)
    RF U_RF(
        .RR1(rs1), .RR2(rs2), .WR(WR), .WD(WD), 
        .RFWrite(RFWrite), .clk(clk), .RD1(RD1), .RD2(RD2)
    );

    // 7. 写回寄存器选择多路器 (MUX_3to1)
    MUX_3to1 U_MUX_3to1(
        .X(rd), .Y(5'd0), .Z(5'd31), .control(RegSel), .out(WR)
    );

    // 8. 写回数据选择多路器 (MUX_3to1_LMD)
    MUX_3to1_LMD U_MUX_3to1_LMD(
        .X(ALU_result_r), .Y(DR_out), .Z(PCA4), .control(WDSel), .out(WD)
    );

    // 9. A/B 数据流中间寄存器 (Flopr)
    Flopr U_A(.clk(clk), .rst(rst), .in_data(RD1), .out_data(RD1_r));
    Flopr U_B(.clk(clk), .rst(rst), .in_data(RD2), .out_data(RD2_r));

    // 10. 立即数扩展 (EXT)
    EXT U_EXT(
        .imm_in(Imm12), .ExtSel(ExtSel), .imm_out(Imm32)
    );

    // 11. ALU 操作数 A 选择
    MUX_2to1_A U_MUX_2to1_A(
        .X(RD1_r), .Y(32'h0), .control(ALUSrcA), .out(A)
    );

    // 12. ALU 操作数 B 选择
    MUX_3to1_B U_MUX_3to1_B(
        .X(RD2_r), .Y(Imm32), .Z(Offset), .control(ALUSrcB), .out(B)
    );

    // 13. 算术逻辑单元 (ALU)
    ALU U_ALU(
        .A(A), .B(B), .ALUOp(ALUOp), .zero(zero), .ALU_result(ALU_result)
    );

    // 14. ALU 结果寄存器
    Flopr U_ALUOut(.clk(clk), .rst(rst), .in_data(ALU_result), .out_data(ALU_result_r));

    // 15. 数据存储器 (DM)
    DM U_DM(
        .Addr(ALU_result_r[11:2]), .WD(RD2_r), .clk(clk), .DMCtrl(DMCtrl), .RD(RD)
    );

    // 16. 数据存储器输出连线
    assign DR_out = RD;

endmodule