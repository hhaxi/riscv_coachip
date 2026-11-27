`timescale 1 ps / 1 ps

module riscv_sim ();
    // Inputs
    reg clk, rst;

    riscv U_RISCV(
        .clk(clk), .rst(rst)
    );

    initial begin
        // 加载十六进制指令到指令存储器
        $readmemh("../hex/code.hex", U_RISCV.U_IM.memory);
        $display("Instruction memory initialized");
        $monitor("PC = 0x%8X, IR = 0x%8X", U_RISCV.U_PC.PC, U_RISCV.out_ins);
        
        clk = 1;
        #5 ;
        rst = 1; // 异步复位开始
        #20 ;
        rst = 0; // 释放复位
    end

    always
        #(50) clk = ~clk; // 产生周期为 100ps 的时钟

    initial begin
        // 生成 Verdi 调试用的 fsdb 波形文件
        $fsdbDumpvars(0, "riscv_sim");
        $fsdbDumpMDA(0, "riscv_sim");
    end

endmodule