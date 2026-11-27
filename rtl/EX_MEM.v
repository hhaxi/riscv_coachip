module EX_MEM(
    input clk,
    input rst,
    input valid_in,
    input [31:0] pc4_in,
    input [31:0] alu_result_in,
    input [31:0] store_data_in,
    input [6:0] opcode_in,
    input [4:0] rd_in,
    input rfwrite_in,
    input dmctrl_in,
    input [1:0] regsel_in,
    input [1:0] wdsel_in,
    output reg valid_out,
    output reg [31:0] pc4_out,
    output reg [31:0] alu_result_out,
    output reg [31:0] store_data_out,
    output reg [6:0] opcode_out,
    output reg [4:0] rd_out,
    output reg rfwrite_out,
    output reg dmctrl_out,
    output reg [1:0] regsel_out,
    output reg [1:0] wdsel_out
);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            valid_out <= 1'b0;
            pc4_out <= 32'b0;
            alu_result_out <= 32'b0;
            store_data_out <= 32'b0;
            opcode_out <= 7'b0;
            rd_out <= 5'b0;
            rfwrite_out <= 1'b0;
            dmctrl_out <= 1'b0;
            regsel_out <= 2'b0;
            wdsel_out <= 2'b0;
        end
        else begin
            valid_out <= valid_in;
            pc4_out <= pc4_in;
            alu_result_out <= alu_result_in;
            store_data_out <= store_data_in;
            opcode_out <= opcode_in;
            rd_out <= rd_in;
            rfwrite_out <= rfwrite_in;
            dmctrl_out <= dmctrl_in;
            regsel_out <= regsel_in;
            wdsel_out <= wdsel_in;
        end
    end
endmodule
