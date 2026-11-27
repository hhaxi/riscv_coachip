`include "ctrl_signal_def.v"
module DM(Addr, WD, clk, DMCtrl, RD);
    input [11:2] Addr;    // 地址输入
    input [31:0] WD;      // 写入数据
    input clk;            // 时钟
    input DMCtrl;         // 写使能/控制信号
    output reg [31:0] RD; // 读取数据

    reg [31:0] memory [0:1023];
    always @(posedge clk) begin
        if (DMCtrl) begin
            memory[Addr] <= WD; // 写入
        end
        else begin
            RD <= memory[Addr]; // 读取
        end
    end
endmodule