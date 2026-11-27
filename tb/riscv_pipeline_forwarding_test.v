`timescale 1ns / 1ps

module riscv_pipeline_forwarding_test;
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
        dut.U_IM.memory[1] = rv_i(12'd9, 5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_r(7'b0000000, 5'd2, 5'd1, 3'b000, 5'd3);
        dut.U_IM.memory[3] = rv_r(7'b0100000, 5'd1, 5'd3, 3'b000, 5'd4);
        dut.U_IM.memory[4] = rv_r(7'b0000000, 5'd2, 5'd4, 3'b110, 5'd5);

        run_cycles(12);

        check_reg(1, 32'd5);
        check_reg(2, 32'd9);
        check_reg(3, 32'd14);
        check_reg(4, 32'd9);
        check_reg(5, 32'd9);

        if (fail) begin
            $display("PIPELINE FORWARDING FAILED");
            $finish_and_return(1);
        end

        $display("PIPELINE FORWARDING PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
