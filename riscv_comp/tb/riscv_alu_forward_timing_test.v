`timescale 1ns / 1ps

module riscv_alu_forward_timing_test;
    reg clk;
    reg rst;
    reg fail;

    integer exmem_forward_hits;
    integer memwb_forward_hits;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    `include "riscv_test_common.vh"

    initial begin
        init_state();
        exmem_forward_hits = 0;
        memwb_forward_hits = 0;

        dut.U_IM.memory[0]  = rv_i(12'd5,  5'd0, `INSTR_ADDI_FUNCT, 5'd1,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[1]  = rv_i(12'd6,  5'd0, `INSTR_ADDI_FUNCT, 5'd2,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[2]  = rv_r(7'b0000000, 5'd2, 5'd1, 3'b000,  5'd3);
        dut.U_IM.memory[3]  = rv_r(7'b0000000, 5'd2, 5'd3, 3'b000,  5'd4);
        dut.U_IM.memory[4]  = rv_i(12'd1,  5'd0, `INSTR_ADDI_FUNCT, 5'd12, `INSTR_ITYPE_OP);
        dut.U_IM.memory[5]  = rv_r(7'b0000000, 5'd3, 5'd4, 3'b000,  5'd5);
        dut.U_IM.memory[6]  = rv_r(7'b0100000, 5'd1, 5'd5, 3'b000,  5'd6);
        dut.U_IM.memory[7]  = rv_r(7'b0000000, 5'd6, 5'd4, 3'b111,  5'd7);
        dut.U_IM.memory[8]  = rv_r(7'b0000000, 5'd7, 5'd6, 3'b110,  5'd8);
        dut.U_IM.memory[9]  = rv_s(12'd0,  5'd8, 5'd1, 3'b010);

        run_cycles(150);

        check_reg(1, 32'd5);
        check_reg(2, 32'd6);
        check_reg(3, 32'd11);
        check_reg(4, 32'd17);
        check_reg(5, 32'd28);
        check_reg(6, 32'd23);
        check_reg(7, 32'd17);
        check_reg(8, 32'd23);
        check_mem(1, 32'd23);

        if (exmem_forward_hits < 2) begin
            $display("FAIL: expected EX/MEM ALU forwarding, saw %0d", exmem_forward_hits);
            fail = 1'b1;
        end

        if (memwb_forward_hits < 1) begin
            $display("FAIL: expected MEM/WB non-load forwarding, saw %0d", memwb_forward_hits);
            fail = 1'b1;
        end

        if (fail) begin
            $display("ALU FORWARD TIMING TEST FAILED");
            $finish_and_return(1);
        end

        $display("ALU FORWARD TIMING TEST PASSED");
        $display("  EX/MEM forward hits: %0d", exmem_forward_hits);
        $display("  MEM/WB forward hits: %0d", memwb_forward_hits);
        $finish;
    end

    always @(negedge clk) begin
        if (!rst && dut.idex_valid) begin
            if (dut.U_ControlUnit.match_ex_rs1_exmem ||
                dut.U_ControlUnit.match_ex_rs2_exmem) begin
                exmem_forward_hits = exmem_forward_hits + 1;
            end

            if (dut.U_ControlUnit.match_ex_rs1_memwb ||
                dut.U_ControlUnit.match_ex_rs2_memwb) begin
                memwb_forward_hits = memwb_forward_hits + 1;
            end
        end
    end

    always #5 clk = ~clk;
endmodule
