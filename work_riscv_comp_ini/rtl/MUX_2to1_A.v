`include "ctrl_signal_def.v"

module MUX_2to1_A(
    X,
    Y,
    control,
    out,
    ForwardSel,
    ExMemALU,
    ExMemPCA4,
    ExMemWDSel,
    MemWbValue
);
    input [31:0] X;
    input [31:0] Y;
    input control;
    output reg [31:0] out;

    input [1:0] ForwardSel;
    input [31:0] ExMemALU;
    input [31:0] ExMemPCA4;
    input [1:0] ExMemWDSel;
    input [31:0] MemWbValue;

    wire [31:0] exmem_forward_value;
    assign exmem_forward_value = (ExMemWDSel == `WDSel_FromPC) ? ExMemPCA4 : ExMemALU;

    always @(*) begin
        case (ForwardSel)
            2'b10: out = exmem_forward_value;
            2'b01: out = MemWbValue;
            default: out = control ? Y : X;
        endcase
    end
endmodule
