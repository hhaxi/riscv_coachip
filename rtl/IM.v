`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
module IM(clk, InsMemRW, FetchEn, addr, Ins);
    input clk;
    input InsMemRW;
    input FetchEn;
    input [11:2] addr;
    output [31:0] Ins;
    wire fetch_en_int;

    assign fetch_en_int = (FetchEn === 1'b0) ? 1'b0 : 1'b1;

`ifdef USE_CONTEST_SRAM
    reg [31:0] Ins_r;
    wire [63:0] sram_q;
    wire [63:0] sram_d;
    wire [63:0] sram_bweb;
    wire [10:0] sram_addr;
    wire [1:0] sram_tsel;

    assign sram_d = 64'b0;
    assign sram_bweb = 64'hffff_ffff_ffff_ffff;
    assign sram_addr = {1'b0, addr};
    assign sram_tsel = 2'b01;
//    assign Ins = fetch_en_int ? sram_q[31:0] : Ins_r;
    assign Ins = sram_q[31:0];
    always @(posedge clk) begin
        if (InsMemRW && fetch_en_int) begin
            Ins_r <= sram_q[31:0];
        end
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
        if (InsMemRW && fetch_en_int) begin
            Ins_r <= memory[addr];
        end
    end
`endif
endmodule
