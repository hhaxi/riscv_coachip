`timescale 1ns/1ps

module tile_write_cdc(
    input        cpu_clk,
    input        pixel_clk,
    input        reset,
    input        cpu_we,
    input  [10:0] cpu_addr,
    input  [3:0] cpu_value,
    output       cpu_busy,
    output reg   pixel_we,
    output reg [10:0] pixel_addr,
    output reg [3:0] pixel_value
);
    reg [10:0] cpu_addr_hold;
    reg [3:0] cpu_value_hold;
    reg cpu_req_toggle;
    reg cpu_ack_meta;
    reg cpu_ack_sync;

    reg pixel_req_meta;
    reg pixel_req_sync;
    reg pixel_req_seen;
    reg pixel_ack_toggle;

    assign cpu_busy = (cpu_req_toggle != cpu_ack_sync);

    always @(posedge cpu_clk) begin
        if (reset) begin
            cpu_addr_hold <= 11'd0;
            cpu_value_hold <= 4'd0;
            cpu_req_toggle <= 1'b0;
            cpu_ack_meta <= 1'b0;
            cpu_ack_sync <= 1'b0;
        end
        else begin
            cpu_ack_meta <= pixel_ack_toggle;
            cpu_ack_sync <= cpu_ack_meta;
            if (cpu_we && !cpu_busy) begin
                cpu_addr_hold <= cpu_addr;
                cpu_value_hold <= cpu_value;
                cpu_req_toggle <= ~cpu_req_toggle;
            end
        end
    end

    always @(posedge pixel_clk) begin
        if (reset) begin
            pixel_req_meta <= 1'b0;
            pixel_req_sync <= 1'b0;
            pixel_req_seen <= 1'b0;
            pixel_ack_toggle <= 1'b0;
            pixel_we <= 1'b0;
            pixel_addr <= 11'd0;
            pixel_value <= 4'd0;
        end
        else begin
            pixel_req_meta <= cpu_req_toggle;
            pixel_req_sync <= pixel_req_meta;
            pixel_we <= 1'b0;

            if (pixel_req_sync != pixel_req_seen) begin
                pixel_addr <= cpu_addr_hold;
                pixel_value <= cpu_value_hold;
                pixel_we <= 1'b1;
                pixel_req_seen <= pixel_req_sync;
                pixel_ack_toggle <= pixel_req_sync;
            end
        end
    end
endmodule
