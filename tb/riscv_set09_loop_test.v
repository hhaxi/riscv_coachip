`timescale 1ns / 1ps

module riscv_set09_loop_test;
    reg clk;
    reg rst;
    reg fail;
    integer branch_redirect_count;
    reg seen_predicted_loop_branch;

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

    initial begin
        $dumpfile("sim/riscv_set09_loop_test.vcd");
        $dumpvars(0, riscv_set09_loop_test);
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            branch_redirect_count <= 0;
            seen_predicted_loop_branch <= 1'b0;
        end
        else if (dut.pc_redirect && dut.is_branch_ex) begin
            branch_redirect_count <= branch_redirect_count + 1;
        end
        else if ((dut.PC == 32'd20) && dut.pred_taken_if && dut.pred_is_branch_if) begin
            seen_predicted_loop_branch <= 1'b1;
        end
    end

    initial begin
        init_state();

        dut.U_IM.memory[0] = rv_i(12'd0,   5'd0, `INSTR_ADDI_FUNCT, 5'd1, `INSTR_ITYPE_OP);
        dut.U_IM.memory[1] = rv_i(12'd4,   5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[2] = rv_i(12'd3,   5'd0, `INSTR_ADDI_FUNCT, 5'd3, `INSTR_ITYPE_OP);
        dut.U_IM.memory[3] = rv_r(7'b0000000, 5'd3, 5'd1, 3'b000, 5'd1);
        dut.U_IM.memory[4] = rv_i(12'hfff, 5'd2, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP);
        dut.U_IM.memory[5] = rv_b(13'h1ff8, 5'd0, 5'd2, `INSTR_BNE_FUNCT);
        dut.U_IM.memory[6] = rv_s(12'd0,   5'd1, 5'd0, 3'b010);
        dut.U_IM.memory[7] = rv_i(12'd0,   5'd0, 3'b010, 5'd4, `INSTR_LW_OP);

        run_cycles(180);

        check_reg(1, 32'd12);
        check_reg(2, 32'd0);
        check_reg(4, 32'd12);
        check_mem(0, 32'd12);

        if (branch_redirect_count != 2) begin
            $display("FAIL: expected 2 loop-branch redirects with prediction, got %0d", branch_redirect_count);
            fail = 1'b1;
        end
        if (!seen_predicted_loop_branch) begin
            $display("FAIL: expected taken loop branch prediction to be observed at PC 20");
            fail = 1'b1;
        end

        if (fail) begin
            $display("SET09 LOOP FAILED");
            $finish_and_return(1);
        end

        $display("SET09 LOOP PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
