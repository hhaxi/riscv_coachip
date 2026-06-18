`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module PC(
    input clk,
    input rst,
    input PCWrite,
    input [31:0] NPC,
    input PipeFlush,
    input PredictTaken,
    output reg [31:0] PC,
    output reg [31:0] ifid_PC,
    output reg [31:0] ifid_PCA4,
    output reg ifid_valid,
    output reg ifid_predict_taken,
    output [31:0] if_req_pc
);
    reg [31:0] req_pc;
    reg req_valid;

    assign if_req_pc = req_pc;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            PC <= 32'hffff_fffc;
            req_pc <= 32'b0;
            req_valid <= 1'b1;
            ifid_PC <= 32'b0;
            ifid_PCA4 <= 32'b0;
            ifid_valid <= 1'b0;
            ifid_predict_taken <= 1'b0;
        end
        else begin
            if (PipeFlush) begin
                ifid_valid <= 1'b0;
                ifid_predict_taken <= 1'b0;
            end
            else if (PCWrite) begin
                ifid_PC <= req_pc;
                ifid_PCA4 <= req_pc + 32'd4;
                ifid_valid <= req_valid;
                ifid_predict_taken <= PredictTaken;
            end

            if (PCWrite) begin
                PC <= NPC;
                req_pc <= NPC;
                req_valid <= 1'b1;
            end
        end
    end
endmodule

