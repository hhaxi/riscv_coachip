`timescale 1ns / 1ps

module TS1N65LPLL2048X64M8 (
    CLK, CEB, WEB,
    A, D, BWEB,
    Q,
    TSEL
);
    input CLK, CEB, WEB;
    input [10:0] A;
    input [63:0] D;
    input [63:0] BWEB;
    input [1:0] TSEL;
    output reg [63:0] Q;

    reg [63:0] mem [0:2047];
    integer i;

    initial begin
        Q = 64'b0;
        for (i = 0; i < 2048; i = i + 1) begin
            mem[i] = 64'b0;
        end
    end

    always @(posedge CLK) begin
        if (TSEL !== 2'b01) begin
            $display("FAIL: TSEL must be 2'b01, got %b", TSEL);
            $finish_and_return(1);
        end

        if (!CEB) begin
            if (!WEB) begin
                for (i = 0; i < 64; i = i + 1) begin
                    if (!BWEB[i]) begin
                        mem[A][i] <= D[i];
                    end
                end
            end
            Q <= mem[A];
        end
    end
endmodule

module riscv_set14_contest_sram_hook_test;
    reg clk;
    reg InsMemRW;
    reg [11:2] im_addr;
    reg [11:2] dm_addr;
    reg [31:0] dm_wd;
    reg dm_ctrl;
    reg fail;
    wire [31:0] im_ins;
    wire [31:0] dm_rd;

    IM u_im(
        .clk(clk),
        .InsMemRW(InsMemRW),
        .addr(im_addr),
        .Ins(im_ins)
    );

    DM u_dm(
        .Addr(dm_addr),
        .WD(dm_wd),
        .clk(clk),
        .DMCtrl(dm_ctrl),
        .RD(dm_rd)
    );

    initial begin
        clk = 1'b0;
        InsMemRW = 1'b0;
        im_addr = 10'd0;
        dm_addr = 10'd0;
        dm_wd = 32'b0;
        dm_ctrl = 1'b0;
        fail = 1'b0;

        u_im.U_IM_SRAM.mem[0] = 64'h1234_5678_dead_beef;
        u_dm.U_DM_SRAM.mem[1] = 64'hffff_ffff_2468_1357;

        InsMemRW = 1'b1;
        im_addr = 10'd0;
        dm_addr = 10'd1;

        @(posedge clk);
        #1;
        if (im_ins !== 32'hdead_beef) begin
            $display("FAIL: IM SRAM hook read mismatch, got 0x%08x", im_ins);
            fail = 1'b1;
        end
        if (dm_rd !== 32'h2468_1357) begin
            $display("FAIL: DM SRAM hook read mismatch, got 0x%08x", dm_rd);
            fail = 1'b1;
        end

        dm_addr = 10'd2;
        dm_wd = 32'h89ab_cdef;
        dm_ctrl = 1'b1;
        @(posedge clk);
        #1;
        dm_ctrl = 1'b0;
        if (u_dm.U_DM_SRAM.mem[2][31:0] !== 32'h89ab_cdef) begin
            $display("FAIL: DM SRAM hook write mismatch, got 0x%08x", u_dm.U_DM_SRAM.mem[2][31:0]);
            fail = 1'b1;
        end
        if (u_dm.U_DM_SRAM.mem[2][63:32] !== 32'h0000_0000) begin
            $display("FAIL: DM SRAM upper word should stay masked, got 0x%08x", u_dm.U_DM_SRAM.mem[2][63:32]);
            fail = 1'b1;
        end

        if (fail) begin
            $display("CONTEST SRAM HOOK TEST FAILED");
            $finish_and_return(1);
        end

        $display("CONTEST SRAM HOOK TEST PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
