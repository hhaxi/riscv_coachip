`timescale 1ns / 1ps

module riscv_set03_immediate_test;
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

        dut.U_IM.memory[0] = rv_i(12'd5,   5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'hffd, 5'd1, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_i(12'd12,  5'd2, `INSTR_ORI_FUNCT,  5'd3, `INSTR_ITYPE_OP);
        dut.U_IM.memory[3] = rv_i(12'hfff, 5'd0, `INSTR_ADDI_FUNCT, 5'd4, `INSTR_ITYPE_OP);
        dut.U_IM.memory[4] = rv_i(12'd0,   5'd4, `INSTR_ORI_FUNCT,  5'd5, `INSTR_ITYPE_OP);
        dut.U_IM.memory[5] = rv_i(12'd7,   5'd0, `INSTR_ADDI_FUNCT, 5'd0, `INSTR_ITYPE_OP);
        dut.U_IM.memory[6] = rv_i(12'd0,   5'd0, `INSTR_ADDI_FUNCT, 5'd6, `INSTR_ITYPE_OP);

        run_cycles(90);

        check_reg(0, 32'd0);
        check_reg(1, 32'd5);
        check_reg(2, 32'd2);
        check_reg(3, 32'd14);
        check_reg(4, 32'hffff_ffff);
        check_reg(5, 32'hffff_ffff);
        check_reg(6, 32'd0);

        if (fail) begin
            $display("SET03 IMMEDIATE FAILED");
            $finish_and_return(1);
        end

        $display("SET03 IMMEDIATE PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
