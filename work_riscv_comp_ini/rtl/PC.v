`include "ctrl_signal_def.v"

module PC(
    input clk,
    input rst,
    input PCWrite,
    input [31:0] NPC,
    input PipeFlush,
    input PredTaken_in,
    input PredIsBranch_in,
    input PredIsJal_in,
    input [31:0] PredTarget_in,
    output reg [31:0] PC,
    output reg [31:0] ifid_PC,
    output reg [31:0] ifid_PCA4,
    output reg ifid_valid,
    output reg ifid_pred_taken,
    output reg ifid_pred_is_branch,
    output reg ifid_pred_is_jal,
    output reg [31:0] ifid_pred_target
);
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            PC <= 32'h0000_0000;
            ifid_PC <= 32'b0;
            ifid_PCA4 <= 32'b0;
            ifid_valid <= 1'b0;
            ifid_pred_taken <= 1'b0;
            ifid_pred_is_branch <= 1'b0;
            ifid_pred_is_jal <= 1'b0;
            ifid_pred_target <= 32'b0;
        end
        else begin
            if (PCWrite) begin
                PC <= NPC;
            end

            if (PipeFlush) begin
                ifid_PC <= 32'b0;
                ifid_PCA4 <= 32'b0;
                ifid_valid <= 1'b0;
                ifid_pred_taken <= 1'b0;
                ifid_pred_is_branch <= 1'b0;
                ifid_pred_is_jal <= 1'b0;
                ifid_pred_target <= 32'b0;
            end
            else if (PCWrite) begin
                ifid_PC <= PC;
                ifid_PCA4 <= PC + 32'd4;
                ifid_valid <= 1'b1;
                ifid_pred_taken <= PredTaken_in;
                ifid_pred_is_branch <= PredIsBranch_in;
                ifid_pred_is_jal <= PredIsJal_in;
                ifid_pred_target <= PredTarget_in;
            end
        end
    end
endmodule
