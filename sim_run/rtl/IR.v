`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module IR(
    input [31:0] in_ins,
    input clk,
    input rst,
    input IRWrite,
    input PipeFlush,
    output reg [31:0] out_ins,
    output [6:0] opcode,
    output [2:0] Funct3,
    output [6:0] Funct7,
    output [4:0] rs1,
    output [4:0] rs2,
    output [4:0] rd,
    output [11:0] Imm12,
    output [20:1] Offset20,
    output [11:0] Offset
);


    always @(posedge clk or posedge rst) begin
        if (rst) begin
            out_ins <= 32'h0000_0013;
        end
        else if (PipeFlush) begin
            out_ins <= 32'h0000_0013;
        end
        else if (IRWrite) begin
            out_ins <= in_ins;
        end
    end

    assign opcode   = out_ins[6:0];
    assign Funct3   = out_ins[14:12];
    assign Funct7   = out_ins[31:25];
    assign rs1      = out_ins[19:15];
    assign rs2      = out_ins[24:20];
    assign rd       = out_ins[11:7];
    assign Imm12    = out_ins[31:20];
    assign Offset20 = {out_ins[31], out_ins[19:12], out_ins[20], out_ins[30:21]};
    assign Offset   = (opcode == `INSTR_BTYPE_OP) ? {out_ins[31], out_ins[7], out_ins[30:25], out_ins[11:8]} :
                      (opcode == `INSTR_SW_OP)    ? {out_ins[31:25], out_ins[11:7]} :
                                                     Imm12;
endmodule

