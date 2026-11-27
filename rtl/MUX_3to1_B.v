`include "ctrl_signal_def.v"

module MUX_3to1_B(
    X, Y, Z, control, out,
    PipeMode, ForwardSel, ForwardMEM, ForwardWB, YPipe, ZPipe, StoreDataEX
);
    input [31:0] X;
    input [31:0] Y;
    input [11:0] Z;
    input [1:0] control;
    output reg signed [31:0] out;
    input PipeMode;
    input [1:0] ForwardSel;
    input [31:0] ForwardMEM;
    input [31:0] ForwardWB;
    input [31:0] YPipe;
    input [31:0] ZPipe;
    output reg [31:0] StoreDataEX;

    reg [31:0] src_b;
    reg [31:0] imm_b;
    reg [31:0] off_b;

    always @(*) begin
        if (PipeMode === 1'b1) begin
            case (ForwardSel)
                2'b01: src_b = ForwardMEM;
                2'b10: src_b = ForwardWB;
                default: src_b = X;
            endcase
            imm_b = YPipe;
            off_b = ZPipe;
        end
        else begin
            src_b = X;
            imm_b = Y;
            off_b = $signed(Z);
        end

        StoreDataEX = src_b;

        case(control)
            `ALUSrcB_B      : out = src_b;
            `ALUSrcB_Imm    : out = imm_b;
            `ALUSrcB_Offset : out = off_b;
            `ALUSrcB_else   : out = src_b;
            default         : out = src_b;
        endcase
    end
endmodule
