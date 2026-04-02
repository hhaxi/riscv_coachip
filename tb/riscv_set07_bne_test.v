`timescale 1ns / 1ps

module riscv_set07_bne_test;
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

        dut.U_IM.memory[0] = rv_i(12'd5, 5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd6, 5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_b(13'd8, 5'd2, 5'd1, `INSTR_BNE_FUNCT);
        dut.U_IM.memory[3] = rv_i(12'd99, 5'd0, `INSTR_ADDI_FUNCT, 5'd3, `INSTR_ITYPE_OP);
        dut.U_IM.memory[4] = rv_i(12'd11, 5'd0, `INSTR_ADDI_FUNCT, 5'd3, `INSTR_ITYPE_OP);
        dut.U_IM.memory[5] = rv_i(12'd5, 5'd0, `INSTR_ADDI_FUNCT, 5'd4, `INSTR_ITYPE_OP);
        dut.U_IM.memory[6] = rv_b(13'd8, 5'd4, 5'd1, `INSTR_BNE_FUNCT);
        dut.U_IM.memory[7] = rv_i(12'd22, 5'd0, `INSTR_ADDI_FUNCT, 5'd5, `INSTR_ITYPE_OP);

        run_cycles(100);

        check_reg(3, 32'd11);
        check_reg(4, 32'd5);
        check_reg(5, 32'd22);

        if (fail) begin
            $display("SET07 BNE FAILED");
            $finish_and_return(1);
        end

        $display("SET07 BNE PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
