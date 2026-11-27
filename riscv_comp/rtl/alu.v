`include "ctrl_signal_def.v"
`include "instruction_def.v"

module ALU(A, B, ALUOp, zero, ALU_result);
    input signed [31:0] A;
    input signed [31:0] B;
    input [3:0] ALUOp;
    output zero;
    output reg signed [31:0] ALU_result;

    // 此处缺省了具体逻辑实现，通常包含 case(ALUOp) 语句
endmodule