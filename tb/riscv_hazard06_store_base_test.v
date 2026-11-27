`timescale 1ns / 1ps

module riscv_hazard06_store_base_test;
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
        dut.U_IM.memory[1] = rv_i(12'd64, 5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_s(12'd0,  5'd2, 5'd1, 3'b010);
        dut.U_IM.memory[3] = rv_i(12'd0,  5'd1, 3'b010, 5'd3, `INSTR_LW_OP);
        dut.U_IM.memory[4] = rv_i(12'd99, 5'd0, `INSTR_ADDI_FUNCT, 5'd4, `INSTR_ITYPE_OP);
        dut.U_IM.memory[5] = rv_s(12'd8,  5'd4, 5'd3, 3'b010);
        dut.U_IM.memory[6] = rv_i(12'd80, 5'd0, `INSTR_ADDI_FUNCT, 5'd5, `INSTR_ITYPE_OP);
        dut.U_IM.memory[7] = rv_s(12'd4,  5'd4, 5'd5, 3'b010);
        dut.U_IM.memory[8] = rv_i(12'd8,  5'd3, 3'b010, 5'd6, `INSTR_LW_OP);
        dut.U_IM.memory[9] = rv_i(12'd4,  5'd5, 3'b010, 5'd7, `INSTR_LW_OP);

        run_cycles(48);

        check_reg(3, 32'd64);
        check_reg(6, 32'd99);
        check_reg(7, 32'd99);
        check_mem(18, 32'd99);
        check_mem(21, 32'd99);

        if (fail) begin
            $display("HAZARD06 STORE BASE FAILED");
            $finish_and_return(1);
        end

        $display("HAZARD06 STORE BASE PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
