`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
module IM(InsMemRW, addr, Ins);
    input InsMemRW;
    input [11:2] addr;
    output reg [31:0] Ins;
    reg [31:0] memory [0:4095];

    always @(*) begin
        Ins <= memory[addr];
    end
endmodule
