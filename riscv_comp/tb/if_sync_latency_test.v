`timescale 1ns / 1ps

module if_sync_latency_test;
    reg clk;
    reg rst;
    reg fail;
    reg [31:0] first_ins;
    reg [31:0] second_ins;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    `include "riscv_test_common.vh"

    initial begin
        init_state();

        first_ins = rv_i(12'd1, 5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        second_ins = rv_i(12'd2, 5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[0] = first_ins;
        dut.U_IM.memory[1] = second_ins;

        #15 rst = 1'b0;

        @(posedge clk);
        #1;
        if (dut.in_ins !== first_ins) begin
            $display("FAIL: IM did not return first instruction on first post-reset edge");
            fail = 1'b1;
        end
        if (dut.out_ins !== first_ins) begin
            $display("FAIL: IR added an extra cycle, expected first instruction immediately");
            fail = 1'b1;
        end
        if ((dut.ifid_valid !== 1'b1) || (dut.ifid_PC !== 32'h0000_0000)) begin
            $display("FAIL: IF metadata not aligned with first instruction, valid=%b pc=0x%08x",
                     dut.ifid_valid, dut.ifid_PC);
            fail = 1'b1;
        end

        @(posedge clk);
        #1;
        if (dut.out_ins !== second_ins) begin
            $display("FAIL: second instruction was not visible without an extra IR cycle");
            fail = 1'b1;
        end
        if ((dut.ifid_valid !== 1'b1) || (dut.ifid_PC !== 32'h0000_0004)) begin
            $display("FAIL: IF metadata not aligned with second instruction, valid=%b pc=0x%08x",
                     dut.ifid_valid, dut.ifid_PC);
            fail = 1'b1;
        end

        if (fail) begin
            $display("IF SYNC LATENCY TEST FAILED");
            $finish_and_return(1);
        end

        $display("IF SYNC LATENCY TEST PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
