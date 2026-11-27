`timescale 1ns/1ps

module controlunit_reset_sync_tb;
    reg clk;
    reg rst;

    riscv dut (
        .clk(clk),
        .rst(rst)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        rst = 1'b0;

        // Assert away from a clock edge: synchronized reset must assert at once.
        #2 rst = 1'b1;
        #1;
        if (dut.rst_sync !== 1'b1) begin
            $display("FAIL rst_sync did not assert asynchronously");
            $finish;
        end

        // Release away from a clock edge. Reset remains active for one edge.
        #5 rst = 1'b0;
        @(posedge clk);
        #1;
        if (dut.rst_sync !== 1'b1) begin
            $display("FAIL rst_sync released before the second clock edge");
            $finish;
        end

        @(posedge clk);
        #1;
        if (dut.rst_sync !== 1'b0) begin
            $display("FAIL rst_sync did not release on the second clock edge");
            $finish;
        end

        // Reassertion must remain asynchronous after normal operation starts.
        #2 rst = 1'b1;
        #1;
        if (dut.rst_sync !== 1'b1) begin
            $display("FAIL rst_sync did not reassert asynchronously");
            $finish;
        end

        $display("PASS controlunit_reset_sync_tb");
        $finish;
    end
endmodule

module TS1N65LPLL2048X64M8 (
    input  wire        CLK,
    input  wire        CEB,
    input  wire        WEB,
    input  wire [10:0] A,
    input  wire [63:0] D,
    input  wire [63:0] BWEB,
    output reg  [63:0] Q,
    input  wire [1:0]  TSEL
);
    reg [63:0] mem [0:2047];
    integer bit_index;

    always @(posedge CLK) begin
        if (!CEB) begin
            if (!WEB) begin
                for (bit_index = 0; bit_index < 64; bit_index = bit_index + 1) begin
                    if (!BWEB[bit_index])
                        mem[A][bit_index] <= D[bit_index];
                end
            end
            Q <= mem[A];
        end
    end
endmodule
