`include "ctrl_signal_def.v"

module Flopr(clk, rst, in_data, out_data, en, flush, out_data2);
    input clk;
    input rst;
    input [31:0] in_data;
    input en;
    input flush;
    output reg [31:0] out_data;
    output reg [31:0] out_data2;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            out_data <= 32'b0;
            out_data2 <= 32'b0;
        end
        else if (flush === 1'b1) begin
            out_data2 <= out_data;
            out_data <= 32'b0;
        end
        else if (en !== 1'b0) begin
            out_data2 <= out_data;
            out_data <= in_data;
        end
    end
endmodule
