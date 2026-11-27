`timescale 1ns/1ps

module square_renderer(
    input  [9:0] x,
    input  [9:0] y,
    input        active,
    input  [9:0] square_x,
    input  [9:0] square_y,
    input  [11:0] square_rgb,
    output reg [7:0] red,
    output reg [7:0] green,
    output reg [7:0] blue,
    output       hit
);
    localparam SQUARE_SIZE = 32;

    wire [9:0] safe_square_x = (square_x > 10'd608) ? 10'd608 : square_x;
    wire [9:0] safe_square_y = (square_y > 10'd448) ? 10'd448 : square_y;
    wire square_visible = (square_rgb != 12'h000);
    wire in_square = active && square_visible &&
                     (x >= safe_square_x) &&
                     (x < safe_square_x + SQUARE_SIZE) &&
                     (y >= safe_square_y) &&
                     (y < safe_square_y + SQUARE_SIZE);

    assign hit = in_square;

    always @(*) begin
        red = 8'h00;
        green = 8'h00;
        blue = 8'h00;

        if (in_square) begin
            red = {square_rgb[11:8], square_rgb[11:8]};
            green = {square_rgb[7:4], square_rgb[7:4]};
            blue = {square_rgb[3:0], square_rgb[3:0]};
        end
    end
endmodule
