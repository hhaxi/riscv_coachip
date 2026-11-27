`include "ctrl_signal_def.v"
`include "instruction_def.v"
module NPC(
    NPCOp,
    Offset12,
    Offset20,
    PC,
    rs,
    PCA4,
    NPC,
    ImmJalr,
    FetchIns,
    zero,
    idex_PC,
    idex_PCA4,
    idex_Offset,
    idex_Offset20,
    idex_Imm32,
    idex_opcode,
    idex_Funct3,
    idex_valid,
    idex_pred_taken,
    idex_pred_is_branch,
    idex_pred_is_jal,
    idex_pred_target,
    rs_ex,
    wb_PCA4_in,
    PredTaken_if,
    PredIsBranch_if,
    PredIsJal_if,
    PredTarget_if,
    PipeRedirect,
    branch_taken_ex,
    is_jal_ex,
    is_jalr_ex
);
    input [1:0] NPCOp;
    input [12:1] Offset12;
    input [20:1] Offset20;
    input [31:0] PC, rs;
    output reg [31:0] PCA4, NPC;

    input [31:0] ImmJalr;
    input [31:0] FetchIns;
    input zero;
    input [31:0] idex_PC;
    input [31:0] idex_PCA4;
    input [11:0] idex_Offset;
    input [20:1] idex_Offset20;
    input [31:0] idex_Imm32;
    input [6:0] idex_opcode;
    input [2:0] idex_Funct3;
    input idex_valid;
    input idex_pred_taken;
    input idex_pred_is_branch;
    input idex_pred_is_jal;
    input [31:0] idex_pred_target;
    input [31:0] rs_ex;
    input [31:0] wb_PCA4_in;

    output reg PredTaken_if;
    output reg PredIsBranch_if;
    output reg PredIsJal_if;
    output reg [31:0] PredTarget_if;
    output reg PipeRedirect;
    output reg branch_taken_ex;
    output reg is_jal_ex;
    output reg is_jalr_ex;

    wire signed [12:0] fetch_offset13;
    wire signed [20:0] fetch_offset21;
    wire signed [12:0] ex_offset13;
    wire signed [20:0] ex_offset21;
    wire [6:0] fetch_opcode;
    wire [31:0] rs_ex_value;
    reg [31:0] actual_target_ex;
    reg branch_mispredict;
    reg jal_mispredict;

    assign fetch_opcode = FetchIns[6:0];
    assign fetch_offset13 = $signed({FetchIns[31], FetchIns[7], FetchIns[30:25], FetchIns[11:8], 1'b0});
    assign fetch_offset21 = $signed({FetchIns[31], FetchIns[19:12], FetchIns[20], FetchIns[30:21], 1'b0});
    assign ex_offset13 = $signed({idex_Offset, 1'b0});
    assign ex_offset21 = $signed({idex_Offset20, 1'b0});
    assign rs_ex_value = (^rs_ex === 1'bx) ? rs : rs_ex;

    always @(*) begin
        PredTaken_if = 1'b0;
        PredIsBranch_if = 1'b0;
        PredIsJal_if = 1'b0;
        PredTarget_if = PC + 32'd4;

        if (fetch_opcode == `INSTR_JAL_OP) begin
            PredTaken_if = 1'b1;
            PredIsJal_if = 1'b1;
            PredTarget_if = $signed({1'b0, PC}) + $signed(fetch_offset21);
        end
        else if (fetch_opcode == `INSTR_BTYPE_OP) begin
            PredIsBranch_if = 1'b1;
            if (fetch_offset13[12]) begin
                PredTaken_if = 1'b1;
                PredTarget_if = $signed({1'b0, PC}) + $signed(fetch_offset13);
            end
        end

        is_jal_ex = idex_valid && (idex_opcode == `INSTR_JAL_OP);
        is_jalr_ex = idex_valid && (idex_opcode == `INSTR_JALR_OP);
        branch_taken_ex = idex_valid &&
                          (idex_opcode == `INSTR_BTYPE_OP) &&
                          (((idex_Funct3 == `INSTR_BEQ_FUNCT) && zero) ||
                           ((idex_Funct3 == `INSTR_BNE_FUNCT) && !zero));

        case (NPCOp)
            `NPC_rs:       actual_target_ex = (rs_ex_value + idex_Imm32) & 32'hffff_fffe;
            `NPC_Offset20: actual_target_ex = $signed({1'b0, idex_PC}) + $signed(ex_offset21);
            `NPC_Offset12: actual_target_ex = $signed({1'b0, idex_PC}) + $signed(ex_offset13);
            default:       actual_target_ex = idex_PCA4;
        endcase

        branch_mispredict = idex_valid &&
                            idex_pred_is_branch &&
                            ((idex_pred_taken != branch_taken_ex) ||
                             (branch_taken_ex && (idex_pred_target != actual_target_ex)));

        jal_mispredict = is_jal_ex &&
                         (!idex_pred_taken || (idex_pred_target != actual_target_ex));

        PipeRedirect = is_jalr_ex || branch_mispredict || jal_mispredict;
        PCA4 = wb_PCA4_in;

        if (PipeRedirect) begin
            if (is_jalr_ex) begin
                NPC = actual_target_ex;
            end
            else if (branch_mispredict) begin
                NPC = branch_taken_ex ? actual_target_ex : idex_PCA4;
            end
            else begin
                NPC = actual_target_ex;
            end
        end
        else if (PredTaken_if) begin
            NPC = PredTarget_if;
        end
        else begin
            NPC = PC + 32'd4;
        end
    end
endmodule
