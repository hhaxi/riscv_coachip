`include "ctrl_signal_def.v"

module PC(
    input clk,
    input rst,
    input PCWrite,
    input [31:0] NPC,
    input Flush,
    input bp_update_branch,
    input bp_update_jal,
    input bp_update_taken,
    input [31:0] bp_update_pc,
    input [31:0] bp_update_target,
    output reg [31:0] PC,
    output pred_taken_if,
    output pred_is_branch_if,
    output pred_is_jal_if,
    output [31:0] pred_target_if,
    output reg [31:0] ifid_PC,
    output reg [31:0] ifid_PCA4,
    output reg ifid_valid,
    output reg ifid_pred_taken,
    output reg ifid_pred_is_branch,
    output reg ifid_pred_is_jal,
    output reg [31:0] ifid_pred_target
);
    localparam integer BP_ENTRIES = 16;
    localparam [1:0] BP_WEAK_NT = 2'b01;

    reg [1:0] bht [0:BP_ENTRIES-1];
    reg btb_valid [0:BP_ENTRIES-1];
    reg btb_is_jal [0:BP_ENTRIES-1];
    reg [25:0] btb_tag [0:BP_ENTRIES-1];
    reg [31:0] btb_target [0:BP_ENTRIES-1];

    wire [3:0] bp_index_if;
    wire [25:0] bp_tag_if;
    wire bp_hit_if;
    wire [3:0] bp_index_update;
    wire [25:0] bp_tag_update;
    integer bp_i;

    assign bp_index_if = PC[5:2];
    assign bp_tag_if = PC[31:6];
    assign bp_hit_if = btb_valid[bp_index_if] && (btb_tag[bp_index_if] == bp_tag_if);
    assign pred_is_jal_if = bp_hit_if && btb_is_jal[bp_index_if];
    assign pred_is_branch_if = bp_hit_if && !btb_is_jal[bp_index_if];
    assign pred_taken_if = bp_hit_if && (btb_is_jal[bp_index_if] || bht[bp_index_if][1]);
    assign pred_target_if = bp_hit_if ? btb_target[bp_index_if] : 32'b0;

    assign bp_index_update = bp_update_pc[5:2];
    assign bp_tag_update = bp_update_pc[31:6];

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
            for (bp_i = 0; bp_i < BP_ENTRIES; bp_i = bp_i + 1) begin
                bht[bp_i] <= BP_WEAK_NT;
                btb_valid[bp_i] <= 1'b0;
                btb_is_jal[bp_i] <= 1'b0;
                btb_tag[bp_i] <= 26'b0;
                btb_target[bp_i] <= 32'b0;
            end
        end
        else begin
            if (bp_update_branch) begin
                btb_valid[bp_index_update] <= 1'b1;
                btb_is_jal[bp_index_update] <= 1'b0;
                btb_tag[bp_index_update] <= bp_tag_update;
                btb_target[bp_index_update] <= bp_update_target;

                case (bht[bp_index_update])
                    2'b00: bht[bp_index_update] <= bp_update_taken ? 2'b01 : 2'b00;
                    2'b01: bht[bp_index_update] <= bp_update_taken ? 2'b10 : 2'b00;
                    2'b10: bht[bp_index_update] <= bp_update_taken ? 2'b11 : 2'b01;
                    default: bht[bp_index_update] <= bp_update_taken ? 2'b11 : 2'b10;
                endcase
            end
            else if (bp_update_jal) begin
                btb_valid[bp_index_update] <= 1'b1;
                btb_is_jal[bp_index_update] <= 1'b1;
                btb_tag[bp_index_update] <= bp_tag_update;
                btb_target[bp_index_update] <= bp_update_target;
                bht[bp_index_update] <= 2'b11;
            end

            if (PCWrite) begin
                PC <= NPC;
            end

            if (Flush) begin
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
                ifid_pred_taken <= pred_taken_if;
                ifid_pred_is_branch <= pred_is_branch_if;
                ifid_pred_is_jal <= pred_is_jal_if;
                ifid_pred_target <= pred_target_if;
            end
        end
    end
endmodule
