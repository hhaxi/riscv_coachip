`timescale 1ns / 1ps

module riscv_set01_logic_test;
    reg clk;
    reg rst;
    reg fail;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    `include "riscv_test_common.vh"

    initial begin
        init_state();

        dut.U_IM.memory[0] = rv_i(12'd10, 5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd12, 5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_r(7'b0000000, 5'd2, 5'd1, 3'b000, 5'd3);
        dut.U_IM.memory[3] = rv_r(7'b0100000, 5'd1, 5'd2, 3'b000, 5'd4);
        dut.U_IM.memory[4] = rv_r(7'b0000000, 5'd2, 5'd1, 3'b111, 5'd5);
        dut.U_IM.memory[5] = rv_r(7'b0000000, 5'd2, 5'd1, 3'b110, 5'd6);
        dut.U_IM.memory[6] = rv_r(7'b0000000, 5'd2, 5'd1, 3'b100, 5'd7);
        dut.U_IM.memory[7] = rv_r(7'b0100000, 5'd1, 5'd1, 3'b000, 5'd8);

        run_cycles(90);

        check_reg(1, 32'd10);
        check_reg(2, 32'd12);
        check_reg(3, 32'd22);
        check_reg(4, 32'd2);
        check_reg(5, 32'd8);
        check_reg(6, 32'd14);
        check_reg(7, 32'd6);
        check_reg(8, 32'd0);

        if (fail) begin
            $display("SET01 LOGIC FAILED");
            $finish_and_return(1);
        end

        $display("SET01 LOGIC PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
