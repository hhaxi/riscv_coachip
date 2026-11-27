`include "ctrl_signal_def.v"
`include "instruction_def.v"

module NPC(
    NPCOp, Offset12, Offset20, ImmJalr, PC, rs, PCA4, NPC,
    PipeMode, PC_ID, PC_EX, OffsetEX, Offset20EX, Imm32EX, RsEX, ZeroEX,
    OpcodeID, OpcodeEX, Funct3EX, PredNPCEX, PredictTakenID,
    PredNPCID, PredictRedirectID, ResolveRedirectEX
);
    input [1:0] NPCOp;
    input [12:1] Offset12;
    input [20:1] Offset20;
    input [31:0] ImmJalr;
    input [31:0] PC, rs;
    output reg [31:0] PCA4, NPC;

    input PipeMode;
    input [31:0] PC_ID;
    input [31:0] PC_EX;
    input [31:0] OffsetEX;
    input [31:0] Offset20EX;
    input [31:0] Imm32EX;
    input [31:0] RsEX;
    input ZeroEX;
    input [6:0] OpcodeID;
    input [6:0] OpcodeEX;
    input [2:0] Funct3EX;
    input [31:0] PredNPCEX;
    output reg PredictTakenID;
    output reg [31:0] PredNPCID;
    output reg PredictRedirectID;
    output reg ResolveRedirectEX;

    wire signed [12:0] Offset13;
    wire signed [20:0] Offset21;
    reg [31:0] id_offset;
    reg [31:0] id_offset20;
    reg [31:0] branch_target_ex;
    reg [31:0] jal_target_ex;
    reg [31:0] jalr_target_ex;
    reg [31:0] actual_npc_ex;
    reg branch_taken_ex;

    assign Offset13 = $signed({Offset12[12:1], 1'b0});
    assign Offset21 = $signed({Offset20[20:1], 1'b0});

    always @(*) begin
        PCA4 = PC + 32'd4;
        PredictTakenID = 1'b0;
        PredNPCID = PC_ID + 32'd4;
        PredictRedirectID = 1'b0;
        ResolveRedirectEX = 1'b0;
        NPC = PC + 32'd4;

        if (PipeMode === 1'b1) begin
            id_offset = {{19{Offset12[12]}}, Offset12[12:1], 1'b0};
            id_offset20 = {{11{Offset20[20]}}, Offset20[20:1], 1'b0};

            if ((OpcodeID == `INSTR_BTYPE_OP) && Offset12[12]) begin
                PredictTakenID = 1'b1;
                PredNPCID = PC_ID + id_offset;
                PredictRedirectID = 1'b1;
            end
            else if (OpcodeID == `INSTR_JAL_OP) begin
                PredictTakenID = 1'b1;
                PredNPCID = PC_ID + id_offset20;
                PredictRedirectID = 1'b1;
            end

            branch_target_ex = PC_EX + OffsetEX;
            jal_target_ex = PC_EX + Offset20EX;
            jalr_target_ex = (RsEX + Imm32EX) & 32'hffff_fffe;
            actual_npc_ex = PC_EX + 32'd4;
            branch_taken_ex = 1'b0;

            if (OpcodeEX == `INSTR_BTYPE_OP) begin
                case (Funct3EX)
                    `INSTR_BEQ_FUNCT: branch_taken_ex = ZeroEX;
                    `INSTR_BNE_FUNCT: branch_taken_ex = ~ZeroEX;
                    default:          branch_taken_ex = 1'b0;
                endcase

                actual_npc_ex = branch_taken_ex ? branch_target_ex : (PC_EX + 32'd4);
                ResolveRedirectEX = (actual_npc_ex != PredNPCEX);
            end
            else if (OpcodeEX == `INSTR_JAL_OP) begin
                actual_npc_ex = jal_target_ex;
                ResolveRedirectEX = (actual_npc_ex != PredNPCEX);
            end
            else if (OpcodeEX == `INSTR_JALR_OP) begin
                actual_npc_ex = jalr_target_ex;
                ResolveRedirectEX = 1'b1;
            end

            if (ResolveRedirectEX) begin
                NPC = actual_npc_ex;
            end
            else if (PredictRedirectID) begin
                NPC = PredNPCID;
            end
            else begin
                NPC = PC + 32'd4;
            end
        end
        else begin
            case(NPCOp)
                `NPC_PC       : NPC = PC + 32'd4;
                `NPC_Offset12 : NPC = $signed({1'b0, PC}) + $signed(Offset13);
                `NPC_rs       : NPC = (rs + ImmJalr) & 32'hffff_fffe;
                `NPC_Offset20 : NPC = $signed({1'b0, PC}) + $signed(Offset21);
                default       : NPC = PC + 32'd4;
            endcase
        end
    end
endmodule
