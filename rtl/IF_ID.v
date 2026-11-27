module IF_ID(
    input clk,
    input rst,
    input stall,
    input flush,
    input valid_in,
    input [31:0] pc_in,
    input [31:0] pc4_in,
    output reg valid_out,
    output reg [31:0] pc_out,
    output reg [31:0] pc4_out
);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            valid_out <= 1'b0;
            pc_out <= 32'b0;
            pc4_out <= 32'b0;
        end
        else if (flush) begin
            valid_out <= 1'b0;
            pc_out <= 32'b0;
            pc4_out <= 32'b0;
        end
        else if (!stall) begin
            valid_out <= valid_in;
            pc_out <= pc_in;
            pc4_out <= pc4_in;
        end
    end
endmodule
