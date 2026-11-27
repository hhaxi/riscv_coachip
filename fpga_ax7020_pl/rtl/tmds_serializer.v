`timescale 1ns/1ps

module tmds_serializer(
    input        pixel_clk,
    input        tmds_clk,
    input        reset,
    input  [9:0] tmds_data,
    output       tmds_p,
    output       tmds_n
);

`ifdef XILINX_FPGA
    wire serial_data;
    wire shift1;
    wire shift2;

    OSERDESE2 #(
        .DATA_RATE_OQ("DDR"),
        .DATA_RATE_TQ("SDR"),
        .DATA_WIDTH(10),
        .SERDES_MODE("MASTER"),
        .TRISTATE_WIDTH(1)
    ) u_oserdes_master (
        .OQ(serial_data),
        .OFB(),
        .TQ(),
        .TFB(),
        .SHIFTOUT1(),
        .SHIFTOUT2(),
        .CLK(tmds_clk),
        .CLKDIV(pixel_clk),
        .D1(tmds_data[0]),
        .D2(tmds_data[1]),
        .D3(tmds_data[2]),
        .D4(tmds_data[3]),
        .D5(tmds_data[4]),
        .D6(tmds_data[5]),
        .D7(tmds_data[6]),
        .D8(tmds_data[7]),
        .OCE(1'b1),
        .RST(reset),
        .SHIFTIN1(shift1),
        .SHIFTIN2(shift2),
        .T1(1'b0),
        .T2(1'b0),
        .T3(1'b0),
        .T4(1'b0),
        .TCE(1'b0)
    );

    OSERDESE2 #(
        .DATA_RATE_OQ("DDR"),
        .DATA_RATE_TQ("SDR"),
        .DATA_WIDTH(10),
        .SERDES_MODE("SLAVE"),
        .TRISTATE_WIDTH(1)
    ) u_oserdes_slave (
        .OQ(),
        .OFB(),
        .TQ(),
        .TFB(),
        .SHIFTOUT1(shift1),
        .SHIFTOUT2(shift2),
        .CLK(tmds_clk),
        .CLKDIV(pixel_clk),
        .D1(1'b0),
        .D2(1'b0),
        .D3(tmds_data[8]),
        .D4(tmds_data[9]),
        .D5(1'b0),
        .D6(1'b0),
        .D7(1'b0),
        .D8(1'b0),
        .OCE(1'b1),
        .RST(reset),
        .SHIFTIN1(1'b0),
        .SHIFTIN2(1'b0),
        .T1(1'b0),
        .T2(1'b0),
        .T3(1'b0),
        .T4(1'b0),
        .TCE(1'b0)
    );

    OBUFDS #(
        .IOSTANDARD("TMDS_33")
    ) u_obufds (
        .I(serial_data),
        .O(tmds_p),
        .OB(tmds_n)
    );
`else
    reg [3:0] bit_index = 4'd0;
    reg serial_data = 1'b0;

    always @(posedge tmds_clk or posedge reset) begin
        if (reset) begin
            bit_index <= 4'd0;
            serial_data <= 1'b0;
        end
        else begin
            serial_data <= tmds_data[bit_index];
            if (bit_index == 4'd9) begin
                bit_index <= 4'd0;
            end
            else begin
                bit_index <= bit_index + 4'd1;
            end
        end
    end

    assign tmds_p = serial_data;
    assign tmds_n = ~serial_data;
`endif

endmodule
