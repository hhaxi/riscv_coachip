`include "ctrl_signal_def.v"

module IR(
    input [31:0] in_ins,
    input clk,
    input IRWrite,
    output reg [31:0] out_ins
);


    always @(*) begin
            out_ins = in_ins;
    end
endmodule
