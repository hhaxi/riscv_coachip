`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module MUX_2to1_A(
    X,
    Y,
    control,
    out
);
    input [31:0] X;
    input [31:0] Y;
    input control;
    output reg [31:0] out;

    always @(*) begin
        out = control ? Y : X;
    end
endmodule

