`timescale 1ns/1ps

module video_square_tb;
    reg [9:0] x;
    reg [9:0] y;
    reg active;
    reg [9:0] square_x;
    reg [9:0] square_y;
    reg [11:0] square_rgb;
    wire [7:0] red;
    wire [7:0] green;
    wire [7:0] blue;

    square_renderer dut (
        .x(x),
        .y(y),
        .active(active),
        .square_x(square_x),
        .square_y(square_y),
        .square_rgb(square_rgb),
        .red(red),
        .green(green),
        .blue(blue)
    );

    task expect_rgb;
        input [7:0] er;
        input [7:0] eg;
        input [7:0] eb;
        begin
            #1;
            if (red !== er || green !== eg || blue !== eb) begin
                $display("FAIL rgb actual=%02x_%02x_%02x expected=%02x_%02x_%02x at x=%0d y=%0d",
                         red, green, blue, er, eg, eb, x, y);
                $fatal(1);
            end
        end
    endtask

    initial begin
        active = 1'b1;
        square_x = 10'd304;
        square_y = 10'd224;
        square_rgb = 12'h0f0;

        x = 10'd303;
        y = 10'd224;
        expect_rgb(8'h00, 8'h00, 8'h00);

        x = 10'd304;
        y = 10'd224;
        expect_rgb(8'h00, 8'hff, 8'h00);

        x = 10'd335;
        y = 10'd255;
        expect_rgb(8'h00, 8'hff, 8'h00);

        x = 10'd336;
        y = 10'd255;
        expect_rgb(8'h00, 8'h00, 8'h00);

        x = 10'd304;
        y = 10'd256;
        expect_rgb(8'h00, 8'h00, 8'h00);

        active = 1'b0;
        x = 10'd304;
        y = 10'd224;
        expect_rgb(8'h00, 8'h00, 8'h00);

        active = 1'b1;
        square_x = 10'd700;
        square_y = 10'd500;
        x = 10'd608;
        y = 10'd448;
        square_rgb = 12'hf00;
        expect_rgb(8'hff, 8'h00, 8'h00);

        $display("PASS video_square_tb");
        $finish;
    end
endmodule
