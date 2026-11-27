`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module MUX_3to1_B(
    X,
    Y,
    Z,
    control,
    out,
    PipeImm32,
    PipeOffset,
    StoreDataOut
);
    input [31:0] X;
    input [31:0] Y;
    input [11:0] Z;
    input [1:0] control;
    output reg signed [31:0] out;

    input [31:0] PipeImm32;
    input [11:0] PipeOffset;
    output [31:0] StoreDataOut;

    assign StoreDataOut = X;

    always @(*) begin
        case(control)
            `ALUSrcB_B      : out = X;
            `ALUSrcB_Imm    : out = PipeImm32;
            `ALUSrcB_Offset : out = $signed(PipeOffset);
            `ALUSrcB_else   : out = X;
        endcase
    end
endmodule
