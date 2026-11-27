`timescale 1ns / 1ps

// Combined single-file RTL generated from E:\riscv_comp - 副本 - 副本\rtl
// IM/DM are fixed to the contest SRAM macro implementation.

// ================================================================
// Source: global_def.v
// ================================================================
`define DEBUG 1

// ================================================================
// Source: ctrl_signal_def.v
// ================================================================
// NPC control signal
`define NPC_PC       2'b00
`define NPC_Offset12 2'b01
`define NPC_rs       2'b10
`define NPC_Offset20 2'b11

// A control signal (ALU Source A)
`define ALUSrcA_A    1'b0
`define ALUSrcA_sa   1'b1

// B control signal (ALU Source B)
`define ALUSrcB_B      2'b00
`define ALUSrcB_Imm    2'b01
`define ALUSrcB_Offset 2'b10
`define ALUSrcB_else   2'b11

// EXT control signal
`define ExtSel_ZERO   1'b0
`define ExtSel_SIGNED 1'b1

// ALU control signal
`define ALUOp_ADD  4'b0000  // 加
`define ALUOp_SUB  4'b0001  // 减
`define ALUOp_AND  4'b0010  // 与
`define ALUOp_OR   4'b0011  // 或
`define ALUOp_XOR  4'b0100  // 异或
`define ALUOp_SRA  4'b0111  // 算术右移
`define ALUOp_SLL  4'b1000  // 逻辑左移
`define ALUOp_SRL  4'b1001  // 逻辑右移
`define ALUOp_BR   4'b1010  // 分支判断

// RF control signal
`define RegSel_rd   2'b00
`define RegSel_rt   2'b01
`define RegSel_31   2'b10
`define RegSel_else 2'b11

`define WDSel_FromALU 2'b00
`define WDSel_FromMEM 2'b01
`define WDSel_FromPC  2'b10
`define WDSel_Else    2'b11

// DM control signal
`define DMCtrl_RD 1'b0
`define DMCtrl_WR 1'b1

// ================================================================
// Source: instruction_def.v
// ================================================================
`define DEBUG 1

// OPCODE 定义
`define INSTR_RTYPE_OP  7'b0110011 // R型指令
`define INSTR_ITYPE_OP  7'b0010011 // I型指令
`define INSTR_BTYPE_OP  7'b1100011 // B型指令
`define INSTR_LW_OP     7'b0000011 // LW
`define INSTR_SW_OP     7'b0100011 // SW
`define INSTR_JAL_OP    7'b1101111 // JAL
`define INSTR_JALR_OP   7'b1100111 // JALR

// R型 Funct 定义 (部分为 10位拼接)
`define INSTR_ADD_FUNCT  10'b0000000_000
`define INSTR_SUB_FUNCT  10'b0100000_000
`define INSTR_AND_FUNCT  10'b0000000_111
`define INSTR_OR_FUNCT   10'b0000000_110
`define INSTR_XOR_FUNCT  10'b0000000_100
`define INSTR_SLL_FUNCT  10'b0000000_001
`define INSTR_SRL_FUNCT  10'b0000000_101
`define INSTR_SRA_FUNCT  10'b0100000_101

// B型 Funct3 定义
`define INSTR_BEQ_FUNCT  3'b000
`define INSTR_BNE_FUNCT  3'b001

// I型 Funct3 定义
`define INSTR_ADDI_FUNCT 3'b000
`define INSTR_ORI_FUNCT  3'b110

// ================================================================
// Source: riscv.v
// ================================================================

module riscv(
    input clk,
    input rst
);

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
        .PCWrite(PCWrite), .InsMemRW(InsMemRW), .IRWrite(IRWrite), .RFWrite(RFWrite),
        .DMCtrl(DMCtrl), .ExtSel(ExtSel), .ALUSrcA(ALUSrcA), .ALUSrcB(ALUSrcB),
        .RegSel(RegSel), .NPCOp(NPCOp), .WDSel(WDSel), .ALUOp(ALUOp)
    );

    PC U_PC(
        .clk(clk), .rst(rst), .PCWrite(PCWrite), .NPC(NPC), .PC(PC)
    );

    NPC U_NPC(
        .NPCOp(NPCOp), .Offset12(Offset), .Offset20(Offset20), .ImmJalr(Imm32),
        .PC(PC), .rs(RD1), .PCA4(PCA4), .NPC(NPC)
    );

    IM U_IM(
        .clk(clk), .InsMemRW(InsMemRW), .addr(PC[11:2]), .Ins(in_ins)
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
    assign DR_out = RD;

    Flopr U_ALUOut(.clk(clk), .rst(rst), .in_data(ALU_result), .out_data(ALU_result_r));

    DM U_DM(
        .Addr(ALU_result_r[11:2]), .WD(RD2_r), .clk(clk), .DMCtrl(DMCtrl), .RD(RD)
    );


endmodule

// ================================================================
// Source: ControlUnit.v
// ================================================================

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

        case (state)
            FETCH: begin
                InsMemRW = 1'b1;
                IRWrite  = 1'b1;
            end
            DECODE: begin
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
                            default:          ALUOp = `ALUOp_ADD;
                        endcase
                    end
                    `INSTR_ITYPE_OP: begin
                        ALUSrcB = `ALUSrcB_Imm;
                        ExtSel  = `ExtSel_SIGNED;
                        case (Funct3)
                            `INSTR_ADDI_FUNCT: ALUOp = `ALUOp_ADD;
                            `INSTR_ORI_FUNCT:  ALUOp = `ALUOp_OR;
                            default:           ALUOp = `ALUOp_ADD;
                        endcase
                    end
                    `INSTR_LW_OP: begin
                        ALUSrcB = `ALUSrcB_Imm;
                        ExtSel  = `ExtSel_SIGNED;
                        ALUOp   = `ALUOp_ADD;
                    end
                    `INSTR_SW_OP: begin
                        ALUSrcB = `ALUSrcB_Offset;
                        ALUOp   = `ALUOp_ADD;
                    end
                    default: begin
                    end
                endcase
            end
            MEMORY: begin
                case (opcode)
                    `INSTR_LW_OP: begin
                        DMCtrl = `DMCtrl_RD;
                    end
                    `INSTR_SW_OP: begin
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
                        NPCOp = `NPC_PC;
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
                        NPCOp = `NPC_rs;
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

// ================================================================
// Source: alu.v
// ================================================================

module ALU(A, B, ALUOp, zero, ALU_result);
    input signed [31:0] A;
    input signed [31:0] B;
    input [3:0] ALUOp;
    output zero;
    output reg signed [31:0] ALU_result;

    assign zero = (ALU_result == 32'b0);

    always @(*) begin
        case (ALUOp)
            `ALUOp_ADD: ALU_result = A + B;
            `ALUOp_SUB: ALU_result = A - B;
            `ALUOp_AND: ALU_result = A & B;
            `ALUOp_OR:  ALU_result = A | B;
            `ALUOp_XOR: ALU_result = A ^ B;
            `ALUOp_SRA: ALU_result = A >>> B[4:0];
            `ALUOp_SLL: ALU_result = A << B[4:0];
            `ALUOp_SRL: ALU_result = A >> B[4:0];
            `ALUOp_BR:  ALU_result = (A == B) ? 32'b0 : 32'b1;
            default:    ALU_result = 32'b0;
        endcase
    end
endmodule

// ================================================================
// Source: DM.v
// ================================================================
module DM(Addr, WD, clk, DMCtrl, RD);
    input [11:2] Addr;
    input [31:0] WD;
    input clk;
    input DMCtrl;
    output [31:0] RD;

    wire [63:0] sram_q;
    wire [63:0] sram_d;
    wire [63:0] sram_bweb;
    wire [10:0] sram_addr;
    wire [1:0] sram_tsel;

    assign sram_addr = {1'b0, Addr};
    assign sram_d = {32'b0, WD};
    assign sram_bweb = DMCtrl ? 64'hffff_ffff_0000_0000 : 64'hffff_ffff_ffff_ffff;
    assign sram_tsel = 2'b01;
    assign RD = sram_q[31:0];

    TS1N65LPLL2048X64M8 U_DM_SRAM(
        .CLK(clk),
        .CEB(1'b0),
        .WEB(~DMCtrl),
        .A(sram_addr),
        .D(sram_d),
        .BWEB(sram_bweb),
        .Q(sram_q),
        .TSEL(sram_tsel)
    );
endmodule

// ================================================================
// Source: EXT.v
// ================================================================
module EXT(imm_in, ExtSel, imm_out);
    input [11:0] imm_in;
    input ExtSel;
    output reg [31:0] imm_out;

    always @(imm_in or ExtSel) begin
        case(ExtSel)
            `ExtSel_ZERO  : imm_out = {20'b0, imm_in[11:0]}; // 零扩展
            `ExtSel_SIGNED: imm_out = {imm_in[11] ? 20'hfffff : 20'h00000, imm_in[11:0]}; // 符号扩展
            default: imm_out = 32'b0;
        endcase
    end
endmodule

// ================================================================
// Source: Flopr.v
// ================================================================
module Flopr(clk, rst, in_data, out_data);
    input clk;
    input rst;
    input [31:0] in_data;
    output reg [31:0] out_data;

    always @(posedge clk or posedge rst) begin
        if(rst) begin
            out_data <= 0; // 异步清零
        end
        else begin
            out_data <= in_data;
        end
    end
endmodule

// ================================================================
// Source: IM.v
// ================================================================
module IM(clk, InsMemRW, addr, Ins);
    input clk;
    input InsMemRW;
    input [11:2] addr;
    output [31:0] Ins;

    wire [63:0] sram_q;
    wire [63:0] sram_d;
    wire [63:0] sram_bweb;
    wire [10:0] sram_addr;
    wire [1:0] sram_tsel;

    assign sram_d = 64'b0;
    assign sram_bweb = 64'hffff_ffff_ffff_ffff;
    assign sram_addr = {1'b0, addr};
    assign sram_tsel = 2'b01;
    assign Ins = sram_q[31:0];

    TS1N65LPLL2048X64M8 U_IM_SRAM(
        .CLK(clk),
        .CEB(~InsMemRW),
        .WEB(1'b1),
        .A(sram_addr),
        .D(sram_d),
        .BWEB(sram_bweb),
        .Q(sram_q),
        .TSEL(sram_tsel)
    );
endmodule

// ================================================================
// Source: IR.v
// ================================================================
module IR(in_ins, clk, IRWrite, out_ins);
    input clk, IRWrite;
    input [31:0] in_ins;
    output [31:0] out_ins;

    assign out_ins = in_ins;
endmodule

// ================================================================
// Source: MUX_2to1_A.v
// ================================================================
module MUX_2to1_A(X, Y, control, out);
    input [31:0] X;
    input [4:0] Y;
    input control;
    output [31:0] out;

    assign out = (control == 1'b0 ? X : {27'b0, Y[4:0]});
endmodule

// ================================================================
// Source: MUX_3to1.v
// ================================================================
module MUX_3to1(X, Y, Z, control, out);
    input [4:0] X; // rd
    input [4:0] Y; // rt
    input [4:0] Z; // 31
    input [1:0] control;
    output reg [4:0] out;

    always @(X or Y or Z or control) begin
        case(control)
            `RegSel_rd   : out = X;
            `RegSel_rt   : out = Y;
            `RegSel_31   : out = Z;
            `RegSel_else : out = 0;
        endcase
    end
endmodule

// ================================================================
// Source: MUX_3to1_B.v
// ================================================================
module MUX_3to1_B(X, Y, Z, control, out);
    input [31:0] X; // B端口
    input [31:0] Y; // 立即数
    input [11:0] Z; // 偏移量
    input [1:0] control;
    output reg signed [31:0] out;

    always @(X or Y or Z or control) begin
        case(control)
            `ALUSrcB_B      : out = X;
            `ALUSrcB_Imm    : out = Y;
            `ALUSrcB_Offset : out = $signed(Z);
            `ALUSrcB_else   : out = X;
        endcase
    end
endmodule

// ================================================================
// Source: MUX_3to1_LMD.v
// ================================================================

module MUX_3to1_LMD(X, Y, Z, control, out);
    input [31:0] X;
    input [31:0] Y;
    input [31:0] Z;
    input [1:0] control;
    output reg [31:0] out;

    always @(*) begin
        case (control)
            `WDSel_FromALU: out = X;
            `WDSel_FromMEM: out = Y;
            `WDSel_FromPC:  out = Z;
            default:        out = 32'b0;
        endcase
    end
endmodule

// ================================================================
// Source: NPC.v
// ================================================================
module NPC(NPCOp, Offset12, Offset20, ImmJalr, PC, rs, PCA4, NPC);
    input [1:0] NPCOp;
    input [12:1] Offset12;
    input [20:1] Offset20;
    input [31:0] ImmJalr;
    input [31:0] PC, rs;
    output reg [31:0] PCA4, NPC;

    wire signed [12:0] Offset13;
    wire signed [20:0] Offset21;

    assign Offset13 = $signed({Offset12[12:1], 1'b0});
    assign Offset21 = $signed({Offset20[20:1], 1'b0});

    always @(*) begin
        case(NPCOp)
            `NPC_PC       : NPC = PC + 4;
            `NPC_Offset12 : NPC = $signed({1'b0, PC}) + $signed(Offset13);
            `NPC_rs       : NPC = (rs + ImmJalr) & 32'hffff_fffe;
            `NPC_Offset20 : NPC = $signed({1'b0, PC}) + $signed(Offset21);
        endcase
        PCA4 = PC + 4;
    end
endmodule

// ================================================================
// Source: PC.v
// ================================================================
module PC(clk, rst, PCWrite, NPC, PC);
    input clk, rst, PCWrite;
    input [31:0] NPC;
    output reg [31:0] PC;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            PC <= 32'h0000_0000;
        end
        else if (PCWrite) begin
            PC <= NPC;
        end
    end
endmodule

// ================================================================
// Source: RF.v
// ================================================================

module RF(
    input  [4:0]  RR1,      // 读取寄存器端�? 1 地址 (rs1)
    input  [4:0]  RR2,      // 读取寄存器端�? 2 地址 (rs2)
    input  [4:0]  WR,       // 写入寄存器地�? (rd)
    input  [31:0] WD,       // 写入数据 (Write Data)
    input         RFWrite,  // 寄存器写使能信号
    input         clk,      // 时钟信号
    output [31:0] RD1,      // 输出数据 1
    output [31:0] RD2       // 输出数据 2
);

    // 定义 32 �? 32 位宽的寄存器
    reg [31:0] register [0:31];

    // 强制规定 x0 寄存器恒�? 0
    // �? RISC-V 中，�? x0 的写入应当被忽略，读取永远返�? 0
// 1. ֻ����һ·����д��
always @(posedge clk) begin
    if (RFWrite && (WR != 5'b0)) begin // ȷ��ֻ�е���ַ���� 0 ʱ��д��
        register[WR] <= WD;
                  // 调试信息：如果定义了 DEBUG 宏，则在控制台打印寄存器当前状�??
            `ifdef DEBUG
                $display("-------------------------------------------------------------------------");
                $display("R[00-07]=%8X %8X %8X %8X %8X %8X %8X %8X", 0, register[1], register[2], register[3], register[4], register[5], register[6], register[7]);
                $display("R[08-15]=%8X %8X %8X %8X %8X %8X %8X %8X", register[8], register[9], register[10], register[11], register[12], register[13], register[14], register[15]);
                $display("R[16-23]=%8X %8X %8X %8X %8X %8X %8X %8X", register[16], register[17], register[18], register[19], register[20], register[21], register[22], register[23]);
                $display("R[24-31]=%8X %8X %8X %8X %8X %8X %8X %8X", register[24], register[25], register[26], register[27], register[28], register[29], register[30], register[31]);
            `endif
    end
end

// 2. �ڶ�ȡ�߼���ǿ�� x0 Ϊ 0 (����߼���ȡ)
assign RD1 = (RR1 == 5'b0) ? 32'h0 : register[RR1];
assign RD2 = (RR2 == 5'b0) ? 32'h0 : register[RR2];

  

    // 读操作：组合逻辑（异步读�?
    // 只要输入地址改变，输出数据立即更�?

endmodule

