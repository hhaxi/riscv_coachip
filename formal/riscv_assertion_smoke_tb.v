`timescale 1ns/1ps

module riscv_assertion_smoke_tb;
    localparam integer DEFAULT_CYCLES = 600;

    reg clk;
    reg rst;
    integer i;
    integer max_cycles;
    reg [1023:0] hex_file;

    riscv_formal_harness harness(
        .clk(clk),
        .rst(rst)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        max_cycles = DEFAULT_CYCLES;
        if (!$value$plusargs("MAX_CYCLES=%d", max_cycles)) begin
            max_cycles = DEFAULT_CYCLES;
        end

        for (i = 0; i < 2048; i = i + 1) begin
            harness.dut.U_IM.U_IM_SRAM.mem[i] = {32'b0, 32'h0000_0013};
            harness.dut.U_DM.U_DM_SRAM.mem[i] = 64'b0;
        end
        for (i = 0; i < 32; i = i + 1) begin
            harness.dut.U_RF.register[i] = 32'b0;
        end

        if ($value$plusargs("HEX=%s", hex_file)) begin
            $display("FORMAL_SMOKE loading %0s", hex_file);
            $readmemh(hex_file, harness.dut.U_IM.U_IM_SRAM.mem);
        end

        repeat (5) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;
        repeat (max_cycles) @(posedge clk);
        $display("PASS formal_assertion_smoke cycles=%0d", max_cycles);
        $finish;
    end
endmodule
