`timescale 1ns / 1ps

module riscv_set06_beq_test;
    reg clk;
    reg rst;
    reg fail;
    integer pc4_branch_ex_count;
    integer pc4_branch_redirect_count;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    `include "riscv_test_common.vh"

    initial begin
        init_state();
        pc4_branch_ex_count = 0;
        pc4_branch_redirect_count = 0;

        dut.U_IM.memory[0] = rv_i(12'd5, 5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd5, 5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_b(13'd8, 5'd2, 5'd1, `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[3] = rv_i(12'd99, 5'd0, `INSTR_ADDI_FUNCT, 5'd3, `INSTR_ITYPE_OP);
        dut.U_IM.memory[4] = rv_i(12'd11, 5'd0, `INSTR_ADDI_FUNCT, 5'd3, `INSTR_ITYPE_OP);
        dut.U_IM.memory[5] = rv_i(12'd7, 5'd0, `INSTR_ADDI_FUNCT, 5'd4, `INSTR_ITYPE_OP);
        dut.U_IM.memory[6] = rv_b(13'd8, 5'd4, 5'd1, `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[7] = rv_i(12'd22, 5'd0, `INSTR_ADDI_FUNCT, 5'd5, `INSTR_ITYPE_OP);
        dut.U_IM.memory[8] = rv_i(12'd1, 5'd0, `INSTR_ADDI_FUNCT, 5'd6, `INSTR_ITYPE_OP);
        dut.U_IM.memory[9] = rv_b(13'd4, 5'd6, 5'd6, `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[10] = rv_i(12'd44, 5'd0, `INSTR_ADDI_FUNCT, 5'd7, `INSTR_ITYPE_OP);

        run_cycles(100);

        check_reg(3, 32'd11);
        check_reg(4, 32'd7);
        check_reg(5, 32'd22);
        check_reg(6, 32'd1);
        check_reg(7, 32'd44);

        if (pc4_branch_ex_count < 1) begin
            $display("FAIL: PC+4 branch case was not exercised");
            fail = 1'b1;
        end
        if (pc4_branch_redirect_count != 1) begin
            $display("FAIL: branch to PC+4 should use normal redirect path once, got %0d",
                     pc4_branch_redirect_count);
            fail = 1'b1;
        end

        if (fail) begin
            $display("SET06 BEQ FAILED");
            $finish_and_return(1);
        end

        $display("SET06 BEQ PASSED");
        $finish;
    end

    always #5 clk = ~clk;

    always @(negedge clk) begin
        if (!rst && dut.idex_valid && (dut.idex_PC == 32'd36)) begin
            pc4_branch_ex_count = pc4_branch_ex_count + 1;
            if (dut.PipeRedirect) begin
                pc4_branch_redirect_count = pc4_branch_redirect_count + 1;
            end
        end
    end
endmodule
