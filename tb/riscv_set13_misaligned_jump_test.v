`timescale 1ns / 1ps

module riscv_set13_misaligned_jump_test;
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
        dut.U_IM.memory[1] = rv_i(12'd0,  5'd1, 3'b000, 5'd5, `INSTR_JALR_OP);
        dut.U_IM.memory[2] = rv_i(12'd9,  5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);

        run_cycles(40);

        check_reg(2, 32'd0);
        check_reg(5, 32'd0);
        check_trap(1'b1, `TRAP_INSTR_MISALIGNED);

        if (fail) begin
            $display("SET13 MISALIGNED JUMP FAILED");
            $finish_and_return(1);
        end

        $display("SET13 MISALIGNED JUMP PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
