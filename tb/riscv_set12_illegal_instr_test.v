`timescale 1ns / 1ps

module riscv_set12_illegal_instr_test;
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

        dut.U_IM.memory[0] = 32'hffff_ffff;
        dut.U_IM.memory[1] = rv_i(12'd5, 5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);

        run_cycles(20);

        check_reg(1, 32'd0);
        check_trap(1'b1, `TRAP_ILLEGAL);

        if (fail) begin
            $display("SET12 ILLEGAL FAILED");
            $finish_and_return(1);
        end

        $display("SET12 ILLEGAL PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
