`include "ctrl_signal_def.v"
module PC(clk, rst, PCWrite, NPC, PC);
    input clk, rst, PCWrite;
    input [31:0] NPC;
    output reg [31:0] PC;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            PC <= 32'h0000_2000; // 复位起始地址
        end
        else if (PCWrite) begin
            PC <= NPC;
        end
    end
endmodule