`timescale 1ns / 1ps

module riscv_set12_im_sync_test;
    reg clk;
    reg InsMemRW;
    reg [11:2] addr;
    reg fail;
    wire [31:0] Ins;

    IM dut(
        .clk(clk),
        .InsMemRW(InsMemRW),
        .addr(addr),
        .Ins(Ins)
    );

    initial begin
        clk = 1'b0;
        InsMemRW = 1'b0;
        addr = 10'd0;
        fail = 1'b0;

        dut.memory[0] = 32'h1111_2222;
        dut.memory[1] = 32'h3333_4444;

        #2;
        InsMemRW = 1'b1;
        addr = 10'd0;

        #1;
        if (Ins === 32'h1111_2222) begin
            $display("FAIL: IM changed before clock edge, not synchronous");
            fail = 1'b1;
        end

        @(posedge clk);
        #1;
        if (Ins !== 32'h1111_2222) begin
            $display("FAIL: IM did not output first word after clock edge");
            fail = 1'b1;
        end

        addr = 10'd1;
        #1;
        if (Ins !== 32'h1111_2222) begin
            $display("FAIL: IM changed immediately after address update");
            fail = 1'b1;
        end

        @(posedge clk);
        #1;
        if (Ins !== 32'h3333_4444) begin
            $display("FAIL: IM did not output second word after next clock edge");
            fail = 1'b1;
        end

        if (fail) begin
            $display("IM SYNC TEST FAILED");
            $finish_and_return(1);
        end

        $display("IM SYNC TEST PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
