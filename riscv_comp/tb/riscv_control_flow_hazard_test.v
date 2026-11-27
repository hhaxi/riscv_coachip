`timescale 1ns / 1ps

module riscv_control_flow_hazard_test;
    reg clk;
    reg rst;
    reg fail;

    integer redirects;
    integer stalls;
    integer jalr_ex_redirects;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    `include "riscv_test_common.vh"

    initial begin
        init_state();
        redirects = 0;
        stalls = 0;
        jalr_ex_redirects = 0;

        dut.U_IM.memory[0]  = rv_i(12'd1,  5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1]  = rv_i(12'd1,  5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2]  = rv_b(13'd8,  5'd2, 5'd1, `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[3]  = rv_i(12'd99, 5'd0, `INSTR_ADDI_FUNCT, 5'd3, `INSTR_ITYPE_OP);
        dut.U_IM.memory[4]  = rv_i(12'd3,  5'd0, `INSTR_ADDI_FUNCT, 5'd3, `INSTR_ITYPE_OP);
        dut.U_IM.memory[5]  = rv_b(13'd8,  5'd2, 5'd1, `INSTR_BNE_FUNCT);
        dut.U_IM.memory[6]  = rv_i(12'd4,  5'd0, `INSTR_ADDI_FUNCT, 5'd4, `INSTR_ITYPE_OP);
        dut.U_IM.memory[7]  = rv_j(21'd8, 5'd5);
        dut.U_IM.memory[8]  = rv_i(12'd99, 5'd0, `INSTR_ADDI_FUNCT, 5'd6, `INSTR_ITYPE_OP);
        dut.U_IM.memory[9]  = rv_i(12'd9,  5'd0, `INSTR_ADDI_FUNCT, 5'd6, `INSTR_ITYPE_OP);
        dut.U_IM.memory[10] = rv_i(12'd52, 5'd0, `INSTR_ADDI_FUNCT, 5'd7, `INSTR_ITYPE_OP);
        dut.U_IM.memory[11] = rv_i(12'd0,  5'd7, 3'b000,            5'd0, `INSTR_JALR_OP);
        dut.U_IM.memory[12] = rv_i(12'd77, 5'd0, `INSTR_ADDI_FUNCT, 5'd8, `INSTR_ITYPE_OP);
        dut.U_IM.memory[13] = rv_i(12'd88, 5'd0, `INSTR_ADDI_FUNCT, 5'd8, `INSTR_ITYPE_OP);

        run_cycles(170);

        check_reg(3, 32'd3);
        check_reg(4, 32'd4);
        check_reg(5, 32'd32);
        check_reg(6, 32'd9);
        check_reg(7, 32'd52);
        check_reg(8, 32'd88);

        if (redirects != 1) begin
            $display("FAIL: expected only the BEQ mispredict redirect, saw %0d", redirects);
            fail = 1'b1;
        end

        if (jalr_ex_redirects != 0) begin
            $display("FAIL: JALR should be resolved in ID without EX redirect, saw %0d",
                     jalr_ex_redirects);
            fail = 1'b1;
        end

        if (stalls != 1) begin
            $display("FAIL: expected one JALR ID operand stall, saw %0d", stalls);
            fail = 1'b1;
        end

        if (fail) begin
            $display("CONTROL FLOW HAZARD TEST FAILED");
            $finish_and_return(1);
        end

        $display("CONTROL FLOW HAZARD TEST PASSED");
        $display("  redirects: %0d", redirects);
        $finish;
    end

    always @(negedge clk) begin
        if (!rst) begin
            if (dut.PipeRedirect) begin
                redirects = redirects + 1;
            end

            if (dut.idex_valid && (dut.idex_opcode == `INSTR_JALR_OP) && dut.PipeRedirect) begin
                jalr_ex_redirects = jalr_ex_redirects + 1;
            end

            if (!dut.PCWrite && !dut.IRWrite && dut.PipeFlushIDEX && !dut.PipeRedirect) begin
                stalls = stalls + 1;
            end
        end
    end

    always #5 clk = ~clk;
endmodule
