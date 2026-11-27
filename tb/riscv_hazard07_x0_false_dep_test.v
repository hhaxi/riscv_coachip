`timescale 1ns / 1ps

module riscv_hazard07_x0_false_dep_test;
    reg clk;
    reg rst;
    reg fail;
    integer cycle;
    integer stall_count;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    `include "riscv_test_common.vh"

    initial begin
        init_state();
        cycle = 0;
        stall_count = 0;

        dut.U_IM.memory[0] = rv_i(12'd16, 5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd42, 5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_s(12'd0,  5'd2, 5'd1, 3'b010);
        dut.U_IM.memory[3] = rv_i(12'd7,  5'd0, `INSTR_ADDI_FUNCT, 5'd0, `INSTR_ITYPE_OP);
        dut.U_IM.memory[4] = rv_r(7'b0000000, 5'd0, 5'd0, 3'b000, 5'd3);
        dut.U_IM.memory[5] = rv_i(12'd0,  5'd1, 3'b010, 5'd0, `INSTR_LW_OP);
        dut.U_IM.memory[6] = rv_i(12'd1,  5'd0, `INSTR_ADDI_FUNCT, 5'd4, `INSTR_ITYPE_OP);
        dut.U_IM.memory[7] = rv_r(7'b0000000, 5'd3, 5'd0, 3'b000, 5'd5);

        #15 rst = 1'b0;
        for (cycle = 0; cycle < 24; cycle = cycle + 1) begin
            @(posedge clk);
            if (dut.stall) begin
                stall_count = stall_count + 1;
            end
        end

        check_reg(0, 32'd0);
        check_reg(3, 32'd0);
        check_reg(4, 32'd1);
        check_reg(5, 32'd0);
        if (stall_count !== 0) begin
            $display("FAIL: expected no x0-related stalls, got %0d", stall_count);
            fail = 1'b1;
        end

        if (fail) begin
            $display("HAZARD07 X0 FALSE DEP FAILED");
            $finish_and_return(1);
        end

        $display("HAZARD07 X0 FALSE DEP PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
