`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module DM(
    Addr,
    ExAddr,
    ExPipeValid,
    ExPipeEn,
    ExDMCtrl,
    ExWDSel,
    ExPipeWD,
    WD,
    clk,
    DMCtrl,
    RD,
    rst,
    PipeWD,
    PipeValid,
    PipeRFWrite,
    PipeWR,
    PipeWDSel,
    PipePCA4,
    PipeALUResult,
    memwb_valid,
    memwb_RFWrite,
    memwb_WR,
    memwb_WDSel,
    memwb_PCA4,
    memwb_ALU_result
);
    input [11:2] Addr;
    input [11:2] ExAddr;
    input ExPipeValid;
    input ExPipeEn;
    input ExDMCtrl;
    input [1:0] ExWDSel;
    input [31:0] ExPipeWD;
    input [31:0] WD;
    input clk;
    input DMCtrl;
    output [31:0] RD;

    input rst;
    input [31:0] PipeWD;
    input PipeValid;
    input PipeRFWrite;
    input [4:0] PipeWR;
    input [1:0] PipeWDSel;
    input [31:0] PipePCA4;
    input [31:0] PipeALUResult;
    output reg memwb_valid;
    output reg memwb_RFWrite;
    output reg [4:0] memwb_WR;
    output reg [1:0] memwb_WDSel;
    output reg [31:0] memwb_PCA4;
    output reg [31:0] memwb_ALU_result;
    reg [31:0] memwb_mem_data;

    wire write_en;
    wire [63:0] sram_q;
    wire [63:0] sram_d;
    wire [63:0] sram_bweb;
    wire [10:0] sram_addr;
    wire [1:0] sram_tsel;
    wire ex_mem_req;

    assign ex_mem_req = ExPipeValid && ExPipeEn &&
                        (ExDMCtrl || (ExWDSel == `WDSel_FromMEM));
    assign write_en = !rst && ExPipeValid && ExPipeEn && ExDMCtrl;
    assign sram_addr = ex_mem_req ? {1'b0, ExAddr} : {1'b0, Addr};
    assign sram_d = {32'b0, ExPipeWD};
    assign sram_bweb = write_en ? 64'hffff_ffff_0000_0000 : 64'hffff_ffff_ffff_ffff;
    assign sram_tsel = 2'b01;
    assign RD = memwb_mem_data;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            memwb_valid <= 1'b0;
            memwb_RFWrite <= 1'b0;
            memwb_WR <= 5'b0;
            memwb_WDSel <= `WDSel_FromALU;
            memwb_PCA4 <= 32'b0;
            memwb_ALU_result <= 32'b0;
            memwb_mem_data <= 32'b0;
        end
        else begin
            memwb_valid <= PipeValid;
            memwb_RFWrite <= PipeRFWrite;
            memwb_WR <= PipeWR;
            memwb_WDSel <= PipeWDSel;
            memwb_PCA4 <= PipePCA4;
            memwb_ALU_result <= PipeALUResult;
            memwb_mem_data <= sram_q[31:0];
        end
    end

    TS1N65LPLL2048X64M8 U_DM_SRAM(
        .CLK(clk),
        .CEB(~ex_mem_req),
        .WEB(~write_en),
        .A(sram_addr),
        .D(sram_d),
        .BWEB(sram_bweb),
        .Q(sram_q),
        .TSEL(sram_tsel)
    );
endmodule

