`timescale 1ns/1ps

module riscv_fpga_mmio_tb;
    reg clk;
    reg rst;
    reg [3:0] key_n;
    wire [3:0] led;
    wire [9:0] display_square_x;
    wire [9:0] display_square_y;
    wire [11:0] display_square_rgb;
    wire display_tile_we;
    wire [10:0] display_tile_addr;
    wire [3:0] display_tile_value;
    wire [31:0] debug_pc;
    reg [31:0] program_words [0:2047];
    integer i;
    integer wait_count;
    reg saw_display_rgb_write;
    reg saw_border_top_left;
    reg saw_border_top_right;
    reg saw_border_bottom_left;
    reg saw_border_bottom_right;
    reg saw_snake_body_write;
    reg saw_snake_head_write;
    reg saw_snake_food_write;
    reg saw_eat_old_head_body;
    reg saw_eat_new_head;
    reg saw_tail_clear_before_score;
    reg saw_score_first;
    reg saw_new_food_after_eat;
    reg saw_snake_tail_clear;
    reg saw_snake_step_right;
    reg saw_reverse_key_sample;
    reg saw_reset_after_reverse;
    localparam SIM_FAST_DELAY = 1;

    riscv_fpga dut (
        .clk(clk),
        .rst(rst),
        .mmio_key_n(key_n),
        .mmio_led(led),
        .display_square_x(display_square_x),
        .display_square_y(display_square_y),
        .display_square_rgb(display_square_rgb),
        .display_tile_busy(1'b0),
        .display_tile_we(display_tile_we),
        .display_tile_addr(display_tile_addr),
        .display_tile_value(display_tile_value),
        .debug_pc(debug_pc)
    );

    always #5 clk = ~clk;

    task load_program_hex;
        begin
            $readmemh("fpga_ax7020_pl/mem/program.hex", program_words);
            for (i = 0; i < 2048; i = i + 1) begin
                dut.U_IM.U_IM_SRAM.mem[i] = {32'b0, program_words[i]};
            end
            if (SIM_FAST_DELAY) begin
                for (i = 0; i < 2048; i = i + 1) begin
                    if (dut.U_IM.U_IM_SRAM.mem[i][31:0] == 32'h0c000793) begin
                        dut.U_IM.U_IM_SRAM.mem[i] = {32'b0, 32'h00100793};
                    end
                    if (dut.U_IM.U_IM_SRAM.mem[i][31:0] == 32'h07f00413) begin
                        dut.U_IM.U_IM_SRAM.mem[i] = {32'b0, 32'h00300413};
                    end
                    if (dut.U_IM.U_IM_SRAM.mem[i][31:0] == 32'h1ff00393) begin
                        dut.U_IM.U_IM_SRAM.mem[i] = {32'b0, 32'h00700393};
                    end
                end
            end
        end
    endtask

    always @(posedge clk) begin
        if (rst) begin
            saw_display_rgb_write <= 1'b0;
            saw_border_top_left <= 1'b0;
            saw_border_top_right <= 1'b0;
            saw_border_bottom_left <= 1'b0;
            saw_border_bottom_right <= 1'b0;
            saw_snake_body_write <= 1'b0;
            saw_snake_head_write <= 1'b0;
            saw_snake_food_write <= 1'b0;
            saw_eat_old_head_body <= 1'b0;
            saw_eat_new_head <= 1'b0;
            saw_tail_clear_before_score <= 1'b0;
            saw_score_first <= 1'b0;
            saw_new_food_after_eat <= 1'b0;
            saw_snake_tail_clear <= 1'b0;
            saw_snake_step_right <= 1'b0;
            saw_reverse_key_sample <= 1'b0;
            saw_reset_after_reverse <= 1'b0;
        end
        else begin
            if (dut.U_DM.mmio_write_en && (dut.U_DM.ExAddr == 10'h3c6)) begin
                saw_display_rgb_write <= 1'b1;
            end
            if (display_tile_we && (display_tile_addr == 11'd0) && (display_tile_value == 4'd4)) begin
                saw_border_top_left <= 1'b1;
            end
            if (display_tile_we && (display_tile_addr == 11'd39) && (display_tile_value == 4'd4)) begin
                saw_border_top_right <= 1'b1;
            end
            if (display_tile_we && (display_tile_addr == 11'd1160) && (display_tile_value == 4'd4)) begin
                saw_border_bottom_left <= 1'b1;
            end
            if (display_tile_we && (display_tile_addr == 11'd1199) && (display_tile_value == 4'd4)) begin
                saw_border_bottom_right <= 1'b1;
            end
            if (display_tile_we && (display_tile_addr == 11'd618) && (display_tile_value == 4'd1)) begin
                saw_snake_body_write <= 1'b1;
            end
            if (display_tile_we && (display_tile_addr == 11'd620) && (display_tile_value == 4'd2)) begin
                saw_snake_head_write <= 1'b1;
            end
            if (display_tile_we && (display_tile_addr == 11'd621) && (display_tile_value == 4'd3)) begin
                saw_snake_food_write <= 1'b1;
            end
            if (display_tile_we && (display_tile_addr == 11'd618) && (display_tile_value == 4'd0)) begin
                saw_snake_tail_clear <= 1'b1;
                if (saw_snake_food_write && !saw_score_first) begin
                    saw_tail_clear_before_score <= 1'b1;
                end
            end
            if (display_tile_we && (display_tile_addr == 11'd620) && (display_tile_value == 4'd1) && saw_snake_food_write) begin
                saw_eat_old_head_body <= 1'b1;
            end
            if (display_tile_we && (display_tile_addr == 11'd621) && (display_tile_value == 4'd2)) begin
                saw_snake_step_right <= 1'b1;
                saw_eat_new_head <= 1'b1;
            end
            if (display_tile_we && (display_tile_addr == 11'd41) && (display_tile_value == 4'd5)) begin
                saw_score_first <= 1'b1;
            end
            if (display_tile_we && (display_tile_addr != 11'd621) && (display_tile_value == 4'd3) && saw_score_first) begin
                saw_new_food_after_eat <= 1'b1;
            end
            if (dut.U_DM.mmio_read_en && (dut.U_DM.ExAddr == 10'h3c1) && (dut.U_DM.mmio_rdata[3:0] == 4'd1)) begin
                saw_reverse_key_sample <= 1'b1;
            end
            if (saw_reverse_key_sample && display_tile_we && (display_tile_addr == 11'd620) && (display_tile_value == 4'd2)) begin
                saw_reset_after_reverse <= 1'b1;
            end
        end

        if ($test$plusargs("TRACE")) begin
            if (dut.U_DM.mmio_write_en || dut.U_DM.mmio_read_en || dut.U_DM.ram_write_en) begin
                $display("T=%0t pc=%08x exaddr=%03x mmio_wr=%0d mmio_rd=%0d ram_wr=%0d wd=%08x rdata=%08x led=%h x=%0d y=%0d rgb=%03x tile_we=%0d tile_addr=%0d tile_value=%0d",
                         $time, debug_pc, dut.U_DM.ExAddr, dut.U_DM.mmio_write_en,
                         dut.U_DM.mmio_read_en, dut.U_DM.ram_write_en,
                         dut.U_DM.ExPipeWD, dut.U_DM.mmio_rdata, led,
                         display_square_x, display_square_y, display_square_rgb,
                         display_tile_we, display_tile_addr, display_tile_value);
            end
            if (dut.RFWrite) begin
                $display("T=%0t RF x%0d <= %08x", $time, dut.memwb_WR, dut.WD);
            end
        end
    end

    task wait_for_initial_snake;
        begin
            wait_count = 0;
            while ((!(saw_border_top_left && saw_border_top_right &&
                      saw_border_bottom_left && saw_border_bottom_right &&
                      saw_snake_body_write && saw_snake_head_write &&
                      saw_snake_food_write)) &&
                   (wait_count < 300000)) begin
                @(posedge clk);
                wait_count = wait_count + 1;
            end
            if (wait_count >= 300000) begin
                $display("FAIL timeout waiting for initial snake border=%0d/%0d/%0d/%0d body=%0d head=%0d food=%0d pc=%08x tile_addr=%0d tile_value=%0d",
                         saw_border_top_left, saw_border_top_right,
                         saw_border_bottom_left, saw_border_bottom_right,
                         saw_snake_body_write, saw_snake_head_write,
                         saw_snake_food_write,
                         debug_pc, display_tile_addr, display_tile_value);
                $fatal(1);
            end
        end
    endtask

    task wait_for_no_reverse_reset;
        begin
            key_n = 4'b1110; // key bit 0 pressed: request left while moving right.
            wait_count = 0;
            while ((!saw_reverse_key_sample || !saw_snake_step_right) && (wait_count < 400000)) begin
                @(posedge clk);
                wait_count = wait_count + 1;
            end
            key_n = 4'b1111;
            repeat (100) @(posedge clk);
            if (wait_count >= 400000) begin
                $display("FAIL timeout waiting for reverse key sample pc=%08x", debug_pc);
                $fatal(1);
            end
            if (saw_reset_after_reverse) begin
                $display("FAIL reverse input reset the snake back to center");
                $fatal(1);
            end
        end
    endtask

    task wait_for_first_eat;
        begin
            wait_count = 0;
            while ((!(saw_eat_old_head_body && saw_eat_new_head &&
                      saw_score_first && saw_new_food_after_eat)) &&
                   (wait_count < 400000)) begin
                @(posedge clk);
                wait_count = wait_count + 1;
            end
            if (wait_count >= 400000) begin
                $display("FAIL timeout waiting for first eat old_head=%0d new_head=%0d score=%0d new_food=%0d pc=%08x tile_addr=%0d tile_value=%0d",
                         saw_eat_old_head_body, saw_eat_new_head,
                         saw_score_first, saw_new_food_after_eat,
                         debug_pc, display_tile_addr, display_tile_value);
                $fatal(1);
            end
            if (saw_tail_clear_before_score) begin
                $display("FAIL snake tail was cleared before first food growth");
                $fatal(1);
            end
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        key_n = 4'b1111;

        for (i = 0; i < 2048; i = i + 1) begin
            dut.U_IM.U_IM_SRAM.mem[i] = 64'h0000_0000_0000_0013;
            dut.U_DM.U_DM_SRAM.mem[i] = 64'b0;
        end
        for (i = 0; i < 32; i = i + 1) begin
            dut.U_RF.register[i] = 32'b0;
        end
        load_program_hex();

        repeat (5) @(posedge clk);
        rst = 1'b0;

        wait_for_initial_snake();
        if (!saw_display_rgb_write || display_square_rgb !== 12'h000) begin
            $display("FAIL square overlay was not disabled rgb=%03x wrote=%0d", display_square_rgb, saw_display_rgb_write);
            $fatal(1);
        end

        wait_for_first_eat();
        wait_for_no_reverse_reset();

        $display("PASS riscv_fpga_mmio_tb snake food/growth/score border rgb=%03x led=%h",
                 display_square_rgb, led);
        $finish;
    end
endmodule
