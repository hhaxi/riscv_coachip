`include "ctrl_signal_def.v"

module PC(
    input clk,
    input rst,
    input PCWrite,
    input [31:0] NPC,
    input PipeFlush,
    input IDPredTaken_in,
    input [31:0] IDPredTarget_in,
    output reg [31:0] PC,
    output reg [31:0] ifid_PC,
    output reg [31:0] ifid_PCA4,
    output reg ifid_valid,
    output ifid_pred_taken,
    output [31:0] ifid_pred_target
);
    assign ifid_pred_taken = ifid_valid && IDPredTaken_in;
    assign ifid_pred_target = ifid_valid ? IDPredTarget_in : 32'b0;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            PC <= 32'h0000_0000;      //记得要改回来
            ifid_PC <= 32'b0;
            ifid_PCA4 <= 32'b0;
            ifid_valid <= 1'b0;
        end
        else begin
            if (PCWrite) begin
                PC <= NPC;
            end

            if (PipeFlush) begin
                ifid_PC <= 32'b0;
                ifid_PCA4 <= 32'b0;
                ifid_valid <= 1'b0;
            end
            else if (PCWrite) begin
                ifid_PC <= PC;
                ifid_PCA4 <= PC + 32'd4;
                ifid_valid <= !IDPredTaken_in;  //如果跳转的指令就是下一条指令，predtaken_in必然为0，此时ifid_valid为1，下一条指令可以进入流水线；
            end
        end
    end
endmodule
