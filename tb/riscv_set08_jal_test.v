`timescale 1ns / 1ps

module riscv_set08_jal_test;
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

        dut.U_IM.memory[0] = rv_i(12'd1, 5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_j(21'd8, 5'd5);
        dut.U_IM.memory[2] = rv_i(12'd99, 5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[3] = rv_i(12'd7, 5'd0, `INSTR_ADDI_FUNCT, 5'd3, `INSTR_ITYPE_OP);
        dut.U_IM.memory[4] = rv_r(7'b0000000, 5'd3, 5'd1, 3'b000, 5'd4);

        run_cycles(90);

        check_reg(1, 32'd1);
        check_reg(2, 32'd0);
        check_reg(3, 32'd7);
        check_reg(4, 32'd8);
        check_reg(5, 32'h0000_0008);

        if (fail) begin
            $display("SET08 JAL FAILED");
            $finish_and_return(1);
        end

        $display("SET08 JAL PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
