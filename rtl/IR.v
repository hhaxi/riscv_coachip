`include "ctrl_signal_def.v"
module IR(in_ins, clk, IRWrite, out_ins);
    input clk, IRWrite;
    input [31:0] in_ins;
    output [31:0] out_ins;

    assign out_ins = in_ins;
endmodule
