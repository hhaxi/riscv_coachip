`include "ctrl_signal_def.v"

module MUX_3to1_LMD(X, Y, Z, control, out, PipeMode, XPipe, ZPipe);
    input [31:0] X;
    input [31:0] Y;
    input [31:0] Z;
    input [1:0] control;
    output reg [31:0] out;
    input PipeMode;
    input [31:0] XPipe;
    input [31:0] ZPipe;

    always @(*) begin
        case (control)
            `WDSel_FromALU: out = (PipeMode === 1'b1) ? XPipe : X;
            `WDSel_FromMEM: out = Y;
            `WDSel_FromPC:  out = (PipeMode === 1'b1) ? ZPipe : Z;
            default:        out = 32'b0;
        endcase
    end
endmodule
