`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module MUX_3to1(
    X,
    Y,
    Z,
    control,
    out,
    PipeWR,
    DecodeWR
);
    input [4:0] X;
    input [4:0] Y;
    input [4:0] Z;
    input [1:0] control;
    output [4:0] out;
    input [4:0] PipeWR;
    output reg [4:0] DecodeWR;

    assign out = PipeWR;

    always @(*) begin
        case(control)
            `RegSel_rd   : DecodeWR = X;
            `RegSel_rt   : DecodeWR = Y;
            `RegSel_31   : DecodeWR = Z;
            default:      DecodeWR = 5'b0;
        endcase
    end
endmodule

