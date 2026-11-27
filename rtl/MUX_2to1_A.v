`include "ctrl_signal_def.v"

module MUX_2to1_A(X, Y, control, out, PipeMode, ForwardSel, ForwardMEM, ForwardWB);
    input [31:0] X;
    input [4:0] Y;
    input control;
    output [31:0] out;
    input PipeMode;
    input [1:0] ForwardSel;
    input [31:0] ForwardMEM;
    input [31:0] ForwardWB;

    wire [31:0] pipe_src;
    wire [31:0] reg_src;

    assign pipe_src = (ForwardSel == 2'b01) ? ForwardMEM :
                      (ForwardSel == 2'b10) ? ForwardWB  :
                      X;
    assign reg_src = (PipeMode === 1'b1) ? pipe_src : X;
    assign out = (control == 1'b0) ? reg_src : {27'b0, Y[4:0]};
endmodule
