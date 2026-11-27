`timescale 1ns / 1ps
`include "ctrl_signal_def.v"
`include "instruction_def.v"

module IM(
    input clk,
    input rst,
    input InsMemRW,
    input PCWrite,
    input [11:2] addr,
    output [31:0] Ins
);
    localparam [31:0] PIPELINE_NOP = 32'h0000_0013;

    wire read_en;
    wire sram_req;
    wire [63:0] sram_q;
    wire [63:0] sram_d;
    wire [63:0] sram_bweb;
    wire [10:0] sram_addr;
    wire [1:0] sram_tsel;
    reg read_valid;
    reg hold_valid;
    reg [31:0] hold_ins;

    assign read_en = !rst && InsMemRW && PCWrite;
    assign sram_req = InsMemRW && PCWrite;
    assign sram_d = 64'b0;
    assign sram_bweb = 64'hffff_ffff_ffff_ffff;
    assign sram_addr = {1'b0, addr};
    assign sram_tsel = 2'b01;
    assign Ins = hold_valid ? hold_ins :
                 (read_valid ? sram_q[31:0] : PIPELINE_NOP);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            read_valid <= 1'b1;
            hold_valid <= 1'b0;
            hold_ins <= PIPELINE_NOP;
        end
        else begin
            if (read_en) begin
                read_valid <= 1'b1;
                hold_valid <= 1'b0;
            end
            else if (read_valid && !hold_valid) begin
                hold_valid <= 1'b1;
                hold_ins <= sram_q[31:0];
            end
        end
    end

    TS1N65LPLL2048X64M8 U_IM_SRAM(
        .CLK(clk),
        .CEB(~sram_req),
        .WEB(1'b1),
        .A(sram_addr),
        .D(sram_d),
        .BWEB(sram_bweb),
        .Q(sram_q),
        .TSEL(sram_tsel)
    );
endmodule


