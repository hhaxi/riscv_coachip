`timescale 1ns/1ps

module tile_renderer(
    input        pixel_clk,
    input        reset,
    input        tile_we,
    input  [10:0] tile_addr,
    input  [3:0] tile_value,
    input  [9:0] x,
    input  [9:0] y,
    input        active,
    output reg [7:0] red,
    output reg [7:0] green,
    output reg [7:0] blue
);
    localparam TILE_WIDTH = 12;
    localparam TILE_HEIGHT = 16;
    localparam TILE_COLS = 40;
    localparam TILE_ROWS = 30;
    localparam TILE_COUNT = TILE_COLS * TILE_ROWS;
    localparam X_OFFSET = 80;

    reg [3:0] tile_mem [0:TILE_COUNT-1];
    integer reset_idx;

    wire x_in_grid = (x >= X_OFFSET) && (x < (X_OFFSET + TILE_COLS * TILE_WIDTH));
    wire y_in_grid = (y < (TILE_ROWS * TILE_HEIGHT));
    wire [9:0] grid_x = x_in_grid ? (x - X_OFFSET) : 10'd0;
    wire [5:0] tile_col = grid_x / TILE_WIDTH;
    wire [4:0] tile_row = y[8:4];
    wire tile_in_range = active && x_in_grid && y_in_grid;
    wire [10:0] pixel_tile_addr = tile_in_range ? ((tile_row * TILE_COLS) + tile_col) : 11'd0;
    wire [3:0] tile_code = tile_in_range ? tile_mem[pixel_tile_addr] : 4'd0;

    always @(posedge pixel_clk) begin
        if (reset) begin
            for (reset_idx = 0; reset_idx < TILE_COUNT; reset_idx = reset_idx + 1) begin
                tile_mem[reset_idx] <= 4'd0;
            end
        end
        else if (tile_we && (tile_addr < TILE_COUNT)) begin
            tile_mem[tile_addr] <= tile_value;
        end
    end

    always @(*) begin
        red = 8'h00;
        green = 8'h00;
        blue = 8'h00;

        case (tile_code)
            4'd1: begin
                red = 8'h10;
                green = 8'ha0;
                blue = 8'h20;
            end
            4'd2: begin
                red = 8'h00;
                green = 8'hff;
                blue = 8'h40;
            end
            4'd3: begin
                red = 8'hff;
                green = 8'h20;
                blue = 8'h20;
            end
            4'd4: begin
                red = 8'hff;
                green = 8'hff;
                blue = 8'hff;
            end
            4'd5: begin
                red = 8'hff;
                green = 8'hcc;
                blue = 8'h20;
            end
            default: begin
                red = 8'h00;
                green = 8'h00;
                blue = 8'h00;
            end
        endcase
    end
endmodule
