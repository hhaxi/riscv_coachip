`timescale 1ns / 1ps

module riscv_hazard01_dual_forward_test;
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

        dut.U_IM.memory[0] = rv_i(12'd5,  5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd7,  5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_r(7'b0000000, 5'd2, 5'd1, 3'b000, 5'd3);
        dut.U_IM.memory[3] = rv_i(12'd1,  5'd0, `INSTR_ADDI_FUNCT, 5'd4, `INSTR_ITYPE_OP);
        dut.U_IM.memory[4] = rv_r(7'b0000000, 5'd4, 5'd3, 3'b000, 5'd5);
        dut.U_IM.memory[5] = rv_r(7'b0100000, 5'd3, 5'd5, 3'b000, 5'd6);

        run_cycles(20);

        check_reg(3, 32'd12);
        check_reg(4, 32'd1);
        check_reg(5, 32'd13);
        check_reg(6, 32'd1);

        if (fail) begin
            $display("HAZARD01 DUAL FORWARD FAILED");
            $finish_and_return(1);
        end

        $display("HAZARD01 DUAL FORWARD PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
