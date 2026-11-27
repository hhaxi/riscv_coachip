module ForwardUnit(
    input [4:0] ex_rs1,
    input [4:0] ex_rs2,
    input mem_can_forward,
    input [4:0] mem_rd,
    input wb_can_forward,
    input [4:0] wb_rd,
    output reg [1:0] forward_a,
    output reg [1:0] forward_b
);

    always @(*) begin
        forward_a = 2'b00;
        forward_b = 2'b00;

        if (mem_can_forward && (mem_rd != 5'b0) && (mem_rd == ex_rs1)) begin
            forward_a = 2'b01;
        end
        else if (wb_can_forward && (wb_rd != 5'b0) && (wb_rd == ex_rs1)) begin
            forward_a = 2'b10;
        end

        if (mem_can_forward && (mem_rd != 5'b0) && (mem_rd == ex_rs2)) begin
            forward_b = 2'b01;
        end
        else if (wb_can_forward && (wb_rd != 5'b0) && (wb_rd == ex_rs2)) begin
            forward_b = 2'b10;
        end
    end
endmodule
