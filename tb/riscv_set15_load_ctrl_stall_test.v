`timescale 1ns / 1ps
`include "ctrl_signal_def.v"

module riscv_set15_load_ctrl_stall_test;
    reg clk;
    reg rst;
    reg fail;
    integer branch_stall_count;
    integer jalr_stall_count;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    wire [31:0] rf_x0  = dut.U_RF.register[0];
    wire [31:0] rf_x1  = dut.U_RF.register[1];
    wire [31:0] rf_x2  = dut.U_RF.register[2];
    wire [31:0] rf_x3  = dut.U_RF.register[3];
    wire [31:0] rf_x4  = dut.U_RF.register[4];
    wire [31:0] rf_x5  = dut.U_RF.register[5];
    wire [31:0] rf_x6  = dut.U_RF.register[6];
    wire [31:0] rf_x7  = dut.U_RF.register[7];
    wire [31:0] rf_x8  = dut.U_RF.register[8];
    wire [31:0] rf_x9  = dut.U_RF.register[9];
    wire [31:0] rf_x10 = dut.U_RF.register[10];
    wire [31:0] rf_x11 = dut.U_RF.register[11];
    wire [31:0] rf_x12 = dut.U_RF.register[12];
    wire [31:0] rf_x13 = dut.U_RF.register[13];
    wire [31:0] rf_x14 = dut.U_RF.register[14];
    wire [31:0] rf_x15 = dut.U_RF.register[15];
    wire [31:0] rf_x16 = dut.U_RF.register[16];
    wire [31:0] rf_x17 = dut.U_RF.register[17];
    wire [31:0] rf_x18 = dut.U_RF.register[18];
    wire [31:0] rf_x19 = dut.U_RF.register[19];
    wire [31:0] rf_x20 = dut.U_RF.register[20];
    wire [31:0] rf_x21 = dut.U_RF.register[21];
    wire [31:0] rf_x22 = dut.U_RF.register[22];
    wire [31:0] rf_x23 = dut.U_RF.register[23];
    wire [31:0] rf_x24 = dut.U_RF.register[24];
    wire [31:0] rf_x25 = dut.U_RF.register[25];
    wire [31:0] rf_x26 = dut.U_RF.register[26];
    wire [31:0] rf_x27 = dut.U_RF.register[27];
    wire [31:0] rf_x28 = dut.U_RF.register[28];
    wire [31:0] rf_x29 = dut.U_RF.register[29];
    wire [31:0] rf_x30 = dut.U_RF.register[30];
    wire [31:0] rf_x31 = dut.U_RF.register[31];

    `include "riscv_test_common.vh"

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            branch_stall_count <= 0;
            jalr_stall_count <= 0;
        end
        else if (dut.stall) begin
            if (dut.opcode == `INSTR_BTYPE_OP) begin
                branch_stall_count <= branch_stall_count + 1;
            end
            if (dut.opcode == `INSTR_JALR_OP) begin
                jalr_stall_count <= jalr_stall_count + 1;
            end
        end
    end

    initial begin
        $dumpfile("sim/riscv_set15_load_ctrl_stall_test.vcd");
        $dumpvars(0, riscv_set15_load_ctrl_stall_test);
    end

    initial begin
        init_state();

        dut.U_DM.memory[0] = 32'd5;
        dut.U_DM.memory[1] = 32'd32;

        dut.U_IM.memory[0] = rv_i(12'd5,  5'd0, `INSTR_ADDI_FUNCT, 5'd4, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd0,  5'd0, 3'b010,            5'd3, `INSTR_LW_OP);
        dut.U_IM.memory[2] = rv_b(13'd8,  5'd4, 5'd3,              `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[3] = rv_i(12'd99, 5'd0, `INSTR_ADDI_FUNCT, 5'd10, `INSTR_ITYPE_OP);
        dut.U_IM.memory[4] = rv_i(12'd4,  5'd0, 3'b010,            5'd5, `INSTR_LW_OP);
        dut.U_IM.memory[5] = rv_i(12'd0,  5'd5, 3'b000,            5'd6, `INSTR_JALR_OP);
        dut.U_IM.memory[6] = rv_i(12'd88, 5'd0, `INSTR_ADDI_FUNCT, 5'd11, `INSTR_ITYPE_OP);
        dut.U_IM.memory[7] = rv_i(12'd77, 5'd0, `INSTR_ADDI_FUNCT, 5'd12, `INSTR_ITYPE_OP);
        dut.U_IM.memory[8] = rv_i(12'd9,  5'd0, `INSTR_ADDI_FUNCT, 5'd7,  `INSTR_ITYPE_OP);

        run_cycles(40);

        check_reg(3, 32'd5);
        check_reg(4, 32'd5);
        check_reg(5, 32'd32);
        check_reg(6, 32'd24);
        check_reg(7, 32'd9);
        check_reg(10, 32'd0);
        check_reg(11, 32'd0);
        check_reg(12, 32'd0);

        if (branch_stall_count != 2) begin
            $display("FAIL: expected 2 branch dependency stalls, got %0d", branch_stall_count);
            fail = 1'b1;
        end
        if (jalr_stall_count != 2) begin
            $display("FAIL: expected 2 jalr dependency stalls, got %0d", jalr_stall_count);
            fail = 1'b1;
        end

        if (fail) begin
            $display("LOAD CTRL STALL TEST FAILED");
            $finish_and_return(1);
        end

        $display("LOAD CTRL STALL TEST PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
