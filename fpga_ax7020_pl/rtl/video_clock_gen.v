`timescale 1ns/1ps

module video_clock_gen(
    input  sys_clk,
    input  reset,
    output pixel_clk,
    output tmds_clk,
    output locked
);

`ifdef XILINX_FPGA
    wire clkfb_unbuf;
    wire clkfb;
    wire pixel_clk_unbuf;
    wire tmds_clk_unbuf;
    wire mmcm_locked;

    MMCME2_BASE #(
        .BANDWIDTH("OPTIMIZED"),
        .CLKIN1_PERIOD(20.000),
        .DIVCLK_DIVIDE(1),
        .CLKFBOUT_MULT_F(15.000),
        .CLKFBOUT_PHASE(0.000),
        .CLKOUT0_DIVIDE_F(30.0),
        .CLKOUT0_PHASE(0.000),
        .CLKOUT0_DUTY_CYCLE(0.500),
        .CLKOUT1_DIVIDE(6),
        .CLKOUT1_PHASE(0.000),
        .CLKOUT1_DUTY_CYCLE(0.500)
    ) u_mmcm (
        .CLKIN1(sys_clk),
        .CLKFBIN(clkfb),
        .RST(reset),
        .PWRDWN(1'b0),
        .CLKFBOUT(clkfb_unbuf),
        .CLKFBOUTB(),
        .CLKOUT0(pixel_clk_unbuf),
        .CLKOUT0B(),
        .CLKOUT1(tmds_clk_unbuf),
        .CLKOUT1B(),
        .CLKOUT2(),
        .CLKOUT2B(),
        .CLKOUT3(),
        .CLKOUT3B(),
        .CLKOUT4(),
        .CLKOUT5(),
        .CLKOUT6(),
        .LOCKED(mmcm_locked)
    );

    BUFG u_clkfb_buf (
        .I(clkfb_unbuf),
        .O(clkfb)
    );

    BUFG u_pixel_clk_buf (
        .I(pixel_clk_unbuf),
        .O(pixel_clk)
    );

    BUFG u_tmds_clk_buf (
        .I(tmds_clk_unbuf),
        .O(tmds_clk)
    );

    assign locked = mmcm_locked;
`else
    reg pixel_div = 1'b0;

    always @(posedge sys_clk or posedge reset) begin
        if (reset) begin
            pixel_div <= 1'b0;
        end
        else begin
            pixel_div <= ~pixel_div;
        end
    end

    assign pixel_clk = pixel_div;
    assign tmds_clk = sys_clk;
    assign locked = !reset;
`endif

endmodule
