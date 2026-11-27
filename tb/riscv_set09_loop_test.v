`timescale 1ns / 1ps

module riscv_set09_loop_test;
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

        dut.U_IM.memory[0] = rv_i(12'd0,   5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd4,   5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_i(12'd3,   5'd0, `INSTR_ADDI_FUNCT, 5'd3, `INSTR_ITYPE_OP);
        dut.U_IM.memory[3] = rv_r(7'b0000000, 5'd3, 5'd1, 3'b000, 5'd1);
        dut.U_IM.memory[4] = rv_i(12'hfff, 5'd2, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[5] = rv_b(13'h1ff8, 5'd0, 5'd2, `INSTR_BNE_FUNCT);
        dut.U_IM.memory[6] = rv_s(12'd0,   5'd1, 5'd0, 3'b010);
        dut.U_IM.memory[7] = rv_i(12'd0,   5'd0, 3'b010, 5'd4, `INSTR_LW_OP);

        run_cycles(180);

        check_reg(1, 32'd12);
        check_reg(2, 32'd0);
        check_reg(4, 32'd12);
        check_mem(0, 32'd12);

        if (fail) begin
            $display("SET09 LOOP FAILED");
            $finish_and_return(1);
        end

        $display("SET09 LOOP PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
