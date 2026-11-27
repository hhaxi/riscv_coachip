`timescale 1ns / 1ps

module riscv_set08_jal_test;
    reg clk;
    reg rst;
    reg fail;
    integer jal_redirect_count;
    reg seen_predicted_jal;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    `include "riscv_test_common.vh"

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            jal_redirect_count <= 0;
            seen_predicted_jal <= 1'b0;
        end
        else if (dut.pc_redirect && dut.is_jal_ex) begin
            jal_redirect_count <= jal_redirect_count + 1;
        end
        else if ((dut.PC == 32'd8) && dut.pred_taken_if && dut.pred_is_jal_if) begin
            seen_predicted_jal <= 1'b1;
        end
    end

    initial begin
        init_state();

        dut.U_IM.memory[0] = rv_i(12'd0,    5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd2,    5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_j(21'd8,    5'd5);
        dut.U_IM.memory[3] = rv_i(12'd99,   5'd0, `INSTR_ADDI_FUNCT, 5'd6, `INSTR_ITYPE_OP);
        dut.U_IM.memory[4] = rv_i(12'd1,    5'd1, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[5] = rv_i(12'hfff,  5'd2, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[6] = rv_b(13'h1ff0, 5'd0, 5'd2, `INSTR_BNE_FUNCT);
        dut.U_IM.memory[7] = rv_i(12'd7,    5'd0, `INSTR_ADDI_FUNCT, 5'd3, `INSTR_ITYPE_OP);
        dut.U_IM.memory[8] = rv_r(7'b0000000, 5'd3, 5'd1, 3'b000, 5'd4);

        run_cycles(140);

        check_reg(1, 32'd2);
        check_reg(2, 32'd0);
        check_reg(3, 32'd7);
        check_reg(4, 32'd9);
        check_reg(5, 32'h0000_000c);
        check_reg(6, 32'd0);

        if (jal_redirect_count != 1) begin
            $display("FAIL: expected 1 jal redirect with prediction warmup, got %0d", jal_redirect_count);
            fail = 1'b1;
        end
        if (!seen_predicted_jal) begin
            $display("FAIL: expected jal prediction to be observed at PC 8");
            fail = 1'b1;
        end

        if (fail) begin
            $display("SET08 JAL FAILED");
            $finish_and_return(1);
        end

        $display("SET08 JAL PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
