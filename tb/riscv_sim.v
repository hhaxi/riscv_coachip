`timescale 1 ps / 1 ps

module riscv_sim ();
    reg clk, rst;

    riscv U_RISCV(
        .clk(clk), .rst(rst)
    );

    initial begin
        $readmemh("../hex/code.hex", U_RISCV.U_IM.memory);
        $display("Instruction memory initialized");
        
        clk = 1;
        #5;
        rst = 1;
        #20;
        rst = 0;
    end

    always
        #(50) clk = ~clk;

    initial begin
        $dumpfile("riscv.vcd");
        $dumpvars(0, riscv_sim);
    end

    initial begin
        #50000;
        $display("Simulation timeout - stopping");
        $finish;
    end

endmodule
