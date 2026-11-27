`timescale 1ns / 1ps

module riscv_load_path_timing_test;
    reg clk;
    reg rst;
    reg fail;

    integer exmem_load_stalls;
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

    function id_uses_rs1;
        input [31:0] ins;
        begin
            case (ins[6:0])
                `INSTR_RTYPE_OP,
                `INSTR_ITYPE_OP,
                `INSTR_LW_OP,
                `INSTR_SW_OP,
                `INSTR_BTYPE_OP,
                `INSTR_JALR_OP: id_uses_rs1 = 1'b1;
                default:        id_uses_rs1 = 1'b0;
            endcase
        end
    endfunction

    function id_uses_rs2;
        input [31:0] ins;
        begin
            case (ins[6:0])
                `INSTR_RTYPE_OP,
                `INSTR_SW_OP,
                `INSTR_BTYPE_OP: id_uses_rs2 = 1'b1;
                default:         id_uses_rs2 = 1'b0;
            endcase
        end
    endfunction

    function id_matches_load_dest;
        input [31:0] ins;
        input [4:0] wr;
        begin
            id_matches_load_dest =
                (wr != 5'b0) &&
                ((id_uses_rs1(ins) && (ins[19:15] == wr)) ||
                 (id_uses_rs2(ins) && (ins[24:20] == wr)));
        end
    endfunction

    initial begin
        init_state();
        exmem_load_stalls = 0;
        memwb_load_stalls = 0;
        memwb_load_forward_hits = 0;
        load_rf_bypass_disabled = 0;
        wb_hold_forward_hits = 0;
        jalr_load_pred_disabled = 0;

        dut.U_IM.memory[0]  = rv_i(12'd64, 5'd0, `INSTR_ADDI_FUNCT, 5'd1,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[1]  = rv_i(12'd7,  5'd0, `INSTR_ADDI_FUNCT, 5'd2,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[2]  = rv_s(12'd0,  5'd2, 5'd1, 3'b010);
        dut.U_IM.memory[3]  = rv_i(12'd0,  5'd1, 3'b010,            5'd3,  `INSTR_LW_OP);
        dut.U_IM.memory[4]  = rv_r(7'b0000000, 5'd2, 5'd3, 3'b000,  5'd4);
        dut.U_IM.memory[5]  = rv_s(12'd4,  5'd4, 5'd1, 3'b010);
        dut.U_IM.memory[6]  = rv_i(12'd4,  5'd1, 3'b010,            5'd5,  `INSTR_LW_OP);
        dut.U_IM.memory[7]  = rv_s(12'd8,  5'd5, 5'd1, 3'b010);
        dut.U_IM.memory[8]  = rv_i(12'd8,  5'd1, 3'b010,            5'd6,  `INSTR_LW_OP);
        dut.U_IM.memory[9]  = rv_i(12'd1,  5'd6, `INSTR_ADDI_FUNCT, 5'd7,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[10] = rv_i(12'd0,  5'd1, 3'b010,            5'd8,  `INSTR_LW_OP);
        dut.U_IM.memory[11] = rv_b(13'd8,  5'd2, 5'd8, `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[12] = rv_i(12'd99, 5'd0, `INSTR_ADDI_FUNCT, 5'd9,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[13] = rv_i(12'd11, 5'd0, `INSTR_ADDI_FUNCT, 5'd9,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[14] = rv_i(12'd12, 5'd1, 3'b010,            5'd10, `INSTR_LW_OP);
        dut.U_IM.memory[15] = rv_i(12'd0,  5'd10, 3'b000,           5'd0,  `INSTR_JALR_OP);
        dut.U_IM.memory[16] = rv_i(12'd99, 5'd0, `INSTR_ADDI_FUNCT, 5'd11, `INSTR_ITYPE_OP);
        dut.U_IM.memory[17] = rv_i(12'd22, 5'd0, `INSTR_ADDI_FUNCT, 5'd11, `INSTR_ITYPE_OP);

        dut.U_DM.memory[19] = 32'd68;

        run_cycles(220);

        check_reg(3,  32'd7);
        check_reg(4,  32'd14);
        check_reg(5,  32'd14);
        check_reg(6,  32'd14);
        check_reg(7,  32'd15);
        check_reg(8,  32'd7);
        check_reg(9,  32'd11);
        check_reg(10, 32'd68);
        check_reg(11, 32'd22);
        check_mem(16, 32'd7);
        check_mem(17, 32'd14);
        check_mem(18, 32'd14);

        if (exmem_load_stalls < 2) begin
            $display("FAIL: expected EX/MEM load dependency stalls, saw %0d", exmem_load_stalls);
            fail = 1'b1;
        end

        if (memwb_load_stalls != 0) begin
            $display("FAIL: MEM/WB load dependency should use WB-hold forwarding, saw %0d C2 stalls",
                     memwb_load_stalls);
            fail = 1'b1;
        end

        if (load_rf_bypass_disabled < 2) begin
            $display("FAIL: expected RF bypass disabled for load writeback, saw %0d", load_rf_bypass_disabled);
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
            $display("LOAD PATH TIMING TEST FAILED");
            $finish_and_return(1);
        end

        $display("LOAD PATH TIMING TEST PASSED");
        $display("  EX/MEM load stalls: %0d", exmem_load_stalls);
        $display("  MEM/WB load stalls: %0d", memwb_load_stalls);
        $display("  load RF bypass disabled: %0d", load_rf_bypass_disabled);
        $display("  WB-hold forward hits: %0d", wb_hold_forward_hits);
        $display("  JALR load prediction disabled: %0d", jalr_load_pred_disabled);
        $finish;
    end

    always @(negedge clk) begin
        if (!rst) begin
            if (dut.exmem_valid && dut.exmem_RFWrite &&
                (dut.exmem_WDSel == `WDSel_FromMEM) &&
                id_matches_load_dest(dut.out_ins, dut.exmem_WR) &&
                !dut.PCWrite && !dut.IRWrite && dut.PipeFlushIDEX) begin
                exmem_load_stalls = exmem_load_stalls + 1;
            end

            if (dut.memwb_valid && dut.memwb_RFWrite &&
                (dut.memwb_WDSel == `WDSel_FromMEM)) begin
                load_rf_bypass_disabled = load_rf_bypass_disabled + 1;
            end

            if (dut.memwb_valid && dut.memwb_RFWrite &&
                (dut.memwb_WDSel == `WDSel_FromMEM) &&
                id_matches_load_dest(dut.out_ins, dut.memwb_WR) &&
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
