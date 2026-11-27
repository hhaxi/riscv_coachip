`include "ctrl_signal_def.v"
module IR(in_ins, clk, rst, IRWrite, flush, out_ins);
    input clk, rst, IRWrite, flush;
    input [31:0] in_ins;
    output reg [31:0] out_ins;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            out_ins <= 32'h0000_0013;
        end
        else if (flush) begin
            out_ins <= 32'h0000_0013;
        end
        else if (IRWrite) begin
            out_ins <= in_ins;
        end
    end
endmodule
