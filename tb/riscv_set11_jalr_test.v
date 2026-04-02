`timescale 1ns / 1ps

module riscv_set11_jalr_test;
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

        dut.U_IM.memory[0] = rv_i(12'd8,  5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd8,  5'd1, 3'b000, 5'd5, `INSTR_JALR_OP);
        dut.U_IM.memory[2] = rv_i(12'd99, 5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[3] = rv_i(12'd88, 5'd0, `INSTR_ADDI_FUNCT, 5'd3, `INSTR_ITYPE_OP);
        dut.U_IM.memory[4] = rv_i(12'd7,  5'd0, `INSTR_ADDI_FUNCT, 5'd4, `INSTR_ITYPE_OP);
        dut.U_IM.memory[5] = rv_r(7'b0000000, 5'd4, 5'd1, 3'b000, 5'd6);

        run_cycles(110);

        check_reg(1, 32'd8);
        check_reg(2, 32'd0);
        check_reg(3, 32'd0);
        check_reg(4, 32'd7);
        check_reg(5, 32'd8);
        check_reg(6, 32'd15);
        check_trap(1'b0, `TRAP_NONE);

        if (fail) begin
            $display("SET11 JALR FAILED");
            $finish_and_return(1);
        end

        $display("SET11 JALR PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
