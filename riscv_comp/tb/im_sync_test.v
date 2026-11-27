`timescale 1ns / 1ps

module im_sync_test;
    reg clk;
    reg rst;
    reg InsMemRW;
    reg PCWrite;
    reg [11:2] addr;
    wire [31:0] Ins;
    reg fail;

    localparam [31:0] TEST_NOP = 32'h0000_0013;
    localparam [31:0] WORD0 = 32'haaaa_0000;
    localparam [31:0] WORD1 = 32'hbbbb_1111;

    IM dut(
        .clk(clk),
        .rst(rst),
        .InsMemRW(InsMemRW),
        .PCWrite(PCWrite),
        .addr(addr),
        .Ins(Ins)
    );

    task check_ins;
        input [31:0] expected;
        input [255:0] label;
        begin
            if (Ins !== expected) begin
                $display("FAIL: %0s expected 0x%08x, got 0x%08x", label, expected, Ins);
                fail = 1'b1;
            end
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        InsMemRW = 1'b1;
        PCWrite = 1'b1;
        addr = 10'd0;
        fail = 1'b0;

        dut.memory[0] = WORD0;
        dut.memory[1] = WORD1;

        #1;
        check_ins(TEST_NOP, "reset drives nop");

        #4 clk = 1'b1;
        #1 check_ins(TEST_NOP, "reset holds nop at posedge");

        #4 clk = 1'b0;
        rst = 1'b0;
        addr = 10'd0;
        #1 check_ins(TEST_NOP, "address change does not read before posedge");

        #4 clk = 1'b1;
        #1 check_ins(WORD0, "posedge reads address 0");

        #4 clk = 1'b0;
        addr = 10'd1;
        #1 check_ins(WORD0, "address change holds previous word before posedge");

        #4 clk = 1'b1;
        #1 check_ins(WORD1, "posedge reads address 1");

        #4 clk = 1'b0;
        InsMemRW = 1'b0;
        addr = 10'd0;
        #4 clk = 1'b1;
        #1 check_ins(WORD1, "disabled read holds previous word");

        #4 clk = 1'b0;
        InsMemRW = 1'b1;
        PCWrite = 1'b0;
        addr = 10'd0;
        #4 clk = 1'b1;
        #1 check_ins(WORD1, "pc stall holds previous word");

        if (fail) begin
            $display("IM SYNC TEST FAILED");
            $finish_and_return(1);
        end

        $display("IM SYNC TEST PASSED");
        $finish;
    end
endmodule
