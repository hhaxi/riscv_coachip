`timescale 1ns / 1ps

module riscv_set05_mem_neg_test;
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

        dut.U_IM.memory[0] = rv_i(12'd32,  5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd42,  5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_s(12'hffc, 5'd2, 5'd1, 3'b010);
        dut.U_IM.memory[3] = rv_i(12'hffc, 5'd1, 3'b010, 5'd3, `INSTR_LW_OP);
        dut.U_IM.memory[4] = rv_s(12'hff8, 5'd2, 5'd1, 3'b010);
        dut.U_IM.memory[5] = rv_i(12'hff8, 5'd1, 3'b010, 5'd5, `INSTR_LW_OP);

        run_cycles(100);

        check_reg(3, 32'd42);
        check_reg(5, 32'd42);
        check_mem(7, 32'd42);
        check_mem(6, 32'd42);

        if (fail) begin
            $display("SET05 MEM NEG FAILED");
            $finish_and_return(1);
        end

        $display("SET05 MEM NEG PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
