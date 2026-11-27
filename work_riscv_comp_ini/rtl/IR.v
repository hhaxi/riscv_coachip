`include "ctrl_signal_def.v"

module IR(
    input [31:0] in_ins,
    input clk,
    input rst,
    input IRWrite,
    input PipeFlush,
    output reg [31:0] out_ins
);
    localparam [31:0] PIPELINE_NOP = 32'h0000_0013;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            out_ins <= PIPELINE_NOP;
        end
        else if (PipeFlush) begin
            out_ins <= PIPELINE_NOP;
        end
        else if (IRWrite) begin
            out_ins <= in_ins;
        end
    end
endmodule
