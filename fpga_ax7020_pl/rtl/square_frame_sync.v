`timescale 1ns/1ps

module square_frame_sync(
    input         pixel_clk,
    input         reset,
    input         frame_start,
    input  [9:0]  square_x,
    input  [9:0]  square_y,
    input  [11:0] square_rgb,
    output reg [9:0]  square_x_latched,
    output reg [9:0]  square_y_latched,
    output reg [11:0] square_rgb_latched
);
    reg [9:0] square_x_meta;
    reg [9:0] square_y_meta;
    reg [11:0] square_rgb_meta;
    reg [9:0] square_x_sync;
    reg [9:0] square_y_sync;
    reg [11:0] square_rgb_sync;

    always @(posedge pixel_clk or posedge reset) begin
        if (reset) begin
            square_x_meta <= 10'd304;
            square_y_meta <= 10'd224;
            square_rgb_meta <= 12'h0f0;
            square_x_sync <= 10'd304;
            square_y_sync <= 10'd224;
            square_rgb_sync <= 12'h0f0;
            square_x_latched <= 10'd304;
            square_y_latched <= 10'd224;
            square_rgb_latched <= 12'h0f0;
        end
        else begin
            square_x_meta <= square_x;
            square_y_meta <= square_y;
            square_rgb_meta <= square_rgb;
            square_x_sync <= square_x_meta;
            square_y_sync <= square_y_meta;
            square_rgb_sync <= square_rgb_meta;

            if (frame_start) begin
                square_x_latched <= square_x_sync;
                square_y_latched <= square_y_sync;
                square_rgb_latched <= square_rgb_sync;
            end
        end
    end
endmodule
