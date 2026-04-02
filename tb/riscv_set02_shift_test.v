`timescale 1ns / 1ps

module riscv_set02_shift_test;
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

        dut.U_IM.memory[0] = rv_i(12'd3,    5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd2,    5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_r(7'b0000000, 5'd2, 5'd1, 3'b001, 5'd3);
        dut.U_IM.memory[3] = rv_i(12'd128,  5'd0, `INSTR_ORI_FUNCT,  5'd4, `INSTR_ITYPE_OP);
        dut.U_IM.memory[4] = rv_r(7'b0000000, 5'd2, 5'd4, 3'b101, 5'd5);
        dut.U_IM.memory[5] = rv_i(12'hff0,  5'd0, `INSTR_ADDI_FUNCT, 5'd6, `INSTR_ITYPE_OP);
        dut.U_IM.memory[6] = rv_r(7'b0100000, 5'd2, 5'd6, 3'b101, 5'd7);
        dut.U_IM.memory[7] = rv_i(12'd31,   5'd0, `INSTR_ADDI_FUNCT, 5'd8, `INSTR_ITYPE_OP);
        dut.U_IM.memory[8] = rv_r(7'b0000000, 5'd8, 5'd1, 3'b001, 5'd9);

        run_cycles(100);

        check_reg(3, 32'd12);
        check_reg(4, 32'd128);
        check_reg(5, 32'd32);
        check_reg(6, 32'hffff_fff0);
        check_reg(7, 32'hffff_fffc);
        check_reg(8, 32'd31);
        check_reg(9, 32'h8000_0000);

        if (fail) begin
            $display("SET02 SHIFT FAILED");
            $finish_and_return(1);
        end

        $display("SET02 SHIFT PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
