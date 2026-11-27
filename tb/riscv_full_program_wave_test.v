`timescale 1ns / 1ps

module riscv_full_program_wave_test;
    reg clk;
    reg rst;
    reg fail;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    `include "riscv_test_common.vh"

    initial begin
        $dumpfile("sim/riscv_full_program_wave_test.vcd");
        $dumpvars(0, riscv_full_program_wave_test);
    end

    initial begin
        init_state();

        // Program map:
        //  0  addi x1,  x0, 5
        //  1  addi x2,  x0, 3
        //  2  add  x3,  x1, x2
        //  3  sub  x4,  x1, x2
        //  4  and  x5,  x1, x2
        //  5  or   x6,  x1, x2
        //  6  xor  x7,  x1, x2
        //  7  ori  x8,  x2, 12
        //  8  sll  x9,  x2, x1
        //  9  srl  x10, x8, x2
        // 10  addi x11, x0, -16
        // 11  sra  x12, x11, x2
        // 12  sw   x3,  0(x0)
        // 13  lw   x13, 0(x0)
        // 14  beq  x13, x3, +8       -> skip 15
        // 15  addi x14, x0, 99       -> skipped
        // 16  bne  x1,  x2, +8       -> skip 17
        // 17  addi x15, x0, 88       -> skipped
        // 18  jal  x16, +12          -> jump to 21
        // 19  addi x17, x0, 77       -> skipped
        // 20  addi x18, x0, 66       -> skipped
        // 21  addi x19, x0, 88
        // 22  jalr x20, 21(x19)      -> (88 + 21) & ~1 = 108 => instruction 27
        // 23  addi x21, x0, 55       -> skipped
        // 24  addi x22, x0, 44       -> skipped
        // 25  addi x23, x0, 33       -> skipped
        // 26  addi x24, x0, 22       -> skipped
        // 27  addi x23, x0, 7
        // 28  add  x24, x23, x13
        // 29  sw   x24, 4(x0)
        // 30  lw   x25, 4(x0)
        // 31  beq  x24, x25, +8      -> skip 32
        // 32  addi x26, x0, 11       -> skipped
        // 33  bne  x24, x3, +8       -> skip 34
        // 34  addi x27, x0, 22       -> skipped
        // 35  ori  x28, x24, 1

        dut.U_IM.memory[0]  = rv_i(12'd5,    5'd0, `INSTR_ADDI_FUNCT, 5'd1,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[1]  = rv_i(12'd3,    5'd0, `INSTR_ADDI_FUNCT, 5'd2,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[2]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b000, 5'd3);
        dut.U_IM.memory[3]  = rv_r(7'b0100000, 5'd2,  5'd1, 3'b000, 5'd4);
        dut.U_IM.memory[4]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b111, 5'd5);
        dut.U_IM.memory[5]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b110, 5'd6);
        dut.U_IM.memory[6]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b100, 5'd7);
        dut.U_IM.memory[7]  = rv_i(12'd12,   5'd2, `INSTR_ORI_FUNCT,  5'd8,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[8]  = rv_r(7'b0000000, 5'd1,  5'd2, 3'b001, 5'd9);
        dut.U_IM.memory[9]  = rv_r(7'b0000000, 5'd2,  5'd8, 3'b101, 5'd10);
        dut.U_IM.memory[10] = rv_i(12'hff0,  5'd0, `INSTR_ADDI_FUNCT, 5'd11, `INSTR_ITYPE_OP);
        dut.U_IM.memory[11] = rv_r(7'b0100000, 5'd2,  5'd11, 3'b101, 5'd12);
        dut.U_IM.memory[12] = rv_s(12'd0,    5'd3,  5'd0, 3'b010);
        dut.U_IM.memory[13] = rv_i(12'd0,    5'd0, 3'b010, 5'd13, `INSTR_LW_OP);
        dut.U_IM.memory[14] = rv_b(13'd8,    5'd3,  5'd13, `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[15] = rv_i(12'd99,   5'd0, `INSTR_ADDI_FUNCT, 5'd14, `INSTR_ITYPE_OP);
        dut.U_IM.memory[16] = rv_b(13'd8,    5'd2,  5'd1, `INSTR_BNE_FUNCT);
        dut.U_IM.memory[17] = rv_i(12'd88,   5'd0, `INSTR_ADDI_FUNCT, 5'd15, `INSTR_ITYPE_OP);
        dut.U_IM.memory[18] = rv_j(21'd12,   5'd16);
        dut.U_IM.memory[19] = rv_i(12'd77,   5'd0, `INSTR_ADDI_FUNCT, 5'd17, `INSTR_ITYPE_OP);
        dut.U_IM.memory[20] = rv_i(12'd66,   5'd0, `INSTR_ADDI_FUNCT, 5'd18, `INSTR_ITYPE_OP);
        dut.U_IM.memory[21] = rv_i(12'd88,   5'd0, `INSTR_ADDI_FUNCT, 5'd19, `INSTR_ITYPE_OP);
        dut.U_IM.memory[22] = rv_i(12'd21,   5'd19, 3'b000, 5'd20, `INSTR_JALR_OP);
        dut.U_IM.memory[23] = rv_i(12'd55,   5'd0, `INSTR_ADDI_FUNCT, 5'd21, `INSTR_ITYPE_OP);
        dut.U_IM.memory[24] = rv_i(12'd44,   5'd0, `INSTR_ADDI_FUNCT, 5'd22, `INSTR_ITYPE_OP);
        dut.U_IM.memory[25] = rv_i(12'd33,   5'd0, `INSTR_ADDI_FUNCT, 5'd23, `INSTR_ITYPE_OP);
        dut.U_IM.memory[26] = rv_i(12'd22,   5'd0, `INSTR_ADDI_FUNCT, 5'd24, `INSTR_ITYPE_OP);
        dut.U_IM.memory[27] = rv_i(12'd7,    5'd0, `INSTR_ADDI_FUNCT, 5'd23, `INSTR_ITYPE_OP);
        dut.U_IM.memory[28] = rv_r(7'b0000000, 5'd13, 5'd23, 3'b000, 5'd24);
        dut.U_IM.memory[29] = rv_s(12'd4,    5'd24, 5'd0, 3'b010);
        dut.U_IM.memory[30] = rv_i(12'd4,    5'd0, 3'b010, 5'd25, `INSTR_LW_OP);
        dut.U_IM.memory[31] = rv_b(13'd8,    5'd25, 5'd24, `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[32] = rv_i(12'd11,   5'd0, `INSTR_ADDI_FUNCT, 5'd26, `INSTR_ITYPE_OP);
        dut.U_IM.memory[33] = rv_b(13'd8,    5'd3,  5'd24, `INSTR_BNE_FUNCT);
        dut.U_IM.memory[34] = rv_i(12'd22,   5'd0, `INSTR_ADDI_FUNCT, 5'd27, `INSTR_ITYPE_OP);
        dut.U_IM.memory[35] = rv_i(12'd1,    5'd24, `INSTR_ORI_FUNCT,  5'd28, `INSTR_ITYPE_OP);

        run_cycles(120);

        check_reg(1,  32'd5);
        check_reg(2,  32'd3);
        check_reg(3,  32'd8);
        check_reg(4,  32'd2);
        check_reg(5,  32'd1);
        check_reg(6,  32'd7);
        check_reg(7,  32'd6);
        check_reg(8,  32'd15);
        check_reg(9,  32'd96);
        check_reg(10, 32'd1);
        check_reg(11, 32'hffff_fff0);
        check_reg(12, 32'hffff_fffe);
        check_reg(13, 32'd8);
        check_reg(14, 32'd0);
        check_reg(15, 32'd0);
        check_reg(16, 32'd76);
        check_reg(17, 32'd0);
        check_reg(18, 32'd0);
        check_reg(19, 32'd88);
        check_reg(20, 32'd92);
        check_reg(21, 32'd0);
        check_reg(22, 32'd0);
        check_reg(23, 32'd7);
        check_reg(24, 32'd15);
        check_reg(25, 32'd15);
        check_reg(26, 32'd0);
        check_reg(27, 32'd0);
        check_reg(28, 32'd15);
        check_mem(0, 32'd8);
        check_mem(1, 32'd15);

        if (fail) begin
            $display("FULL PROGRAM WAVE TEST FAILED");
            $finish_and_return(1);
        end

        $display("FULL PROGRAM WAVE TEST PASSED");
        $display("Expected summary:");
        $display("x3=8 x4=2 x5=1 x6=7 x7=6 x8=15 x9=96 x10=1");
        $display("x11=0xfffffff0 x12=0xfffffffe x13=8 x16=76 x20=92");
        $display("x24=15 x25=15 x28=15 mem[0]=8 mem[1]=15");
        $display("Waveform: sim/riscv_full_program_wave_test.vcd");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
