`timescale 1ns/1ps

module tile_write_cdc_tb;
    reg cpu_clk;
    reg pixel_clk;
    reg reset;
    reg cpu_we;
    reg [10:0] cpu_addr;
    reg [3:0] cpu_value;
    wire cpu_busy;
    wire pixel_we;
    wire [10:0] pixel_addr;
    wire [3:0] pixel_value;
    integer wait_count;
    integer pulse_count;

    tile_write_cdc dut (
        .cpu_clk(cpu_clk),
        .pixel_clk(pixel_clk),
        .reset(reset),
        .cpu_we(cpu_we),
        .cpu_addr(cpu_addr),
        .cpu_value(cpu_value),
        .cpu_busy(cpu_busy),
        .pixel_we(pixel_we),
        .pixel_addr(pixel_addr),
        .pixel_value(pixel_value)
    );

    always #5 cpu_clk = ~cpu_clk;
    always #13 pixel_clk = ~pixel_clk;

    task issue_cpu_write;
        input [10:0] addr;
        input [3:0] value;
        begin
            wait_count = 0;
            while (cpu_busy && wait_count < 100) begin
                @(posedge cpu_clk);
                wait_count = wait_count + 1;
            end
            if (wait_count >= 100) begin
                $display("FAIL busy did not clear before write");
                $fatal(1);
            end

            @(negedge cpu_clk);
            cpu_addr = addr;
            cpu_value = value;
            cpu_we = 1'b1;
            @(negedge cpu_clk);
            cpu_we = 1'b0;
        end
    endtask

    task expect_pixel_write;
        input [10:0] addr;
        input [3:0] value;
        begin
            wait_count = 0;
            while (!pixel_we && wait_count < 100) begin
                @(posedge pixel_clk);
                wait_count = wait_count + 1;
            end
            if (wait_count >= 100) begin
                $display("FAIL timeout waiting for pixel write addr=%0d value=%0d", addr, value);
                $fatal(1);
            end
            if (pixel_addr !== addr || pixel_value !== value) begin
                $display("FAIL pixel write mismatch got addr=%0d value=%0d expected addr=%0d value=%0d",
                         pixel_addr, pixel_value, addr, value);
                $fatal(1);
            end
        end
    endtask

    always @(posedge pixel_clk) begin
        if (reset) begin
            pulse_count <= 0;
        end
        else if (pixel_we) begin
            pulse_count <= pulse_count + 1;
        end
    end

    initial begin
        cpu_clk = 1'b0;
        pixel_clk = 1'b0;
        reset = 1'b1;
        cpu_we = 1'b0;
        cpu_addr = 9'd0;
        cpu_value = 4'd0;
        pulse_count = 0;

        repeat (5) @(posedge cpu_clk);
        reset = 1'b0;

        issue_cpu_write(9'd147, 4'd2);
        expect_pixel_write(9'd147, 4'd2);
        issue_cpu_write(9'd148, 4'd3);
        expect_pixel_write(9'd148, 4'd3);

        repeat (10) @(posedge pixel_clk);
        if (pulse_count !== 2) begin
            $display("FAIL expected 2 pixel write pulses, got %0d", pulse_count);
            $fatal(1);
        end

        $display("PASS tile_write_cdc_tb");
        $finish;
    end
endmodule
