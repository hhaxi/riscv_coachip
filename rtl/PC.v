`include "ctrl_signal_def.v"
module PC(clk, rst, PCWrite, NPC, PC, FlushEX, PC_ID, PC_EX, PC4_WB);
    input clk, rst, PCWrite;
    input FlushEX;
    input [31:0] NPC;
    output reg [31:0] PC;
    output [31:0] PC_ID;
    output [31:0] PC_EX;
    output [31:0] PC4_WB;

    reg [31:0] pc_id;
    reg [31:0] pc_ex;
    reg [31:0] pc_mem;
    reg [31:0] pc_wb;

    assign PC_ID = pc_id;
    assign PC_EX = pc_ex;
    assign PC4_WB = pc_wb + 32'd4;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            PC <= 32'h0000_0000;
            pc_id <= 32'h0000_0000;
            pc_ex <= 32'h0000_0000;
            pc_mem <= 32'h0000_0000;
            pc_wb <= 32'h0000_0000;
        end
        else begin
            pc_wb <= pc_mem;
            pc_mem <= pc_ex;

            if ((FlushEX === 1'b1) || (PCWrite !== 1'b1)) begin
                pc_ex <= 32'h0000_0000;
            end
            else begin
                pc_ex <= pc_id;
            end

            if (PCWrite === 1'b1) begin
                pc_id <= PC;
                PC <= NPC;
            end
        end
    end
endmodule
