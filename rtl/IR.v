`include "ctrl_signal_def.v"

module IR(
    input [31:0] in_ins,
    input clk,
    input IRWrite,
    input valid_in,
    output [31:0] out_ins
);
    localparam [31:0] PIPELINE_NOP = 32'h0000_0013;
    wire valid_int;

    assign valid_int = (valid_in === 1'b0) ? 1'b0 : 1'b1;
    assign out_ins = valid_int ? in_ins : PIPELINE_NOP;
endmodule
