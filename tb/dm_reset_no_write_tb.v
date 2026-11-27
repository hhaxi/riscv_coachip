`timescale 1ns / 1ps

module dm_reset_no_write_tb;
    localparam [31:0] NOP = 32'h0000_0013;
    localparam [31:0] ADDI_X1_16 = 32'h0100_0093;
    localparam [31:0] ADDI_X2_42 = 32'h02a0_0113;
    localparam [31:0] SW_X2_0_X1 = 32'h0020_a023;
    localparam [31:0] JAL_X0_0 = 32'h0000_006f;
    localparam [31:0] SENTINEL = 32'h1122_3344;

    reg clk;
    reg rst;
    integer i;
    integer timeout;

    riscv dut (
        .clk(clk),
        .rst(rst)
    );

    always #5 clk = ~clk;

    // The top-level contract must guarantee that the DM never observes a
    // write request while the synchronized reset is active.
    always @(posedge clk) begin
        if (dut.rst_sync && dut.U_DM.write_en) begin
            $display("FAIL DM write_en high while rst_sync is active");
            $finish_and_return(1);
        end
    end

    initial begin
        clk = 1'b0;
        rst = 1'b1;

        for (i = 0; i < 2048; i = i + 1) begin
            dut.U_IM.memory.mem[i] = {32'b0, NOP};
            dut.U_DM.memory.mem[i] = 64'b0;
        end
        for (i = 0; i < 32; i = i + 1)
            dut.U_RF.register[i] = 32'b0;

        dut.U_IM.memory.mem[0] = {32'b0, ADDI_X1_16};
        dut.U_IM.memory.mem[1] = {32'b0, ADDI_X2_42};
        dut.U_IM.memory.mem[2] = {32'b0, SW_X2_0_X1};
        dut.U_IM.memory.mem[3] = {32'b0, JAL_X0_0};
        dut.U_DM.memory.mem[4] = {32'b0, SENTINEL};

        repeat (4) @(posedge clk);
        rst = 1'b0;

        // Abort the first store after it becomes a real EX request but before
        // the SRAM write edge.  Asynchronous assertion must clear the valid
        // path quickly enough that removing "!rst" from write_en is safe.
        timeout = 0;
        while ((dut.U_DM.write_en !== 1'b1) && (timeout < 100)) begin
            @(negedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100) begin
            $display("FAIL store request was never observed");
            $finish_and_return(1);
        end

        #1 rst = 1'b1;
        #1;
        if (dut.U_DM.write_en !== 1'b0) begin
            $display("FAIL asynchronous reset did not suppress upstream DM request");
            $finish_and_return(1);
        end

        @(posedge clk);
        #1;
        if (dut.U_DM.memory.mem[4][31:0] !== SENTINEL) begin
            $display("FAIL DM changed during reset: %08x",
                     dut.U_DM.memory.mem[4][31:0]);
            $finish_and_return(1);
        end

        // Release reset and run the same program again.  The store must still
        // work normally once a new valid instruction reaches EX.
        #2 rst = 1'b0;
        timeout = 0;
        while ((dut.U_DM.memory.mem[4][31:0] !== 32'd42) &&
               (timeout < 120)) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (dut.U_DM.memory.mem[4][31:0] !== 32'd42) begin
            $display("FAIL DM store did not recover after reset: %08x",
                     dut.U_DM.memory.mem[4][31:0]);
            $finish_and_return(1);
        end

        $display("PASS dm_reset_no_write_tb abort_guard=1 post_reset_store=1");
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
