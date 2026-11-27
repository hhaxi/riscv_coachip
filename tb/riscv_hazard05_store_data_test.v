`timescale 1ns / 1ps

module riscv_hazard05_store_data_test;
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
        dut.U_IM.memory[1] = rv_i(12'd55, 5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_s(12'd0,  5'd2, 5'd1, 3'b010);
        dut.U_IM.memory[3] = rv_i(12'd0,  5'd1, 3'b010, 5'd3, `INSTR_LW_OP);
        dut.U_IM.memory[4] = rv_s(12'd4,  5'd3, 5'd1, 3'b010);
        dut.U_IM.memory[5] = rv_i(12'd7,  5'd0, `INSTR_ADDI_FUNCT, 5'd4, `INSTR_ITYPE_OP);
        dut.U_IM.memory[6] = rv_r(7'b0000000, 5'd2, 5'd4, 3'b000, 5'd5);
        dut.U_IM.memory[7] = rv_s(12'd8,  5'd5, 5'd1, 3'b010);
        dut.U_IM.memory[8] = rv_i(12'd4,  5'd1, 3'b010, 5'd6, `INSTR_LW_OP);
        dut.U_IM.memory[9] = rv_i(12'd8,  5'd1, 3'b010, 5'd7, `INSTR_LW_OP);

        run_cycles(48);

        check_reg(3, 32'd55);
        check_reg(5, 32'd62);
        check_reg(6, 32'd55);
        check_reg(7, 32'd62);
        check_mem(5, 32'd55);
        check_mem(6, 32'd62);

        if (fail) begin
            $display("HAZARD05 STORE DATA FAILED");
            $finish_and_return(1);
        end

        $display("HAZARD05 STORE DATA PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
