`timescale 1ns / 1ps

module riscv_pipeline_load_use_test;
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

        dut.U_IM.memory[0] = rv_i(12'd16, 5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd21, 5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_s(12'd0,  5'd2, 5'd1, 3'b010);
        dut.U_IM.memory[3] = rv_i(12'd0,  5'd1, 3'b010, 5'd3, `INSTR_LW_OP);
        dut.U_IM.memory[4] = rv_r(7'b0000000, 5'd2, 5'd3, 3'b000, 5'd4);
        dut.U_IM.memory[5] = rv_i(12'd1,  5'd4, `INSTR_ADDI_FUNCT, 5'd5, `INSTR_ITYPE_OP);

        run_cycles(14);

        check_reg(3, 32'd21);
        check_reg(4, 32'd42);
        check_reg(5, 32'd43);
        check_mem(4, 32'd21);

        if (fail) begin
            $display("PIPELINE LOAD-USE FAILED");
            $finish_and_return(1);
        end

        $display("PIPELINE LOAD-USE PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
