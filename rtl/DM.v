`include "ctrl_signal_def.v"
module DM(
    Addr,
    WD,
    clk,
    DMCtrl,
    RD,
    rst,
    PipeAddr,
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
    input [31:0] WD;
    input clk;
    input DMCtrl;
    output [31:0] RD;

    input rst;
    input [11:2] PipeAddr;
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

    wire [11:2] actual_addr;
    wire [31:0] actual_wd;
    wire pipe_load;
    wire rst_int;
    wire use_pipe_addr;
    wire use_pipe_wd;
    wire pipe_valid_int;

    assign rst_int = (rst === 1'b1);
    assign use_pipe_addr = (PipeAddr !== {10{1'bz}});
    assign use_pipe_wd = (PipeWD !== {32{1'bz}});
    assign pipe_valid_int = (PipeValid === 1'b1) ? 1'b1 : 1'b0;
    assign actual_addr = use_pipe_addr ? PipeAddr : Addr;
    assign actual_wd = use_pipe_wd ? PipeWD : WD;
    assign pipe_load = pipe_valid_int ? (PipeWDSel == `WDSel_FromMEM) : (!DMCtrl);

`ifdef USE_CONTEST_SRAM
    wire [63:0] sram_q;
    wire [63:0] sram_d;
    wire [63:0] sram_bweb;
    wire [10:0] sram_addr;
    wire [1:0] sram_tsel;

    assign sram_addr = {1'b0, actual_addr};
    assign sram_d = {32'b0, actual_wd};
    assign sram_bweb = DMCtrl ? 64'hffff_ffff_0000_0000 : 64'hffff_ffff_ffff_ffff;
    assign sram_tsel = 2'b01;
    assign RD = sram_q[31:0];

    always @(posedge clk or posedge rst) begin
        if (rst_int) begin
            memwb_valid <= 1'b0;
            memwb_RFWrite <= 1'b0;
            memwb_WR <= 5'b0;
            memwb_WDSel <= `WDSel_FromALU;
            memwb_PCA4 <= 32'b0;
            memwb_ALU_result <= 32'b0;
        end
        else begin
            memwb_valid <= pipe_valid_int;
            memwb_RFWrite <= (PipeRFWrite === 1'b1) ? 1'b1 : 1'b0;
            memwb_WR <= (PipeWR === {5{1'bz}}) ? 5'b0 : PipeWR;
            memwb_WDSel <= (PipeWDSel === {2{1'bz}}) ? `WDSel_FromALU : PipeWDSel;
            memwb_PCA4 <= (PipePCA4 === {32{1'bz}}) ? 32'b0 : PipePCA4;
            memwb_ALU_result <= (PipeALUResult === {32{1'bz}}) ? 32'b0 : PipeALUResult;
        end
    end

    TS1N65LPLL2048X64M8 U_DM_SRAM(
        .CLK(clk),
        .CEB(~(DMCtrl || pipe_load)),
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

    always @(posedge clk or posedge rst) begin
        if (rst_int) begin
            RD_r <= 32'b0;
            memwb_valid <= 1'b0;
            memwb_RFWrite <= 1'b0;
            memwb_WR <= 5'b0;
            memwb_WDSel <= `WDSel_FromALU;
            memwb_PCA4 <= 32'b0;
            memwb_ALU_result <= 32'b0;
        end
        else begin
            if (DMCtrl) begin
                memory[actual_addr] <= actual_wd;
            end
            else if (pipe_load) begin
                RD_r <= memory[actual_addr];
            end

            memwb_valid <= pipe_valid_int;
            memwb_RFWrite <= (PipeRFWrite === 1'b1) ? 1'b1 : 1'b0;
            memwb_WR <= (PipeWR === {5{1'bz}}) ? 5'b0 : PipeWR;
            memwb_WDSel <= (PipeWDSel === {2{1'bz}}) ? `WDSel_FromALU : PipeWDSel;
            memwb_PCA4 <= (PipePCA4 === {32{1'bz}}) ? 32'b0 : PipePCA4;
            memwb_ALU_result <= (PipeALUResult === {32{1'bz}}) ? 32'b0 : PipeALUResult;
        end
    end
`endif
endmodule
