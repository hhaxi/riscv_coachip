`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
module IM(clk, InsMemRW, addr, Ins, rst, flush);
    input clk;
    input InsMemRW;
    input [11:2] addr;
    input rst;
    input flush;
    output [31:0] Ins;

`ifdef USE_CONTEST_SRAM
    wire [63:0] sram_q;
    wire [63:0] sram_d;
    wire [63:0] sram_bweb;
    wire [10:0] sram_addr;
    wire [1:0] sram_tsel;

    assign sram_d = 64'b0;
    assign sram_bweb = 64'hffff_ffff_ffff_ffff;
    assign sram_addr = {1'b0, addr};
    assign sram_tsel = 2'b01;
    reg flush_r = 1'b0;
    assign Ins = (flush_r === 1'b1) ? 32'h0000_0013 : sram_q[31:0];

    always @(posedge clk) begin
        flush_r <= ((rst === 1'b1) || (flush === 1'b1));
    end

    TS1N65LPLL2048X64M8 U_IM_SRAM(
        .CLK(clk),
        .CEB(~InsMemRW),
        .WEB(1'b1),
        .A(sram_addr),
        .D(sram_d),
        .BWEB(sram_bweb),
        .Q(sram_q),
        .TSEL(sram_tsel)
    );
`else
    reg [31:0] Ins_r;
    reg [31:0] memory [0:1023];
    assign Ins = Ins_r;

    always @(posedge clk) begin
        if ((rst === 1'b1) || (flush === 1'b1)) begin
            Ins_r <= 32'h0000_0013;
        end
        else if (InsMemRW) begin
            Ins_r <= memory[addr];
        end
    end
`endif
endmodule
