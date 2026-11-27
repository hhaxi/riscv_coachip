`include "ctrl_signal_def.v"

module MUX_3to1(X, Y, Z, control, out, PipeMode, WPipe);
    input [4:0] X;
    input [4:0] Y;
    input [4:0] Z;
    input [1:0] control;
    output reg [4:0] out;
    input PipeMode;
    input [4:0] WPipe;

    always @(*) begin
        if (PipeMode === 1'b1) begin
            out = WPipe;
        end
        else begin
            case(control)
                `RegSel_rd   : out = X;
                `RegSel_rt   : out = Y;
                `RegSel_31   : out = Z;
                `RegSel_else : out = X;
                default      : out = X;
            endcase
        end
    end
endmodule
