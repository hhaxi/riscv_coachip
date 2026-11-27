`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module ALU(A, B, ALUOp, ALUCtrl, zero, ALU_result, Addr_result);
    input signed [31:0] A;
    input signed [31:0] B;
    input [3:0] ALUOp;
    input [8:0] ALUCtrl;
    output zero;
    output reg signed [31:0] ALU_result;
    output [31:0] Addr_result;

    assign zero = (ALU_result == 32'b0);
    assign Addr_result = A + B;

    always @(*) begin
        case (1'b1)
            ALUCtrl[0]: ALU_result = A + B;
            ALUCtrl[1]: ALU_result = A - B;
            ALUCtrl[2]: ALU_result = A & B;
            ALUCtrl[3]: ALU_result = A | B;
            ALUCtrl[4]: ALU_result = A ^ B;
            ALUCtrl[5]: ALU_result = A >>> B[4:0];
            ALUCtrl[6]: ALU_result = A << B[4:0];
            ALUCtrl[7]: ALU_result = A >> B[4:0];
            ALUCtrl[8]: ALU_result = (A == B) ? 32'b0 : 32'b1;
            default:    ALU_result = 32'b0;
        endcase
    end
endmodule

//鎵挎媴MEM/WB瀵勫瓨鍣ㄧ殑鍔熻兘
