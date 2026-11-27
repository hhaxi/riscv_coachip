`timescale 1ns/1ps

module hdmi_colorbar(
    input        pixel_clk,
    input        tmds_clk,
    input        reset,
    output       TMDS_clk_p,
    output       TMDS_clk_n,
    output [2:0] TMDS_data_p,
    output [2:0] TMDS_data_n
);
    wire [9:0] x;
    wire [9:0] y;
    wire active;
    wire hsync;
    wire vsync;
    wire [7:0] red;
    wire [7:0] green;
    wire [7:0] blue;
    wire [9:0] tmds_red;
    wire [9:0] tmds_green;
    wire [9:0] tmds_blue;

    video_timing_640x480 u_timing (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .x(x),
        .y(y),
        .active(active),
        .hsync(hsync),
        .vsync(vsync)
    );

    color_bar u_color_bar (
        .x(x),
        .y(y),
        .active(active),
        .red(red),
        .green(green),
        .blue(blue)
    );

    tmds_encoder u_tmds_blue (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .de(active),
        .c0(hsync),
        .c1(vsync),
        .data(blue),
        .tmds(tmds_blue)
    );

    tmds_encoder u_tmds_green (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .de(active),
        .c0(1'b0),
        .c1(1'b0),
        .data(green),
        .tmds(tmds_green)
    );

    tmds_encoder u_tmds_red (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .de(active),
        .c0(1'b0),
        .c1(1'b0),
        .data(red),
        .tmds(tmds_red)
    );

    tmds_serializer u_tmds_clk (
        .pixel_clk(pixel_clk),
        .tmds_clk(tmds_clk),
        .reset(reset),
        .tmds_data(10'b0000011111),
        .tmds_p(TMDS_clk_p),
        .tmds_n(TMDS_clk_n)
    );

    tmds_serializer u_tmds_data0 (
        .pixel_clk(pixel_clk),
        .tmds_clk(tmds_clk),
        .reset(reset),
        .tmds_data(tmds_blue),
        .tmds_p(TMDS_data_p[0]),
        .tmds_n(TMDS_data_n[0])
    );

    tmds_serializer u_tmds_data1 (
        .pixel_clk(pixel_clk),
        .tmds_clk(tmds_clk),
        .reset(reset),
        .tmds_data(tmds_green),
        .tmds_p(TMDS_data_p[1]),
        .tmds_n(TMDS_data_n[1])
    );

    tmds_serializer u_tmds_data2 (
        .pixel_clk(pixel_clk),
        .tmds_clk(tmds_clk),
        .reset(reset),
        .tmds_data(tmds_red),
        .tmds_p(TMDS_data_p[2]),
        .tmds_n(TMDS_data_n[2])
    );
endmodule
