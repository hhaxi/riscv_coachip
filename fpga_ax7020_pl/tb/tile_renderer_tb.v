`timescale 1ns/1ps

module tile_renderer_tb;
    reg pixel_clk;
    reg reset;
    reg tile_we;
    reg [10:0] tile_addr;
    reg [3:0] tile_value;
    reg [9:0] x;
    reg [9:0] y;
    reg active;
    wire [7:0] red;
    wire [7:0] green;
    wire [7:0] blue;

    tile_renderer dut (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .tile_we(tile_we),
        .tile_addr(tile_addr),
        .tile_value(tile_value),
        .x(x),
        .y(y),
        .active(active),
        .red(red),
        .green(green),
        .blue(blue)
    );

    always #10 pixel_clk = ~pixel_clk;

    task write_tile;
        input [10:0] addr;
        input [3:0] value;
        begin
            @(negedge pixel_clk);
            tile_addr = addr;
            tile_value = value;
            tile_we = 1'b1;
            @(negedge pixel_clk);
            tile_we = 1'b0;
            tile_addr = 11'd0;
            tile_value = 4'd0;
        end
    endtask

    task sample_pixel;
        input [9:0] px;
        input [9:0] py;
        begin
            x = px;
            y = py;
            active = 1'b1;
            #1;
        end
    endtask

    initial begin
        pixel_clk = 1'b0;
        reset = 1'b1;
        tile_we = 1'b0;
        tile_addr = 11'd0;
        tile_value = 4'd0;
        x = 10'd0;
        y = 10'd0;
        active = 1'b0;

        repeat (3) @(posedge pixel_clk);
        reset = 1'b0;
        @(posedge pixel_clk);

        sample_pixel(10'd325, 10'd248); // centered 12x16 tile: row 15, col 20, addr 620.
        if (red !== 8'h00 || green !== 8'h00 || blue !== 8'h00) begin
            $display("FAIL reset tile not black rgb=%02x%02x%02x", red, green, blue);
            $fatal(1);
        end

        write_tile(11'd620, 4'd2);
        sample_pixel(10'd325, 10'd248);
        if (red !== 8'h00 || green !== 8'hff || blue !== 8'h40) begin
            $display("FAIL head tile color rgb=%02x%02x%02x", red, green, blue);
            $fatal(1);
        end
        sample_pixel(10'd331, 10'd248);
        if (red !== 8'h00 || green !== 8'hff || blue !== 8'h40) begin
            $display("FAIL head tile right edge color rgb=%02x%02x%02x", red, green, blue);
            $fatal(1);
        end
        sample_pixel(10'd332, 10'd248);
        if (red !== 8'h00 || green !== 8'h00 || blue !== 8'h00) begin
            $display("FAIL tile width should be 12 pixels after aspect compensation rgb=%02x%02x%02x", red, green, blue);
            $fatal(1);
        end

        write_tile(11'd350, 4'd3);
        sample_pixel(10'd445, 10'd136);
        if (red !== 8'hff || green !== 8'h20 || blue !== 8'h20) begin
            $display("FAIL food tile color rgb=%02x%02x%02x", red, green, blue);
            $fatal(1);
        end

        write_tile(11'd0, 4'd4);
        sample_pixel(10'd85, 10'd8);
        if (red !== 8'hff || green !== 8'hff || blue !== 8'hff) begin
            $display("FAIL border tile should be white rgb=%02x%02x%02x", red, green, blue);
            $fatal(1);
        end

        write_tile(11'd41, 4'd5);
        sample_pixel(10'd97, 10'd24);
        if (red !== 8'hff || green !== 8'hcc || blue !== 8'h20) begin
            $display("FAIL score tile should be yellow rgb=%02x%02x%02x", red, green, blue);
            $fatal(1);
        end

        active = 1'b0;
        #1;
        if (red !== 8'h00 || green !== 8'h00 || blue !== 8'h00) begin
            $display("FAIL inactive pixel not black rgb=%02x%02x%02x", red, green, blue);
            $fatal(1);
        end

        $display("PASS tile_renderer_tb");
        $finish;
    end
endmodule
