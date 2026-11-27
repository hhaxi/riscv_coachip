`timescale 1ns / 1ps
`include "instruction_def.v"

module riscv_instr_test;
    reg clk;
    reg rst;
    reg fail;
    integer i;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    function [31:0] rv_r;
        input [6:0] funct7;
        input [4:0] rs2;
        input [4:0] rs1;
        input [2:0] funct3;
        input [4:0] rd;
        begin
            rv_r = {funct7, rs2, rs1, funct3, rd, `INSTR_RTYPE_OP};
        end
    endfunction

    function [31:0] rv_i;
        input [11:0] imm;
        input [4:0] rs1;
        input [2:0] funct3;
        input [4:0] rd;
        input [6:0] opcode;
        begin
            rv_i = {imm, rs1, funct3, rd, opcode};
        end
    endfunction

    function [31:0] rv_s;
        input [11:0] imm;
        input [4:0] rs2;
        input [4:0] rs1;
        input [2:0] funct3;
        begin
            rv_s = {imm[11:5], rs2, rs1, funct3, imm[4:0], `INSTR_SW_OP};
        end
    endfunction

    function [31:0] rv_b;
        input [12:0] imm;
        input [4:0] rs2;
        input [4:0] rs1;
        input [2:0] funct3;
        begin
            rv_b = {imm[12], imm[10:5], rs2, rs1, funct3, imm[4:1], imm[11], `INSTR_BTYPE_OP};
        end
    endfunction

    task check_reg;
        input integer idx;
        input [31:0] expected;
        begin
            if (dut.U_RF.register[idx] !== expected) begin
                $display("FAIL: x%0d expected 0x%08x, got 0x%08x", idx, expected, dut.U_RF.register[idx]);
                fail = 1'b1;
            end
        end
    endtask

    task check_mem;
        input integer idx;
        input [31:0] expected;
        begin
            if (dut.U_DM.memory[idx] !== expected) begin
                $display("FAIL: mem[%0d] expected 0x%08x, got 0x%08x", idx, expected, dut.U_DM.memory[idx]);
                fail = 1'b1;
            end
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        fail = 1'b0;

        for (i = 0; i < 1024; i = i + 1) begin
            dut.U_IM.memory[i] = 32'h0000_0013;
            dut.U_DM.memory[i] = 32'h0;
        end

        for (i = 0; i < 32; i = i + 1) begin
            dut.U_RF.register[i] = 32'h0;
        end

        dut.U_IM.memory[0]  = rv_i(12'd5,    5'd0, `INSTR_ADDI_FUNCT, 5'd1,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[1]  = rv_i(12'd3,    5'd0, `INSTR_ADDI_FUNCT, 5'd2,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[2]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b000, 5'd3);
        dut.U_IM.memory[3]  = rv_r(7'b0100000, 5'd2,  5'd1, 3'b000, 5'd4);
        dut.U_IM.memory[4]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b111, 5'd5);
        dut.U_IM.memory[5]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b110, 5'd6);
        dut.U_IM.memory[6]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b100, 5'd7);
        dut.U_IM.memory[7]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b001, 5'd8);
        dut.U_IM.memory[8]  = rv_r(7'b0000000, 5'd2,  5'd8, 3'b101, 5'd9);
        dut.U_IM.memory[9]  = rv_i(12'hff0,  5'd0, `INSTR_ADDI_FUNCT, 5'd10, `INSTR_ITYPE_OP);
        dut.U_IM.memory[10] = rv_r(7'b0100000, 5'd2,  5'd10, 3'b101, 5'd11);
        dut.U_IM.memory[11] = rv_i(12'd12,   5'd2, `INSTR_ORI_FUNCT,  5'd12, `INSTR_ITYPE_OP);
        dut.U_IM.memory[12] = rv_b(13'd8,    5'd3,  5'd3, `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[13] = rv_i(12'd99,   5'd0, `INSTR_ADDI_FUNCT, 5'd13, `INSTR_ITYPE_OP);
        dut.U_IM.memory[14] = rv_b(13'd8,    5'd2,  5'd1, `INSTR_BNE_FUNCT);
        dut.U_IM.memory[15] = rv_i(12'd77,   5'd0, `INSTR_ADDI_FUNCT, 5'd13, `INSTR_ITYPE_OP);
        dut.U_IM.memory[16] = rv_s(12'd8,    5'd8,  5'd0, 3'b010);
        dut.U_IM.memory[17] = rv_i(12'd8,    5'd0, 3'b010, 5'd14, `INSTR_LW_OP);
        dut.U_IM.memory[18] = rv_b(13'd8,    5'd2,  5'd1, `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[19] = rv_i(12'd22,   5'd0, `INSTR_ADDI_FUNCT, 5'd15, `INSTR_ITYPE_OP);
        dut.U_IM.memory[20] = rv_b(13'd8,    5'd3,  5'd3, `INSTR_BNE_FUNCT);
        dut.U_IM.memory[21] = rv_i(12'd33,   5'd0, `INSTR_ADDI_FUNCT, 5'd16, `INSTR_ITYPE_OP);
        dut.U_IM.memory[22] = rv_b(13'd0,    5'd0,  5'd0, `INSTR_BEQ_FUNCT);

        #15 rst = 1'b0;

        repeat (90) @(posedge clk);

        check_reg(0,  32'h0000_0000);
        check_reg(1,  32'h0000_0005);
        check_reg(2,  32'h0000_0003);
        check_reg(3,  32'h0000_0008);
        check_reg(4,  32'h0000_0002);
        check_reg(5,  32'h0000_0001);
        check_reg(6,  32'h0000_0007);
        check_reg(7,  32'h0000_0006);
        check_reg(8,  32'h0000_0028);
        check_reg(9,  32'h0000_0005);
        check_reg(10, 32'hffff_fff0);
        check_reg(11, 32'hffff_fffe);
        check_reg(12, 32'h0000_000f);
        check_reg(13, 32'h0000_0000);
        check_reg(14, 32'h0000_0028);
        check_reg(15, 32'h0000_0016);
        check_reg(16, 32'h0000_0021);
        check_mem(2,  32'h0000_0028);

        if (fail) begin
            $display("TEST FAILED");
            $finish_and_return(1);
        end

        $display("TEST PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
