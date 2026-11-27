`timescale 1ns/1ps

module hdmi_square_demo(
    input        pixel_clk,
    input        tmds_clk,
    input        reset,
    input  [9:0] square_x,
    input  [9:0] square_y,
    input  [11:0] square_rgb,
    input        tile_we,
    input  [10:0] tile_addr,
    input  [3:0] tile_value,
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
    wire [7:0] tile_red;
    wire [7:0] tile_green;
    wire [7:0] tile_blue;
    wire [7:0] square_red;
    wire [7:0] square_green;
    wire [7:0] square_blue;
    wire square_hit;
    wire frame_start;
    wire [9:0] square_x_latched;
    wire [9:0] square_y_latched;
    wire [11:0] square_rgb_latched;
    wire [9:0] tmds_red;
    wire [9:0] tmds_green;
    wire [9:0] tmds_blue;

    assign frame_start = (x == 10'd0) && (y == 10'd0);

    video_timing_640x480 u_timing (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .x(x),
        .y(y),
        .active(active),
        .hsync(hsync),
        .vsync(vsync)
    );

    tile_renderer u_tile_renderer (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .tile_we(tile_we),
        .tile_addr(tile_addr),
        .tile_value(tile_value),
        .x(x),
        .y(y),
        .active(active),
        .red(tile_red),
        .green(tile_green),
        .blue(tile_blue)
    );

    square_renderer u_square_renderer (
        .x(x),
        .y(y),
        .active(active),
        .square_x(square_x_latched),
        .square_y(square_y_latched),
        .square_rgb(square_rgb_latched),
        .red(square_red),
        .green(square_green),
        .blue(square_blue),
        .hit(square_hit)
    );

    assign red = square_hit ? square_red : tile_red;
    assign green = square_hit ? square_green : tile_green;
    assign blue = square_hit ? square_blue : tile_blue;

    square_frame_sync u_square_frame_sync (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .frame_start(frame_start),
        .square_x(square_x),
        .square_y(square_y),
        .square_rgb(square_rgb),
        .square_x_latched(square_x_latched),
        .square_y_latched(square_y_latched),
        .square_rgb_latched(square_rgb_latched)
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
