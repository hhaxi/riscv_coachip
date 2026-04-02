`timescale 1ns / 1ps

module riscv_set14_misaligned_store_test;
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

        dut.U_IM.memory[0] = rv_i(12'd2,  5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd9,  5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_s(12'd0,  5'd2, 5'd1, 3'b010);
        dut.U_IM.memory[3] = rv_i(12'd7,  5'd0, `INSTR_ADDI_FUNCT, 5'd3, `INSTR_ITYPE_OP);

        run_cycles(50);

        check_reg(3, 32'd0);
        check_mem(0, 32'd0);
        check_trap(1'b1, `TRAP_STORE_MISALIGNED);

        if (fail) begin
            $display("SET14 MISALIGNED STORE FAILED");
            $finish_and_return(1);
        end

        $display("SET14 MISALIGNED STORE PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
