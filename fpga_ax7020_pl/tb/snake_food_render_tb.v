`timescale 1ns/1ps

module snake_food_render_tb;
    reg cpu_clk;
    reg pixel_clk;
    reg rst;
    reg [3:0] key_n;
    reg [9:0] x;
    reg [9:0] y;
    reg active;
    wire [3:0] led;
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
    wire [31:0] debug_pc;
    wire [7:0] red;
    wire [7:0] green;
    wire [7:0] blue;
    reg [31:0] program_words [0:2047];
    integer i;
    integer wait_count;
    reg saw_food;

    riscv_fpga u_cpu (
        .clk(cpu_clk),
        .rst(rst),
        .mmio_key_n(key_n),
        .mmio_led(led),
        .display_square_x(display_square_x),
        .display_square_y(display_square_y),
        .display_square_rgb(display_square_rgb),
        .display_tile_busy(display_tile_busy),
        .display_tile_we(display_tile_we),
        .display_tile_addr(display_tile_addr),
        .display_tile_value(display_tile_value),
        .debug_pc(debug_pc)
    );

    tile_write_cdc u_tile_write_cdc (
        .cpu_clk(cpu_clk),
        .pixel_clk(pixel_clk),
        .reset(rst),
        .cpu_we(display_tile_we),
        .cpu_addr(display_tile_addr),
        .cpu_value(display_tile_value),
        .cpu_busy(display_tile_busy),
        .pixel_we(pixel_tile_we),
        .pixel_addr(pixel_tile_addr),
        .pixel_value(pixel_tile_value)
    );

    tile_renderer u_tile_renderer (
        .pixel_clk(pixel_clk),
        .reset(rst),
        .tile_we(pixel_tile_we),
        .tile_addr(pixel_tile_addr),
        .tile_value(pixel_tile_value),
        .x(x),
        .y(y),
        .active(active),
        .red(red),
        .green(green),
        .blue(blue)
    );

    always #5 cpu_clk = ~cpu_clk;
    always #13 pixel_clk = ~pixel_clk;

    task load_program_hex;
        begin
            $readmemh("fpga_ax7020_pl/mem/program.hex", program_words);
            for (i = 0; i < 2048; i = i + 1) begin
                u_cpu.U_IM.U_IM_SRAM.mem[i] = {32'b0, program_words[i]};
                u_cpu.U_DM.U_DM_SRAM.mem[i] = 64'b0;
            end
            for (i = 0; i < 32; i = i + 1) begin
                u_cpu.U_RF.register[i] = 32'b0;
            end
            for (i = 0; i < 2048; i = i + 1) begin
                if (u_cpu.U_IM.U_IM_SRAM.mem[i][31:0] == 32'h0c000793) begin
                    u_cpu.U_IM.U_IM_SRAM.mem[i] = {32'b0, 32'h00100793};
                end
                if (u_cpu.U_IM.U_IM_SRAM.mem[i][31:0] == 32'h07f00413) begin
                    u_cpu.U_IM.U_IM_SRAM.mem[i] = {32'b0, 32'h00300413};
                end
                if (u_cpu.U_IM.U_IM_SRAM.mem[i][31:0] == 32'h1ff00393) begin
                    u_cpu.U_IM.U_IM_SRAM.mem[i] = {32'b0, 32'h00700393};
                end
            end
        end
    endtask

    task sample_food_pixel;
        input [9:0] px;
        input [9:0] py;
        begin
            x = px;
            y = py;
            active = 1'b1;
            #1;
            if (red !== 8'hff || green !== 8'h20 || blue !== 8'h20) begin
                $display("FAIL food pixel at x=%0d y=%0d is not red rgb=%02x%02x%02x pc=%08x",
                         px, py, red, green, blue, debug_pc);
                $fatal(1);
            end
        end
    endtask

    always @(posedge pixel_clk) begin
        if (rst) begin
            saw_food <= 1'b0;
        end
        else if (pixel_tile_we) begin
            if ((pixel_tile_addr == 11'd621) && (pixel_tile_value == 4'd3)) begin
                saw_food <= 1'b1;
            end
        end
    end

    initial begin
        cpu_clk = 1'b0;
        pixel_clk = 1'b0;
        rst = 1'b1;
        key_n = 4'b1111;
        x = 10'd0;
        y = 10'd0;
        active = 1'b1;
        saw_food = 1'b0;

        load_program_hex();
        repeat (8) @(posedge cpu_clk);
        rst = 1'b0;

        wait_count = 0;
        while ((!saw_food) && (wait_count < 500000)) begin
            @(posedge pixel_clk);
            wait_count = wait_count + 1;
        end
        if (wait_count >= 500000) begin
            $display("FAIL timeout waiting for food write food=%0d pc=%08x addr=%0d value=%0d",
                     saw_food, debug_pc, pixel_tile_addr, pixel_tile_value);
            $fatal(1);
        end

        sample_food_pixel(10'd337, 10'd248); // tile 621, row 15, col 21.

        $display("PASS snake_food_render_tb food red through CPU CDC renderer");
        $finish;
    end
endmodule
