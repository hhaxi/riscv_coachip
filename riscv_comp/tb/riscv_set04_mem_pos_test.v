`timescale 1ns / 1ps

module riscv_set04_mem_pos_test;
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
        dut.U_IM.memory[1] = rv_i(12'd52, 5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_s(12'd4,  5'd2, 5'd1, 3'b010);
        dut.U_IM.memory[3] = rv_i(12'd4,  5'd1, 3'b010, 5'd3, `INSTR_LW_OP);
        dut.U_IM.memory[4] = rv_i(12'd18, 5'd0, `INSTR_ADDI_FUNCT, 5'd4, `INSTR_ITYPE_OP);
        dut.U_IM.memory[5] = rv_s(12'd8,  5'd4, 5'd1, 3'b010);
        dut.U_IM.memory[6] = rv_i(12'd8,  5'd1, 3'b010, 5'd5, `INSTR_LW_OP);

        run_cycles(110);

        check_reg(3, 32'd52);
        check_reg(5, 32'd18);
        check_mem(5, 32'd52);
        check_mem(6, 32'd18);

        if (fail) begin
            $display("SET04 MEM POS FAILED");
            $finish_and_return(1);
        end

        $display("SET04 MEM POS PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
