`include "ctrl_signal_def.v"
module MUX_3to1_B(
    X,
    Y,
    Z,
    control,
    out,
    PipeImm32,
    PipeOffset,
    ForwardSel,
    ExMemALU,
    ExMemPCA4,
    ExMemWDSel,
    MemWbValue,
    StoreDataOut
);
    input [31:0] X;
    input [31:0] Y;
    input [11:0] Z;
    input [1:0] control;
    output reg signed [31:0] out;

    input [31:0] PipeImm32;
    input [11:0] PipeOffset;
    input [1:0] ForwardSel;
    input [31:0] ExMemALU;
    input [31:0] ExMemPCA4;
    input [1:0] ExMemWDSel;
    input [31:0] MemWbValue;
    output [31:0] StoreDataOut;

    wire [31:0] exmem_forward_value;
    wire [31:0] pipe_b_value;

    assign exmem_forward_value = (ExMemWDSel == `WDSel_FromPC) ? ExMemPCA4 : ExMemALU;
    assign pipe_b_value = (ForwardSel == 2'b10) ? exmem_forward_value :
                          (ForwardSel == 2'b01) ? MemWbValue :
                          X;
    assign StoreDataOut = pipe_b_value;

    always @(*) begin
        case(control)
            `ALUSrcB_B      : out = pipe_b_value;
            `ALUSrcB_Imm    : out = PipeImm32;
            `ALUSrcB_Offset : out = $signed(PipeOffset);
            `ALUSrcB_else   : out = pipe_b_value;
        endcase
    end
endmodule
