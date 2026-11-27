`timescale 1ns/1ps

module fpga_top(
    input        sys_clk,
    input  [3:0] key_n,
    output [3:0] led_n,
    output       TMDS_clk_p,
    output       TMDS_clk_n,
    output [2:0] TMDS_data_p,
    output [2:0] TMDS_data_n,
    output       hdmi_oen
);
    reg [15:0] por_shift = 16'b0;
    reg [25:0] heartbeat = 26'b0;
    reg [3:0] key_meta = 4'hf;
    reg [3:0] key_sync = 4'hf;

    wire por_done = &por_shift;
    wire board_rst = !por_done;
    wire cpu_rst;
    wire [3:0] cpu_led;
    wire [31:0] cpu_debug_pc;
    wire [9:0] display_square_x;
    wire [9:0] display_square_y;
    wire [11:0] display_square_rgb;
    wire display_tile_busy;
    wire display_tile_we;
    wire [10:0] display_tile_addr;
    wire [3:0] display_tile_value;
    wire pixel_tile_we;
    wire [10:0] pixel_tile_addr;
    wire [3:0] pixel_tile_value;
    wire pixel_clk;
    wire tmds_clk;
    wire video_locked;
    wire video_rst;

    assign cpu_rst = board_rst || !video_locked;
    assign video_rst = cpu_rst || !video_locked;

    always @(posedge sys_clk) begin
        if (!por_done) begin
            por_shift <= {por_shift[14:0], 1'b1};
        end
        heartbeat <= heartbeat + 26'd1;
        key_meta <= key_n;
        key_sync <= key_meta;
    end

    // Local FPGA derivative generated from ../riscv.v; original CPU RTL stays untouched.
    riscv_fpga u_cpu (
        .clk(sys_clk),
        .rst(cpu_rst),
        .mmio_key_n(key_sync),
        .mmio_led(cpu_led),
        .display_square_x(display_square_x),
        .display_square_y(display_square_y),
        .display_square_rgb(display_square_rgb),
        .display_tile_busy(display_tile_busy),
        .display_tile_we(display_tile_we),
        .display_tile_addr(display_tile_addr),
        .display_tile_value(display_tile_value),
        .debug_pc(cpu_debug_pc)
    );

    // AX7020 user LEDs are active-low.
    assign led_n = ~cpu_led;

    // HDMI output enable is active-low on the AX7020 reference design.
    assign hdmi_oen = 1'b0;

    video_clock_gen u_video_clock_gen (
        .sys_clk(sys_clk),
        .reset(board_rst),
        .pixel_clk(pixel_clk),
        .tmds_clk(tmds_clk),
        .locked(video_locked)
    );

    tile_write_cdc u_tile_write_cdc (
        .cpu_clk(sys_clk),
        .pixel_clk(pixel_clk),
        .reset(cpu_rst),
        .cpu_we(display_tile_we),
        .cpu_addr(display_tile_addr),
        .cpu_value(display_tile_value),
        .cpu_busy(display_tile_busy),
        .pixel_we(pixel_tile_we),
        .pixel_addr(pixel_tile_addr),
        .pixel_value(pixel_tile_value)
    );

    hdmi_square_demo u_hdmi_square_demo (
        .pixel_clk(pixel_clk),
        .tmds_clk(tmds_clk),
        .reset(video_rst),
        .square_x(display_square_x),
        .square_y(display_square_y),
        .square_rgb(display_square_rgb),
        .tile_we(pixel_tile_we),
        .tile_addr(pixel_tile_addr),
        .tile_value(pixel_tile_value),
        .TMDS_clk_p(TMDS_clk_p),
        .TMDS_clk_n(TMDS_clk_n),
        .TMDS_data_p(TMDS_data_p),
        .TMDS_data_n(TMDS_data_n)
    );
endmodule
