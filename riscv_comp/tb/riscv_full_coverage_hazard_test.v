`timescale 1ns / 1ps

module riscv_full_coverage_hazard_test;
    reg clk;
    reg rst;
    reg fail;

    integer exmem_forward_hits;
    integer memwb_forward_hits;
    integer load_stalls;
    integer redirects;
    integer memwb_load_stalls;
    integer memwb_load_forward_hits;
    integer load_rf_bypass_disabled;
    integer wb_hold_forward_hits;
    integer jalr_load_pred_disabled;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    `include "riscv_test_common.vh"
    `include "ctrl_signal_def.v"

    wire [31:0] gpr00 = dut.U_RF.register[0];
    wire [31:0] gpr01 = dut.U_RF.register[1];
    wire [31:0] gpr02 = dut.U_RF.register[2];
    wire [31:0] gpr03 = dut.U_RF.register[3];
    wire [31:0] gpr04 = dut.U_RF.register[4];
    wire [31:0] gpr05 = dut.U_RF.register[5];
    wire [31:0] gpr06 = dut.U_RF.register[6];
    wire [31:0] gpr07 = dut.U_RF.register[7];
    wire [31:0] gpr08 = dut.U_RF.register[8];
    wire [31:0] gpr09 = dut.U_RF.register[9];
    wire [31:0] gpr10 = dut.U_RF.register[10];
    wire [31:0] gpr11 = dut.U_RF.register[11];
    wire [31:0] gpr12 = dut.U_RF.register[12];
    wire [31:0] gpr13 = dut.U_RF.register[13];
    wire [31:0] gpr14 = dut.U_RF.register[14];
    wire [31:0] gpr15 = dut.U_RF.register[15];
    wire [31:0] gpr16 = dut.U_RF.register[16];
    wire [31:0] gpr17 = dut.U_RF.register[17];
    wire [31:0] gpr18 = dut.U_RF.register[18];
    wire [31:0] gpr19 = dut.U_RF.register[19];
    wire [31:0] gpr20 = dut.U_RF.register[20];
    wire [31:0] gpr21 = dut.U_RF.register[21];
    wire [31:0] gpr22 = dut.U_RF.register[22];
    wire [31:0] gpr23 = dut.U_RF.register[23];
    wire [31:0] gpr24 = dut.U_RF.register[24];
    wire [31:0] gpr25 = dut.U_RF.register[25];
    wire [31:0] gpr26 = dut.U_RF.register[26];
    wire [31:0] gpr27 = dut.U_RF.register[27];
    wire [31:0] gpr28 = dut.U_RF.register[28];
    wire [31:0] gpr29 = dut.U_RF.register[29];
    wire [31:0] gpr30 = dut.U_RF.register[30];
    wire [31:0] gpr31 = dut.U_RF.register[31];

    initial begin
        $dumpfile("sim/riscv_full_coverage_hazard_test.vcd");
        $dumpvars(0, riscv_full_coverage_hazard_test);
    end

    initial begin
        init_state();
        exmem_forward_hits = 0;
        memwb_forward_hits = 0;
        load_stalls = 0;
        redirects = 0;
        memwb_load_stalls = 0;
        memwb_load_forward_hits = 0;
        load_rf_bypass_disabled = 0;
        wb_hold_forward_hits = 0;
        jalr_load_pred_disabled = 0;

        dut.U_IM.memory[0]  = rv_i(12'd128, 5'd0,  `INSTR_ADDI_FUNCT, 5'd1,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[1]  = rv_i(12'd5,   5'd0,  `INSTR_ADDI_FUNCT, 5'd2,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[2]  = rv_i(12'd3,   5'd0,  `INSTR_ADDI_FUNCT, 5'd3,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[3]  = rv_r(7'b0000000, 5'd3,  5'd2,  3'b000, 5'd4);
        dut.U_IM.memory[4]  = rv_r(7'b0100000, 5'd3,  5'd4,  3'b000, 5'd5);
        dut.U_IM.memory[5]  = rv_r(7'b0000000, 5'd5,  5'd4,  3'b111, 5'd6);
        dut.U_IM.memory[6]  = rv_r(7'b0000000, 5'd5,  5'd4,  3'b110,  5'd7);
        dut.U_IM.memory[7]  = rv_r(7'b0000000, 5'd5,  5'd7,  3'b100, 5'd8);
        dut.U_IM.memory[8]  = rv_r(7'b0000000, 5'd3,  5'd2,  3'b001, 5'd9);
        dut.U_IM.memory[9]  = rv_r(7'b0000000, 5'd3,  5'd9,  3'b101, 5'd10);
        dut.U_IM.memory[10] = rv_i(12'hff0,  5'd0,  `INSTR_ADDI_FUNCT, 5'd11, `INSTR_ITYPE_OP);
        dut.U_IM.memory[11] = rv_r(7'b0100000, 5'd3,  5'd11, 3'b101, 5'd12);
        dut.U_IM.memory[12] = rv_i(12'd12,  5'd3,  `INSTR_ORI_FUNCT,  5'd13, `INSTR_ITYPE_OP);
        dut.U_IM.memory[13] = rv_s(12'd0,   5'd9,  5'd1,  3'b010);
        dut.U_IM.memory[14] = rv_i(12'd0,   5'd1,  3'b010,            5'd14, `INSTR_LW_OP);
        dut.U_IM.memory[15] = rv_r(7'b0000000, 5'd2,  5'd14, 3'b000, 5'd15);
        dut.U_IM.memory[16] = rv_s(12'd4,   5'd15, 5'd1,  3'b010);
        dut.U_IM.memory[17] = rv_i(12'd4,   5'd1,  3'b010,            5'd16, `INSTR_LW_OP);
        dut.U_IM.memory[18] = rv_s(12'd8,   5'd16, 5'd1,  3'b010);
        dut.U_IM.memory[19] = rv_i(12'd8,   5'd1,  3'b010,            5'd17, `INSTR_LW_OP);
        dut.U_IM.memory[20] = rv_b(13'd8,   5'd15, 5'd17, `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[21] = rv_i(12'd99,  5'd0,  `INSTR_ADDI_FUNCT, 5'd18, `INSTR_ITYPE_OP);
        dut.U_IM.memory[22] = rv_i(12'd18,  5'd0,  `INSTR_ADDI_FUNCT, 5'd18, `INSTR_ITYPE_OP);
        dut.U_IM.memory[23] = rv_b(13'd8,   5'd3,  5'd2,  `INSTR_BNE_FUNCT);
        dut.U_IM.memory[24] = rv_i(12'd99,  5'd0,  `INSTR_ADDI_FUNCT, 5'd19, `INSTR_ITYPE_OP);
        dut.U_IM.memory[25] = rv_i(12'd19,  5'd0,  `INSTR_ADDI_FUNCT, 5'd19, `INSTR_ITYPE_OP);
        dut.U_IM.memory[26] = rv_b(13'd8,   5'd3,  5'd2,  `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[27] = rv_i(12'd20,  5'd0,  `INSTR_ADDI_FUNCT, 5'd20, `INSTR_ITYPE_OP);
        dut.U_IM.memory[28] = rv_b(13'd8,   5'd4,  5'd4,  `INSTR_BNE_FUNCT);
        dut.U_IM.memory[29] = rv_i(12'd21,  5'd0,  `INSTR_ADDI_FUNCT, 5'd21, `INSTR_ITYPE_OP);
        dut.U_IM.memory[30] = rv_j(21'd8, 5'd22);
        dut.U_IM.memory[31] = rv_i(12'd99,  5'd0,  `INSTR_ADDI_FUNCT, 5'd23, `INSTR_ITYPE_OP);
        dut.U_IM.memory[32] = rv_i(12'd23,  5'd0,  `INSTR_ADDI_FUNCT, 5'd23, `INSTR_ITYPE_OP);
        dut.U_IM.memory[33] = rv_i(12'd12,  5'd1,  3'b010,            5'd24, `INSTR_LW_OP);
        dut.U_IM.memory[34] = rv_i(12'd0,   5'd24, 3'b000,            5'd25, `INSTR_JALR_OP);
        dut.U_IM.memory[35] = rv_i(12'd99,  5'd0,  `INSTR_ADDI_FUNCT, 5'd26, `INSTR_ITYPE_OP);
        dut.U_IM.memory[36] = rv_i(12'd88,  5'd0,  `INSTR_ADDI_FUNCT, 5'd26, `INSTR_ITYPE_OP);
        dut.U_IM.memory[37] = rv_i(12'd26,  5'd0,  `INSTR_ADDI_FUNCT, 5'd26, `INSTR_ITYPE_OP);
        dut.U_IM.memory[38] = rv_r(7'b0000000, 5'd16, 5'd15, 3'b000, 5'd27);
        dut.U_IM.memory[39] = rv_s(12'd16,  5'd27, 5'd1,  3'b010);
        dut.U_IM.memory[40] = rv_i(12'd16,  5'd1,  3'b010,            5'd28, `INSTR_LW_OP);
        dut.U_IM.memory[41] = rv_r(7'b0000000, 5'd27, 5'd28, 3'b000, 5'd29);

        dut.U_DM.memory[35] = 32'd148;

        run_cycles(260);

        check_reg(0,  32'd0);
        check_reg(1,  32'd128);
        check_reg(2,  32'd5);
        check_reg(3,  32'd3);
        check_reg(4,  32'd8);
        check_reg(5,  32'd5);
        check_reg(6,  32'd0);
        check_reg(7,  32'd13);
        check_reg(8,  32'd8);
        check_reg(9,  32'd40);
        check_reg(10, 32'd5);
        check_reg(11, 32'hffff_fff0);
        check_reg(12, 32'hffff_fffe);
        check_reg(13, 32'd15);
        check_reg(14, 32'd40);
        check_reg(15, 32'd45);
        check_reg(16, 32'd45);
        check_reg(17, 32'd45);
        check_reg(18, 32'd18);
        check_reg(19, 32'd19);
        check_reg(20, 32'd20);
        check_reg(21, 32'd21);
        check_reg(22, 32'd124);
        check_reg(23, 32'd23);
        check_reg(24, 32'd148);
        check_reg(25, 32'd140);
        check_reg(26, 32'd26);
        check_reg(27, 32'd90);
        check_reg(28, 32'd90);
        check_reg(29, 32'd180);
        check_mem(32, 32'd40);
        check_mem(33, 32'd45);
        check_mem(34, 32'd45);
        check_mem(36, 32'd90);

        if (exmem_forward_hits < 3) begin
            $display("FAIL: expected EX/MEM forwarding, saw %0d", exmem_forward_hits);
            fail = 1'b1;
        end

        if (memwb_forward_hits < 2) begin
            $display("FAIL: expected MEM/WB non-load forwarding, saw %0d", memwb_forward_hits);
            fail = 1'b1;
        end

        if (load_stalls < 4) begin
            $display("FAIL: expected several load hazard stalls, saw %0d", load_stalls);
            fail = 1'b1;
        end

        if (redirects < 2) begin
            $display("FAIL: expected control redirects, saw %0d", redirects);
            fail = 1'b1;
        end

        if (memwb_load_stalls != 0) begin
            $display("FAIL: MEM/WB load dependency should use WB-hold forwarding, saw %0d C2 stalls",
                     memwb_load_stalls);
            fail = 1'b1;
        end

        if (load_rf_bypass_disabled < 2) begin
            $display("FAIL: expected RF bypass disabled for load writeback, saw %0d",
                     load_rf_bypass_disabled);
            fail = 1'b1;
        end

        if (wb_hold_forward_hits < 2) begin
            $display("FAIL: expected WB-hold forwarding after load dependency, saw %0d",
                     wb_hold_forward_hits);
            fail = 1'b1;
        end

        if (jalr_load_pred_disabled < 1) begin
            $display("FAIL: expected JALR prediction disabled while rs1 load is in MEM/WB");
            fail = 1'b1;
        end

        if (memwb_load_forward_hits != 0) begin
            $display("FAIL: load should not forward from MEM/WB after RF bypass cut, saw %0d",
                     memwb_load_forward_hits);
            fail = 1'b1;
        end

        if (fail) begin
            $display("FULL COVERAGE HAZARD TEST FAILED");
            $finish_and_return(1);
        end

        $display("FULL COVERAGE HAZARD TEST PASSED");
        $display("  EX/MEM forward hits: %0d", exmem_forward_hits);
        $display("  MEM/WB forward hits: %0d", memwb_forward_hits);
        $display("  load stalls: %0d", load_stalls);
        $display("  MEM/WB load stalls: %0d", memwb_load_stalls);
        $display("  redirects: %0d", redirects);
        $display("  load RF bypass disabled: %0d", load_rf_bypass_disabled);
        $display("  WB-hold forward hits: %0d", wb_hold_forward_hits);
        $display("  JALR load prediction disabled: %0d", jalr_load_pred_disabled);
        $finish;
    end

    always @(negedge clk) begin
        if (!rst) begin
            if (dut.idex_valid) begin
                if (dut.U_ControlUnit.match_ex_rs1_exmem ||
                    dut.U_ControlUnit.match_ex_rs2_exmem) begin
                    exmem_forward_hits = exmem_forward_hits + 1;
                end

                if (dut.U_ControlUnit.match_ex_rs1_memwb ||
                    dut.U_ControlUnit.match_ex_rs2_memwb) begin
                    memwb_forward_hits = memwb_forward_hits + 1;
                end
            end

            if (!dut.PCWrite && !dut.IRWrite && dut.PipeFlushIDEX && !dut.PipeRedirect) begin
                load_stalls = load_stalls + 1;
            end

            if (dut.PipeRedirect) begin
                redirects = redirects + 1;
            end

            if (dut.memwb_valid && dut.memwb_RFWrite &&
                (dut.memwb_WDSel == `WDSel_FromMEM)) begin
                load_rf_bypass_disabled = load_rf_bypass_disabled + 1;
            end

            if (dut.memwb_valid && dut.memwb_RFWrite &&
                (dut.memwb_WDSel == `WDSel_FromMEM) &&
                (((dut.out_ins[19:15] == dut.memwb_WR) &&
                  ((dut.out_ins[6:0] == `INSTR_RTYPE_OP) ||
                   (dut.out_ins[6:0] == `INSTR_ITYPE_OP) ||
                   (dut.out_ins[6:0] == `INSTR_LW_OP) ||
                   (dut.out_ins[6:0] == `INSTR_SW_OP) ||
                   (dut.out_ins[6:0] == `INSTR_BTYPE_OP) ||
                   (dut.out_ins[6:0] == `INSTR_JALR_OP))) ||
                 ((dut.out_ins[24:20] == dut.memwb_WR) &&
                  ((dut.out_ins[6:0] == `INSTR_RTYPE_OP) ||
                   (dut.out_ins[6:0] == `INSTR_SW_OP) ||
                   (dut.out_ins[6:0] == `INSTR_BTYPE_OP)))) &&
                !dut.PCWrite && !dut.IRWrite && dut.PipeFlushIDEX) begin
                memwb_load_stalls = memwb_load_stalls + 1;
            end

            if (dut.idex_valid && dut.memwb_valid && dut.memwb_RFWrite &&
                (dut.memwb_WDSel == `WDSel_FromMEM) &&
                (dut.U_ControlUnit.match_ex_rs1_memwb ||
                 dut.U_ControlUnit.match_ex_rs2_memwb)) begin
                memwb_load_forward_hits = memwb_load_forward_hits + 1;
            end

            if (dut.idex_valid &&
                (dut.U_ControlUnit.match_ex_rs1_wb ||
                 dut.U_ControlUnit.match_ex_rs2_wb)) begin
                wb_hold_forward_hits = wb_hold_forward_hits + 1;
            end

            if (dut.memwb_valid && dut.memwb_RFWrite &&
                (dut.memwb_WDSel == `WDSel_FromMEM) &&
                (dut.out_ins[6:0] == `INSTR_JALR_OP) &&
                (dut.out_ins[19:15] == dut.memwb_WR) &&
                dut.PCWrite && dut.IRWrite && !dut.PredTaken_id) begin
                jalr_load_pred_disabled = jalr_load_pred_disabled + 1;
            end
        end
    end

    always #5 clk = ~clk;
endmodule
