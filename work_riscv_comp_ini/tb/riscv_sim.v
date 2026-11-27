`timescale 1 ps / 1 ps

module riscv_sim ();
    reg clk, rst;

    wire [31:0] rf_x0  = U_RISCV.U_RF.register[0];
    wire [31:0] rf_x1  = U_RISCV.U_RF.register[1];
    wire [31:0] rf_x2  = U_RISCV.U_RF.register[2];
    wire [31:0] rf_x3  = U_RISCV.U_RF.register[3];
    wire [31:0] rf_x4  = U_RISCV.U_RF.register[4];
    wire [31:0] rf_x5  = U_RISCV.U_RF.register[5];
    wire [31:0] rf_x6  = U_RISCV.U_RF.register[6];
    wire [31:0] rf_x7  = U_RISCV.U_RF.register[7];
    wire [31:0] rf_x8  = U_RISCV.U_RF.register[8];
    wire [31:0] rf_x9  = U_RISCV.U_RF.register[9];
    wire [31:0] rf_x10 = U_RISCV.U_RF.register[10];
    wire [31:0] rf_x11 = U_RISCV.U_RF.register[11];
    wire [31:0] rf_x12 = U_RISCV.U_RF.register[12];
    wire [31:0] rf_x13 = U_RISCV.U_RF.register[13];
    wire [31:0] rf_x14 = U_RISCV.U_RF.register[14];
    wire [31:0] rf_x15 = U_RISCV.U_RF.register[15];
    wire [31:0] rf_x16 = U_RISCV.U_RF.register[16];
    wire [31:0] rf_x17 = U_RISCV.U_RF.register[17];
    wire [31:0] rf_x18 = U_RISCV.U_RF.register[18];
    wire [31:0] rf_x19 = U_RISCV.U_RF.register[19];
    wire [31:0] rf_x20 = U_RISCV.U_RF.register[20];
    wire [31:0] rf_x21 = U_RISCV.U_RF.register[21];
    wire [31:0] rf_x22 = U_RISCV.U_RF.register[22];
    wire [31:0] rf_x23 = U_RISCV.U_RF.register[23];
    wire [31:0] rf_x24 = U_RISCV.U_RF.register[24];
    wire [31:0] rf_x25 = U_RISCV.U_RF.register[25];
    wire [31:0] rf_x26 = U_RISCV.U_RF.register[26];
    wire [31:0] rf_x27 = U_RISCV.U_RF.register[27];
    wire [31:0] rf_x28 = U_RISCV.U_RF.register[28];
    wire [31:0] rf_x29 = U_RISCV.U_RF.register[29];
    wire [31:0] rf_x30 = U_RISCV.U_RF.register[30];
    wire [31:0] rf_x31 = U_RISCV.U_RF.register[31];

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
