`timescale 1ns/1ps

module video_colorbar_tb;
    reg clk;
    reg rst;
    wire [9:0] x;
    wire [9:0] y;
    wire active;
    wire hsync;
    wire vsync;
    wire [7:0] red;
    wire [7:0] green;
    wire [7:0] blue;

    reg enc_de;
    reg enc_c0;
    reg enc_c1;
    reg [7:0] enc_data;
    wire [9:0] enc_out;

    integer timeout;

    video_timing_640x480 u_timing (
        .pixel_clk(clk),
        .reset(rst),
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

    tmds_encoder u_encoder (
        .pixel_clk(clk),
        .reset(rst),
        .de(enc_de),
        .c0(enc_c0),
        .c1(enc_c1),
        .data(enc_data),
        .tmds(enc_out)
    );

    always #5 clk = ~clk;

    task wait_xy;
        input [9:0] wx;
        input [9:0] wy;
        begin
            timeout = 0;
            while ((x !== wx || y !== wy) && timeout < 1000000) begin
                @(posedge clk);
                #1;
                timeout = timeout + 1;
            end
            if (timeout >= 1000000) begin
                $display("FAIL timeout waiting for x=%0d y=%0d, actual x=%0d y=%0d", wx, wy, x, y);
                $fatal(1);
            end
        end
    endtask

    task expect_rgb;
        input [7:0] er;
        input [7:0] eg;
        input [7:0] eb;
        begin
            if (red !== er || green !== eg || blue !== eb) begin
                $display("FAIL rgb actual=%02x_%02x_%02x expected=%02x_%02x_%02x at x=%0d y=%0d",
                         red, green, blue, er, eg, eb, x, y);
                $fatal(1);
            end
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        enc_de = 1'b0;
        enc_c0 = 1'b0;
        enc_c1 = 1'b0;
        enc_data = 8'h00;

        repeat (4) @(posedge clk);
        rst = 1'b0;
        #1;

        enc_de = 1'b0;
        enc_c1 = 1'b0;
        enc_c0 = 1'b0;
        @(posedge clk);
        #1;
        if (enc_out !== 10'b1101010100) begin
            $display("FAIL TMDS ctrl 00 actual=%010b", enc_out);
            $fatal(1);
        end

        enc_c0 = 1'b1;
        @(posedge clk);
        #1;
        if (enc_out !== 10'b0010101011) begin
            $display("FAIL TMDS ctrl 01 actual=%010b", enc_out);
            $fatal(1);
        end

        wait_xy(10'd10, 10'd0);
        if (!active) begin
            $display("FAIL active low inside visible area");
            $fatal(1);
        end
        expect_rgb(8'hff, 8'hff, 8'hff);

        wait_xy(10'd100, 10'd0);
        expect_rgb(8'hff, 8'hff, 8'h00);

        wait_xy(10'd180, 10'd0);
        expect_rgb(8'h00, 8'hff, 8'hff);

        wait_xy(10'd640, 10'd0);
        if (active) begin
            $display("FAIL active high outside visible area");
            $fatal(1);
        end

        wait_xy(10'd656, 10'd0);
        if (hsync !== 1'b0) begin
            $display("FAIL hsync should be active low at sync start");
            $fatal(1);
        end

        wait_xy(10'd752, 10'd0);
        if (hsync !== 1'b1) begin
            $display("FAIL hsync should return high after sync");
            $fatal(1);
        end

        wait_xy(10'd0, 10'd1);
        if (!active || y !== 10'd1) begin
            $display("FAIL did not advance to second visible line");
            $fatal(1);
        end

        $display("PASS video_colorbar_tb");
        $finish;
    end
endmodule
