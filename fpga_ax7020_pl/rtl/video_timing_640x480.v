`timescale 1ns/1ps

module video_timing_640x480(
    input        pixel_clk,
    input        reset,
    output [9:0] x,
    output [9:0] y,
    output       active,
    output       hsync,
    output       vsync
);
    localparam H_VISIBLE = 640;
    localparam H_FRONT   = 16;
    localparam H_SYNC    = 96;
    localparam H_BACK    = 48;
    localparam H_TOTAL   = 800;

    localparam V_VISIBLE = 480;
    localparam V_FRONT   = 10;
    localparam V_SYNC    = 2;
    localparam V_BACK    = 33;
    localparam V_TOTAL   = 525;

    reg [9:0] h_count = 10'd0;
    reg [9:0] v_count = 10'd0;

    assign x = h_count;
    assign y = v_count;
    assign active = (h_count < H_VISIBLE) && (v_count < V_VISIBLE);
    assign hsync = ~((h_count >= H_VISIBLE + H_FRONT) &&
                     (h_count <  H_VISIBLE + H_FRONT + H_SYNC));
    assign vsync = ~((v_count >= V_VISIBLE + V_FRONT) &&
                     (v_count <  V_VISIBLE + V_FRONT + V_SYNC));

    always @(posedge pixel_clk or posedge reset) begin
        if (reset) begin
            h_count <= 10'd0;
            v_count <= 10'd0;
        end
        else if (h_count == H_TOTAL - 1) begin
            h_count <= 10'd0;
            if (v_count == V_TOTAL - 1) begin
                v_count <= 10'd0;
            end
            else begin
                v_count <= v_count + 10'd1;
            end
        end
        else begin
            h_count <= h_count + 10'd1;
        end
    end
endmodule
