`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module riscv(
    input clk,
    input rst,
    output reg trap,
    output reg [2:0] trap_cause
);

    wire RFWrite_raw, DMCtrl_raw, PCWrite_raw, IRWrite_raw, InsMemRW_raw, ExtSel, zero, ALUSrcA;
    wire [1:0] ALUSrcB, NPCOp, WDSel, RegSel;
    wire [3:0] ALUOp;
    wire MemAccess_raw, IllegalInstr_raw;
    wire RFWrite, DMCtrl, PCWrite, IRWrite, InsMemRW, DMEnable;
    wire trap_req, instr_addr_misaligned, data_addr_misaligned, trap_block;
    wire [2:0] trap_cause_next;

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

    ControlUnit U_ControlUnit(
        .clk(clk), .rst(rst), .zero(zero), .opcode(opcode), .Funct7(Funct7), .Funct3(Funct3),
        .PCWrite(PCWrite_raw), .InsMemRW(InsMemRW_raw), .IRWrite(IRWrite_raw), .RFWrite(RFWrite_raw),
        .DMCtrl(DMCtrl_raw), .ExtSel(ExtSel), .ALUSrcA(ALUSrcA), .ALUSrcB(ALUSrcB),
        .RegSel(RegSel), .NPCOp(NPCOp), .WDSel(WDSel), .ALUOp(ALUOp),
        .MemAccess(MemAccess_raw), .IllegalInstr(IllegalInstr_raw)
    );

    PC U_PC(
        .clk(clk), .rst(rst), .PCWrite(PCWrite), .NPC(NPC), .PC(PC)
    );

    NPC U_NPC(
        .NPCOp(NPCOp), .Offset12(Offset), .Offset20(Offset20), .ImmJalr(Imm32),
        .PC(PC), .rs(RD1), .PCA4(PCA4), .NPC(NPC)
    );

    IM U_IM(
        .InsMemRW(InsMemRW), .addr(PC[11:2]), .Ins(in_ins)
    );

    IR U_IR(
        .clk(clk), .IRWrite(IRWrite), .in_ins(in_ins), .out_ins(out_ins)
    );

    RF U_RF(
        .RR1(rs1), .RR2(rs2), .WR(WR), .WD(WD),
        .RFWrite(RFWrite), .clk(clk), .RD1(RD1), .RD2(RD2)
    );

    MUX_3to1 U_MUX_3to1(
        .X(rd), .Y(5'd0), .Z(5'd31), .control(RegSel), .out(WR)
    );

    MUX_3to1_LMD U_MUX_3to1_LMD(
        .X(ALU_result_r), .Y(DR_out), .Z(PCA4), .control(WDSel), .out(WD)
    );

    Flopr U_A(.clk(clk), .rst(rst), .in_data(RD1), .out_data(RD1_r));
    Flopr U_B(.clk(clk), .rst(rst), .in_data(RD2), .out_data(RD2_r));

    EXT U_EXT(
        .imm_in(Imm12), .ExtSel(ExtSel), .imm_out(Imm32)
    );

    MUX_2to1_A U_MUX_2to1_A(
        .X(RD1_r), .Y(5'b0), .control(ALUSrcA), .out(A)
    );

    MUX_3to1_B U_MUX_3to1_B(
        .X(RD2_r), .Y(Imm32), .Z(Offset), .control(ALUSrcB), .out(B)
    );

    ALU U_ALU(
        .A(A), .B(B), .ALUOp(ALUOp), .zero(zero), .ALU_result(ALU_result)
    );

    Flopr U_ALUOut(.clk(clk), .rst(rst), .in_data(ALU_result), .out_data(ALU_result_r));

    DM U_DM(
        .Addr(ALU_result_r[11:2]), .WD(RD2_r), .clk(clk), .DMEnable(DMEnable), .DMCtrl(DMCtrl), .RD(RD)
    );

    assign DR_out = RD;

    assign instr_addr_misaligned = PCWrite_raw && (NPC[1:0] != 2'b00);
    assign data_addr_misaligned = MemAccess_raw && (ALU_result_r[1:0] != 2'b00);
    assign trap_cause_next =
        IllegalInstr_raw ? `TRAP_ILLEGAL :
        instr_addr_misaligned ? `TRAP_INSTR_MISALIGNED :
        (data_addr_misaligned && (opcode == `INSTR_LW_OP)) ? `TRAP_LOAD_MISALIGNED :
        (data_addr_misaligned && (opcode == `INSTR_SW_OP)) ? `TRAP_STORE_MISALIGNED :
        `TRAP_NONE;
    assign trap_req = !trap && (trap_cause_next != `TRAP_NONE);
    assign trap_block = trap || trap_req;

    assign RFWrite  = trap_block ? 1'b0 : RFWrite_raw;
    assign DMCtrl   = trap_block ? `DMCtrl_RD : DMCtrl_raw;
    assign PCWrite  = trap_block ? 1'b0 : PCWrite_raw;
    assign IRWrite  = trap_block ? 1'b0 : IRWrite_raw;
    assign InsMemRW = trap_block ? 1'b0 : InsMemRW_raw;
    assign DMEnable = trap_block ? 1'b0 : MemAccess_raw;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            trap <= 1'b0;
            trap_cause <= `TRAP_NONE;
        end
        else if (trap_req) begin
            trap <= 1'b1;
            trap_cause <= trap_cause_next;
        end
    end

endmodule
