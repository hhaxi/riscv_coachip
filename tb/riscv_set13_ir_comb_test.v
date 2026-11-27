`timescale 1ns / 1ps

module riscv_set13_ir_comb_test;
    reg clk;
    reg IRWrite;
    reg [31:0] in_ins;
    reg fail;
    wire [31:0] out_ins;

    IR dut(
        .in_ins(in_ins),
        .clk(clk),
        .IRWrite(IRWrite),
        .out_ins(out_ins)
    );

    initial begin
        clk = 1'b0;
        IRWrite = 1'b1;
        in_ins = 32'h0000_0013;
        fail = 1'b0;

        #1;
        if (out_ins !== 32'h0000_0013) begin
            $display("FAIL: IR did not follow input combinationally");
            fail = 1'b1;
        end

        in_ins = 32'h0050_0093;
        #1;
        if (out_ins !== 32'h0050_0093) begin
            $display("FAIL: IR did not update immediately after input change");
            fail = 1'b1;
        end

        if (fail) begin
            $display("IR COMB TEST FAILED");
            $finish_and_return(1);
        end

        $display("IR COMB TEST PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
