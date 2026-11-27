`include "ctrl_signal_def.v"
module DM(Addr, WD, clk, DMCtrl, RD, PipeMode, StoreWD, ALUResultFull, ALUResultWB);
    input [11:2] Addr;
    input [31:0] WD;
    input clk;
    input DMCtrl;
    output [31:0] RD;
    input PipeMode;
    input [31:0] StoreWD;
    input [31:0] ALUResultFull;
    output reg [31:0] ALUResultWB;

    reg [31:0] store_wd_mem;
    wire [31:0] dm_write_data;

    assign dm_write_data = (PipeMode === 1'b1) ? store_wd_mem : WD;

    always @(posedge clk) begin
        ALUResultWB <= (PipeMode === 1'b1) ? ALUResultFull : {20'b0, Addr, 2'b0};
        if (PipeMode === 1'b1) begin
            store_wd_mem <= StoreWD;
        end
        else begin
            store_wd_mem <= WD;
        end
    end

`ifdef USE_CONTEST_SRAM
    wire [63:0] sram_q;
    wire [63:0] sram_d;
    wire [63:0] sram_bweb;
    wire [10:0] sram_addr;
    wire [1:0] sram_tsel;

    assign sram_addr = {1'b0, Addr};
    assign sram_d = {32'b0, dm_write_data};
    assign sram_bweb = DMCtrl ? 64'hffff_ffff_0000_0000 : 64'hffff_ffff_ffff_ffff;
    assign sram_tsel = 2'b01;
    assign RD = sram_q[31:0];

    TS1N65LPLL2048X64M8 U_DM_SRAM(
        .CLK(clk),
        .CEB(1'b0),
        .WEB(~DMCtrl),
        .A(sram_addr),
        .D(sram_d),
        .BWEB(sram_bweb),
        .Q(sram_q),
        .TSEL(sram_tsel)
    );
`else
    reg [31:0] RD_r;
    reg [31:0] memory [0:1023];
    assign RD = RD_r;

    always @(posedge clk) begin
        if (DMCtrl) begin
            memory[Addr] <= dm_write_data;
        end
        else begin
            RD_r <= memory[Addr];
        end
    end
`endif
endmodule
