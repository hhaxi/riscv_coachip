`timescale 1ns/1ps

module tmds_encoder(
    input        pixel_clk,
    input        reset,
    input        de,
    input        c0,
    input        c1,
    input  [7:0] data,
    output reg [9:0] tmds
);
    reg signed [4:0] running_disparity = 5'sd0;
    reg [8:0] q_m;
    reg [3:0] ones_data;
    reg [3:0] ones_qm;
    reg [3:0] zeros_qm;
    integer i;

    always @(*) begin
        ones_data = data[0] + data[1] + data[2] + data[3] +
                    data[4] + data[5] + data[6] + data[7];

        q_m[0] = data[0];
        if ((ones_data > 4'd4) || ((ones_data == 4'd4) && (data[0] == 1'b0))) begin
            for (i = 1; i < 8; i = i + 1) begin
                q_m[i] = ~(q_m[i - 1] ^ data[i]);
            end
            q_m[8] = 1'b0;
        end
        else begin
            for (i = 1; i < 8; i = i + 1) begin
                q_m[i] = q_m[i - 1] ^ data[i];
            end
            q_m[8] = 1'b1;
        end

        ones_qm = q_m[0] + q_m[1] + q_m[2] + q_m[3] +
                  q_m[4] + q_m[5] + q_m[6] + q_m[7];
        zeros_qm = 4'd8 - ones_qm;
    end

    always @(posedge pixel_clk or posedge reset) begin
        if (reset) begin
            tmds <= 10'b1101010100;
            running_disparity <= 5'sd0;
        end
        else if (!de) begin
            running_disparity <= 5'sd0;
            case ({c1, c0})
                2'b00: tmds <= 10'b1101010100;
                2'b01: tmds <= 10'b0010101011;
                2'b10: tmds <= 10'b0101010100;
                default: tmds <= 10'b1010101011;
            endcase
        end
        else if ((running_disparity == 5'sd0) || (ones_qm == zeros_qm)) begin
            if (q_m[8]) begin
                tmds <= {2'b01, q_m[7:0]};
                running_disparity <= running_disparity + $signed({1'b0, ones_qm}) - $signed({1'b0, zeros_qm});
            end
            else begin
                tmds <= {2'b10, ~q_m[7:0]};
                running_disparity <= running_disparity + $signed({1'b0, zeros_qm}) - $signed({1'b0, ones_qm});
            end
        end
        else if (((running_disparity > 5'sd0) && (ones_qm > zeros_qm)) ||
                 ((running_disparity < 5'sd0) && (zeros_qm > ones_qm))) begin
            tmds <= {1'b1, q_m[8], ~q_m[7:0]};
            running_disparity <= running_disparity +
                                 (q_m[8] ? 5'sd2 : 5'sd0) +
                                 $signed({1'b0, zeros_qm}) -
                                 $signed({1'b0, ones_qm});
        end
        else begin
            tmds <= {1'b0, q_m[8], q_m[7:0]};
            running_disparity <= running_disparity -
                                 (q_m[8] ? 5'sd0 : 5'sd2) +
                                 $signed({1'b0, ones_qm}) -
                                 $signed({1'b0, zeros_qm});
        end
    end
endmodule
