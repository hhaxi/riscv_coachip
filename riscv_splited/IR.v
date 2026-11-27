module IR(
    input [31:0] in_ins,
    input clk,
    input rst,
    input IRWrite,
    input PipeFlush,
    output reg [31:0] out_ins
);


    always @(posedge clk or posedge rst) begin
        if (rst) begin
            out_ins <= 32'h0000_0013;
        end
        else if (PipeFlush) begin
            out_ins <= 32'h0000_0013;
        end
        else if (IRWrite) begin
            out_ins <= in_ins;
        end
    end
endmodule
