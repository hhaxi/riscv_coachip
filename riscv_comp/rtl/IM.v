`timescale 1ns / 1ps
`include "ctrl_signal_def.v"

module IM(
    input clk,
    input rst,
    input InsMemRW,
    input PCWrite,
    input [11:2] addr,
    output reg [31:0] Ins
);
    localparam [31:0] PIPELINE_NOP = 32'h0000_0013;

    reg [31:0] memory [0:1023];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            Ins <= PIPELINE_NOP;
        end
        else if (InsMemRW && PCWrite) begin
            Ins <= memory[addr];
        end
    end
endmodule
