module ID_EX(
    input clk,
    input rst,
    input flush,
    input valid_in,
    input [31:0] pc_in,
    input [31:0] pc4_in,
    input [31:0] rd1_in,
    input [31:0] rd2_in,
    input [31:0] imm32_in,
    input [11:0] offset12_in,
    input [20:1] offset20_in,
    input [6:0] opcode_in,
    input [2:0] funct3_in,
    input [4:0] rs1_in,
    input [4:0] rs2_in,
    input [4:0] rd_in,
    input rfwrite_in,
    input dmctrl_in,
    input alusrca_in,
    input [1:0] alusrcb_in,
    input [1:0] regsel_in,
    input [1:0] npcop_in,
    input [1:0] wdsel_in,
    input [3:0] aluop_in,
    output reg valid_out,
    output reg [31:0] pc_out,
    output reg [31:0] pc4_out,
    output reg [31:0] rd1_out,
    output reg [31:0] rd2_out,
    output reg [31:0] imm32_out,
    output reg [11:0] offset12_out,
    output reg [20:1] offset20_out,
    output reg [6:0] opcode_out,
    output reg [2:0] funct3_out,
    output reg [4:0] rs1_out,
    output reg [4:0] rs2_out,
    output reg [4:0] rd_out,
    output reg rfwrite_out,
    output reg dmctrl_out,
    output reg alusrca_out,
    output reg [1:0] alusrcb_out,
    output reg [1:0] regsel_out,
    output reg [1:0] npcop_out,
    output reg [1:0] wdsel_out,
    output reg [3:0] aluop_out
);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            valid_out <= 1'b0;
            pc_out <= 32'b0;
            pc4_out <= 32'b0;
            rd1_out <= 32'b0;
            rd2_out <= 32'b0;
            imm32_out <= 32'b0;
            offset12_out <= 12'b0;
            offset20_out <= 20'b0;
            opcode_out <= 7'b0;
            funct3_out <= 3'b0;
            rs1_out <= 5'b0;
            rs2_out <= 5'b0;
            rd_out <= 5'b0;
            rfwrite_out <= 1'b0;
            dmctrl_out <= 1'b0;
            alusrca_out <= 1'b0;
            alusrcb_out <= 2'b0;
            regsel_out <= 2'b0;
            npcop_out <= 2'b0;
            wdsel_out <= 2'b0;
            aluop_out <= 4'b0;
        end
        else if (flush) begin
            valid_out <= 1'b0;
            pc_out <= 32'b0;
            pc4_out <= 32'b0;
            rd1_out <= 32'b0;
            rd2_out <= 32'b0;
            imm32_out <= 32'b0;
            offset12_out <= 12'b0;
            offset20_out <= 20'b0;
            opcode_out <= 7'b0;
            funct3_out <= 3'b0;
            rs1_out <= 5'b0;
            rs2_out <= 5'b0;
            rd_out <= 5'b0;
            rfwrite_out <= 1'b0;
            dmctrl_out <= 1'b0;
            alusrca_out <= 1'b0;
            alusrcb_out <= 2'b0;
            regsel_out <= 2'b0;
            npcop_out <= 2'b0;
            wdsel_out <= 2'b0;
            aluop_out <= 4'b0;
        end
        else begin
            valid_out <= valid_in;
            pc_out <= pc_in;
            pc4_out <= pc4_in;
            rd1_out <= rd1_in;
            rd2_out <= rd2_in;
            imm32_out <= imm32_in;
            offset12_out <= offset12_in;
            offset20_out <= offset20_in;
            opcode_out <= opcode_in;
            funct3_out <= funct3_in;
            rs1_out <= rs1_in;
            rs2_out <= rs2_in;
            rd_out <= rd_in;
            rfwrite_out <= rfwrite_in;
            dmctrl_out <= dmctrl_in;
            alusrca_out <= alusrca_in;
            alusrcb_out <= alusrcb_in;
            regsel_out <= regsel_in;
            npcop_out <= npcop_in;
            wdsel_out <= wdsel_in;
            aluop_out <= aluop_in;
        end
    end
endmodule
