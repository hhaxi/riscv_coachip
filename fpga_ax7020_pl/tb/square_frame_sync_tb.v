`timescale 1ns/1ps

module square_frame_sync_tb;
    reg clk;
    reg rst;
    reg frame_start;
    reg [9:0] square_x;
    reg [9:0] square_y;
    reg [11:0] square_rgb;
    wire [9:0] square_x_latched;
    wire [9:0] square_y_latched;
    wire [11:0] square_rgb_latched;

    square_frame_sync dut (
        .pixel_clk(clk),
        .reset(rst),
        .frame_start(frame_start),
        .square_x(square_x),
        .square_y(square_y),
        .square_rgb(square_rgb),
        .square_x_latched(square_x_latched),
        .square_y_latched(square_y_latched),
        .square_rgb_latched(square_rgb_latched)
    );

    always #5 clk = ~clk;

    task pulse_frame_start;
        begin
            frame_start = 1'b1;
            @(posedge clk);
            frame_start = 1'b0;
            @(posedge clk);
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        frame_start = 1'b0;
        square_x = 10'd304;
        square_y = 10'd224;
        square_rgb = 12'h0f0;

        repeat (3) @(posedge clk);
        rst = 1'b0;
        repeat (3) @(posedge clk);

        square_x = 10'd100;
        square_y = 10'd120;
        square_rgb = 12'hf00;
        repeat (3) @(posedge clk);

        if (square_x_latched !== 10'd304 || square_y_latched !== 10'd224 || square_rgb_latched !== 12'h0f0) begin
            $display("FAIL latched values changed before frame_start");
            $fatal(1);
        end

        pulse_frame_start();

        if (square_x_latched !== 10'd100 || square_y_latched !== 10'd120 || square_rgb_latched !== 12'hf00) begin
            $display("FAIL latched values did not update at frame_start x=%0d y=%0d rgb=%03x",
                     square_x_latched, square_y_latched, square_rgb_latched);
            $fatal(1);
        end

        square_x = 10'd200;
        square_y = 10'd220;
        square_rgb = 12'h00f;
        repeat (3) @(posedge clk);

        if (square_x_latched !== 10'd100 || square_y_latched !== 10'd120 || square_rgb_latched !== 12'hf00) begin
            $display("FAIL latched values changed mid-frame");
            $fatal(1);
        end

        pulse_frame_start();

        if (square_x_latched !== 10'd200 || square_y_latched !== 10'd220 || square_rgb_latched !== 12'h00f) begin
            $display("FAIL second frame update mismatch x=%0d y=%0d rgb=%03x",
                     square_x_latched, square_y_latched, square_rgb_latched);
            $fatal(1);
        end

        $display("PASS square_frame_sync_tb");
        $finish;
    end
endmodule
