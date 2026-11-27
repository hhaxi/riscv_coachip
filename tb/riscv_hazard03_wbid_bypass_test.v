`timescale 1ns / 1ps

module riscv_hazard03_wbid_bypass_test;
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

        dut.U_IM.memory[0] = rv_i(12'd5,  5'd0, `INSTR_ADDI_FUNCT, 5'd1,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd1,  5'd0, `INSTR_ADDI_FUNCT, 5'd9,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_i(12'd2,  5'd0, `INSTR_ADDI_FUNCT, 5'd10, `INSTR_ITYPE_OP);
        dut.U_IM.memory[3] = rv_r(7'b0000000, 5'd1, 5'd1, 3'b000, 5'd2);

        run_cycles(18);

        check_reg(1, 32'd5);
        check_reg(2, 32'd10);
        check_reg(9, 32'd1);
        check_reg(10, 32'd2);

        if (fail) begin
            $display("HAZARD03 WBID BYPASS FAILED");
            $finish_and_return(1);
        end

        $display("HAZARD03 WBID BYPASS PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
