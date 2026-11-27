`include "ctrl_signal_def.v"
`include "instruction_def.v"
module NPC(NPCOp, Offset12, Offset20, PC, rs, PCA4, NPC);
    input [1:0] NPCOp;
    input [11:0] Offset12;
    input [20:1] Offset20;
    input [31:0] PC, rs;
    output reg [31:0] PCA4, NPC;

    wire signed [31:0] branch_offset;
    wire signed [31:0] jal_offset;
    wire signed [31:0] jalr_offset;

    assign branch_offset = $signed({{19{Offset12[11]}}, Offset12, 1'b0});
    assign jal_offset = $signed({{11{Offset20[20]}}, Offset20, 1'b0});
    assign jalr_offset = $signed({{20{Offset12[11]}}, Offset12});

    always @(*) begin
        case(NPCOp)
            `NPC_PC       : NPC = PC + 4;
            `NPC_Offset12 : NPC = $signed(PC) + branch_offset;
            `NPC_rs       : NPC = rs + jalr_offset;
            `NPC_Offset20 : NPC = $signed(PC) + jal_offset;
            default       : NPC = PC + 4;
        endcase
        PCA4 = PC + 4;
    end
endmodule
