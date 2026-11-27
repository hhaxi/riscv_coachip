`include "global_def.v"
`include "ctrl_signal_def.v"

module RF(
    input  [4:0]  RR1,      // 读取寄存器端口 1 地址 (rs1)
    input  [4:0]  RR2,      // 读取寄存器端口 2 地址 (rs2)
    input  [4:0]  WR,       // 写入寄存器地址 (rd)
    input  [31:0] WD,       // 写入数据 (Write Data)
    input         RFWrite,  // 寄存器写使能信号
    input         clk,      // 时钟信号
    output [31:0] RD1,      // 输出数据 1
    output [31:0] RD2       // 输出数据 2
);

    // 定义 32 个 32 位宽的寄存器
    reg [31:0] register [0:31];

    // 强制规定 x0 寄存器恒为 0
    // 在 RISC-V 中，对 x0 的写入应当被忽略，读取永远返回 0
    always @(clk) begin
        register[0] <= 32'h0;
    end

    // 写操作：在时钟上升沿触发
    always @(posedge clk) begin
        // 只有当写使能开启 且 目标寄存器不是 x0 时才执行写入
        if ((WR != 0) && (RFWrite == 1)) begin
            register[WR] <= WD;

            // 调试信息：如果定义了 DEBUG 宏，则在控制台打印寄存器当前状态
            `ifdef DEBUG
                $display("-------------------------------------------------------------------------");
                $display("R[00-07]=%8X %8X %8X %8X %8X %8X %8X %8X", 0, register[1], register[2], register[3], register[4], register[5], register[6], register[7]);
                $display("R[08-15]=%8X %8X %8X %8X %8X %8X %8X %8X", register[8], register[9], register[10], register[11], register[12], register[13], register[14], register[15]);
                $display("R[16-23]=%8X %8X %8X %8X %8X %8X %8X %8X", register[16], register[17], register[18], register[19], register[20], register[21], register[22], register[23]);
                $display("R[24-31]=%8X %8X %8X %8X %8X %8X %8X %8X", register[24], register[25], register[26], register[27], register[28], register[29], register[30], register[31]);
            `endif
        end
    end

    // 读操作：组合逻辑（异步读）
    // 只要输入地址改变，输出数据立即更新
    assign RD1 = register[RR1];
    assign RD2 = register[RR2];

endmodule