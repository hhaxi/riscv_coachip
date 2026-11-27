`timescale 1ns / 1ps

module riscv_set10_fullmix_test;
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

        dut.U_IM.memory[0]  = rv_i(12'd7,    5'd0, `INSTR_ADDI_FUNCT, 5'd1,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[1]  = rv_i(12'd12,   5'd0, `INSTR_ORI_FUNCT,  5'd2,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[2]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b000, 5'd3);
        dut.U_IM.memory[3]  = rv_r(7'b0100000, 5'd1,  5'd2, 3'b000, 5'd4);
        dut.U_IM.memory[4]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b111, 5'd5);
        dut.U_IM.memory[5]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b110, 5'd6);
        dut.U_IM.memory[6]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b100, 5'd7);
        dut.U_IM.memory[7]  = rv_i(12'd2,    5'd0, `INSTR_ADDI_FUNCT, 5'd8,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[8]  = rv_r(7'b0000000, 5'd8,  5'd1, 3'b001, 5'd9);
        dut.U_IM.memory[9]  = rv_r(7'b0000000, 5'd8,  5'd2, 3'b101, 5'd10);
        dut.U_IM.memory[10] = rv_i(12'hfe0,  5'd0, `INSTR_ADDI_FUNCT, 5'd11, `INSTR_ITYPE_OP);
        dut.U_IM.memory[11] = rv_r(7'b0100000, 5'd8,  5'd11, 3'b101, 5'd12);
        dut.U_IM.memory[12] = rv_s(12'd8,    5'd9,  5'd0, 3'b010);
        dut.U_IM.memory[13] = rv_i(12'd8,    5'd0, 3'b010, 5'd13, `INSTR_LW_OP);
        dut.U_IM.memory[14] = rv_b(13'd8,    5'd9,  5'd13, `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[15] = rv_i(12'd99,   5'd0, `INSTR_ADDI_FUNCT, 5'd14, `INSTR_ITYPE_OP);
        dut.U_IM.memory[16] = rv_b(13'd8,    5'd4,  5'd3, `INSTR_BNE_FUNCT);
        dut.U_IM.memory[17] = rv_i(12'd77,   5'd0, `INSTR_ADDI_FUNCT, 5'd15, `INSTR_ITYPE_OP);
        dut.U_IM.memory[18] = rv_i(12'd55,   5'd0, `INSTR_ADDI_FUNCT, 5'd16, `INSTR_ITYPE_OP);
        dut.U_IM.memory[19] = rv_i(12'd8,    5'd0, 3'b010, 5'd17, `INSTR_LW_OP);
        dut.U_IM.memory[20] = rv_r(7'b0000000, 5'd1,  5'd17, 3'b000, 5'd18);
        dut.U_IM.memory[21] = rv_s(12'd12,   5'd18, 5'd0, 3'b010);
        dut.U_IM.memory[22] = rv_i(12'd12,   5'd0, 3'b010, 5'd21, `INSTR_LW_OP);
        dut.U_IM.memory[23] = rv_r(7'b0000000, 5'd18, 5'd21, 3'b000, 5'd22);
        dut.U_IM.memory[24] = rv_i(12'd3,    5'd0, `INSTR_ADDI_FUNCT, 5'd19, `INSTR_ITYPE_OP);
        dut.U_IM.memory[25] = rv_i(12'd0,    5'd0, `INSTR_ADDI_FUNCT, 5'd20, `INSTR_ITYPE_OP);
        dut.U_IM.memory[26] = rv_r(7'b0000000, 5'd1,  5'd20, 3'b000, 5'd20);
        dut.U_IM.memory[27] = rv_i(12'hfff,  5'd19, `INSTR_ADDI_FUNCT, 5'd19, `INSTR_ITYPE_OP);
        dut.U_IM.memory[28] = rv_b(13'h1ff8, 5'd0,  5'd19, `INSTR_BNE_FUNCT);
        dut.U_IM.memory[29] = rv_r(7'b0000000, 5'd22, 5'd20, 3'b000, 5'd23);

        run_cycles(70);

        check_reg(1,  32'd7);
        check_reg(2,  32'd12);
        check_reg(3,  32'd19);
        check_reg(4,  32'd5);
        check_reg(5,  32'd4);
        check_reg(6,  32'd15);
        check_reg(7,  32'd11);
        check_reg(8,  32'd2);
        check_reg(9,  32'd28);
        check_reg(10, 32'd3);
        check_reg(11, 32'hffff_ffe0);
        check_reg(12, 32'hffff_fff8);
        check_reg(13, 32'd28);
        check_reg(14, 32'd0);
        check_reg(15, 32'd0);
        check_reg(16, 32'd55);
        check_reg(17, 32'd28);
        check_reg(18, 32'd35);
        check_reg(19, 32'd0);
        check_reg(20, 32'd21);
        check_reg(21, 32'd35);
        check_reg(22, 32'd70);
        check_reg(23, 32'd91);
        check_mem(2,  32'd28);
        check_mem(3,  32'd35);

        if (fail) begin
            $display("SET10 FULLMIX FAILED");
            $finish_and_return(1);
        end

        $display("SET10 FULLMIX PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
