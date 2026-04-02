`include "instruction_def.v"
`include "ctrl_signal_def.v"

localparam [31:0] TEST_NOP = 32'h0000_0013;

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

function [31:0] rv_j;
    input [20:0] imm;
    input [4:0] rd;
    reg [20:1] bits;
    begin
        bits = imm[20:1];
        rv_j = {bits[20], bits[10:1], bits[11], bits[19:12], rd, `INSTR_JAL_OP};
    end
endfunction

task init_state;
    integer j;
    begin
        clk = 1'b0;
        rst = 1'b1;
        fail = 1'b0;

        for (j = 0; j < 1024; j = j + 1) begin
            dut.U_IM.memory[j] = TEST_NOP;
            dut.U_DM.memory[j] = 32'h0;
        end

        for (j = 0; j < 32; j = j + 1) begin
            dut.U_RF.register[j] = 32'h0;
        end
    end
endtask

task run_cycles;
    input integer cycles;
    integer j;
    begin
        #15 rst = 1'b0;
        for (j = 0; j < cycles; j = j + 1) begin
            @(posedge clk);
        end
    end
endtask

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

task check_trap;
    input expected_trap;
    input [2:0] expected_cause;
    begin
        if (dut.trap !== expected_trap) begin
            $display("FAIL: trap expected %0d, got %0d", expected_trap, dut.trap);
            fail = 1'b1;
        end
        if (dut.trap_cause !== expected_cause) begin
            $display("FAIL: trap_cause expected 0x%0x, got 0x%0x", expected_cause, dut.trap_cause);
            fail = 1'b1;
        end
    end
endtask
