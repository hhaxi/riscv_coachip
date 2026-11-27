`timescale 1ns / 1ps

module riscv_hazard_timing_test;
    reg clk;
    reg rst;
    reg fail;

    integer stall_count;
    integer load_use_stall_count;
    integer load_branch_idex_stall_count;
    integer load_branch_exmem_stall_count;
    integer load_branch_memwb_stall_count;
    integer redirect_count;
    integer forward_exmem_a_count;
    integer forward_exmem_b_count;
    integer forward_memwb_a_count;
    integer forward_memwb_b_count;
    integer forward_wbhold_a_count;
    integer forward_wbhold_b_count;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    `include "riscv_test_common.vh"

    task run_and_check_timing;
        input integer cycles;
        integer j;
        reg [31:0] pc_before;
        reg [31:0] ir_before;
        reg stall_before;
        reg redirect_before;
        begin
            #15 rst = 1'b0;
            for (j = 0; j < cycles; j = j + 1) begin
                @(negedge clk);
                pc_before = dut.PC;
                ir_before = dut.out_ins;
                stall_before = !dut.PCWrite && !dut.IRWrite &&
                               dut.PipeFlushIDEX && !dut.PipeRedirect;
                redirect_before = dut.PipeRedirect;

                if (dut.idex_valid && dut.U_ControlUnit.match_ex_rs1_exmem) begin
                    forward_exmem_a_count = forward_exmem_a_count + 1;
                end
                if (dut.idex_valid && dut.U_ControlUnit.match_ex_rs2_exmem) begin
                    forward_exmem_b_count = forward_exmem_b_count + 1;
                end
                if (dut.idex_valid && dut.U_ControlUnit.match_ex_rs1_memwb) begin
                    forward_memwb_a_count = forward_memwb_a_count + 1;
                end
                if (dut.idex_valid && dut.U_ControlUnit.match_ex_rs2_memwb) begin
                    forward_memwb_b_count = forward_memwb_b_count + 1;
                end
                if (dut.idex_valid && dut.U_ControlUnit.match_ex_rs1_wb) begin
                    forward_wbhold_a_count = forward_wbhold_a_count + 1;
                end
                if (dut.idex_valid && dut.U_ControlUnit.match_ex_rs2_wb) begin
                    forward_wbhold_b_count = forward_wbhold_b_count + 1;
                end

                if (stall_before) begin
                    stall_count = stall_count + 1;
                    if (dut.idex_valid && (dut.idex_WDSel == `WDSel_FromMEM)) begin
                        load_use_stall_count = load_use_stall_count + 1;
                    end
                    if ((dut.out_ins[6:0] == `INSTR_BTYPE_OP) &&
                        dut.idex_valid && (dut.idex_WDSel == `WDSel_FromMEM)) begin
                        load_branch_idex_stall_count = load_branch_idex_stall_count + 1;
                    end
                    if ((dut.out_ins[6:0] == `INSTR_BTYPE_OP) &&
                        dut.exmem_valid && (dut.exmem_WDSel == `WDSel_FromMEM)) begin
                        load_branch_exmem_stall_count = load_branch_exmem_stall_count + 1;
                    end
                    if ((dut.out_ins[6:0] == `INSTR_BTYPE_OP) &&
                        dut.memwb_valid && (dut.memwb_WDSel == `WDSel_FromMEM)) begin
                        load_branch_memwb_stall_count = load_branch_memwb_stall_count + 1;
                    end
                end

                @(posedge clk);
                #1;

                if (stall_before) begin
                    if (dut.PC !== pc_before) begin
                        $display("FAIL: PC changed during stall, before=0x%08x after=0x%08x",
                                 pc_before, dut.PC);
                        fail = 1'b1;
                    end
                    if (dut.out_ins !== ir_before) begin
                        $display("FAIL: IR changed during stall, before=0x%08x after=0x%08x",
                                 ir_before, dut.out_ins);
                        fail = 1'b1;
                    end
                end

                if (redirect_before) begin
                    redirect_count = redirect_count + 1;
                    if (dut.ifid_valid !== 1'b0) begin
                        $display("FAIL: IF/ID valid not cleared after redirect");
                        fail = 1'b1;
                    end
                    if (dut.idex_valid !== 1'b0) begin
                        $display("FAIL: ID/EX valid not cleared after redirect");
                        fail = 1'b1;
                    end
                end
            end
        end
    endtask

    initial begin
        init_state();
        stall_count = 0;
        load_use_stall_count = 0;
        load_branch_idex_stall_count = 0;
        load_branch_exmem_stall_count = 0;
        load_branch_memwb_stall_count = 0;
        redirect_count = 0;
        forward_exmem_a_count = 0;
        forward_exmem_b_count = 0;
        forward_memwb_a_count = 0;
        forward_memwb_b_count = 0;
        forward_wbhold_a_count = 0;
        forward_wbhold_b_count = 0;

        dut.U_IM.memory[0]  = rv_i(12'd10,   5'd0,  `INSTR_ADDI_FUNCT, 5'd1,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[1]  = rv_i(12'd3,    5'd0,  `INSTR_ADDI_FUNCT, 5'd2,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[2]  = rv_r(7'b0000000, 5'd2,  5'd1, 3'b000, 5'd3);
        dut.U_IM.memory[3]  = rv_r(7'b0100000, 5'd2,  5'd3, 3'b000, 5'd4);
        dut.U_IM.memory[4]  = rv_r(7'b0000000, 5'd1,  5'd3, 3'b111, 5'd5);
        dut.U_IM.memory[5]  = rv_r(7'b0000000, 5'd2,  5'd4, 3'b110,  5'd6);
        dut.U_IM.memory[6]  = rv_r(7'b0000000, 5'd5,  5'd6, 3'b100, 5'd7);
        dut.U_IM.memory[7]  = rv_r(7'b0000000, 5'd2,  5'd2, 3'b001, 5'd8);
        dut.U_IM.memory[8]  = rv_r(7'b0000000, 5'd2,  5'd8, 3'b101, 5'd9);
        dut.U_IM.memory[9]  = rv_i(12'hff0,  5'd0,  `INSTR_ADDI_FUNCT, 5'd10, `INSTR_ITYPE_OP);
        dut.U_IM.memory[10] = rv_r(7'b0100000, 5'd2,  5'd10, 3'b101, 5'd11);
        dut.U_IM.memory[11] = rv_i(12'd12,   5'd2,  `INSTR_ORI_FUNCT,  5'd12, `INSTR_ITYPE_OP);
        dut.U_IM.memory[12] = rv_s(12'd0,    5'd3,  5'd0, 3'b010);
        dut.U_IM.memory[13] = rv_i(12'd0,    5'd0,  3'b010, 5'd13, `INSTR_LW_OP);
        dut.U_IM.memory[14] = rv_r(7'b0000000, 5'd2,  5'd13, 3'b000, 5'd14);
        dut.U_IM.memory[15] = rv_b(13'd8,    5'd3,  5'd13, `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[16] = rv_i(12'd99,   5'd0,  `INSTR_ADDI_FUNCT, 5'd15, `INSTR_ITYPE_OP);
        dut.U_IM.memory[17] = rv_i(12'd7,    5'd0,  `INSTR_ADDI_FUNCT, 5'd15, `INSTR_ITYPE_OP);
        dut.U_IM.memory[18] = rv_b(13'd8,    5'd3,  5'd14, `INSTR_BNE_FUNCT);
        dut.U_IM.memory[19] = rv_i(12'd88,   5'd0,  `INSTR_ADDI_FUNCT, 5'd16, `INSTR_ITYPE_OP);
        dut.U_IM.memory[20] = rv_i(12'd6,    5'd0,  `INSTR_ADDI_FUNCT, 5'd16, `INSTR_ITYPE_OP);
        dut.U_IM.memory[21] = rv_j(21'd8,    5'd17);
        dut.U_IM.memory[22] = rv_i(12'd123,  5'd0,  `INSTR_ADDI_FUNCT, 5'd18, `INSTR_ITYPE_OP);
        dut.U_IM.memory[23] = rv_i(12'd9,    5'd0,  `INSTR_ADDI_FUNCT, 5'd18, `INSTR_ITYPE_OP);
        dut.U_IM.memory[24] = rv_i(12'd108,  5'd0,  `INSTR_ADDI_FUNCT, 5'd19, `INSTR_ITYPE_OP);
        dut.U_IM.memory[25] = rv_i(12'd0,    5'd19, 3'b000, 5'd20, `INSTR_JALR_OP);
        dut.U_IM.memory[26] = rv_i(12'd111,  5'd0,  `INSTR_ADDI_FUNCT, 5'd21, `INSTR_ITYPE_OP);
        dut.U_IM.memory[27] = rv_i(12'd22,   5'd0,  `INSTR_ADDI_FUNCT, 5'd21, `INSTR_ITYPE_OP);
        dut.U_IM.memory[28] = rv_s(12'd4,    5'd1,  5'd0, 3'b010);
        dut.U_IM.memory[29] = rv_i(12'd4,    5'd0,  3'b010, 5'd22, `INSTR_LW_OP);
        dut.U_IM.memory[30] = rv_b(13'd8,    5'd1,  5'd22, `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[31] = rv_i(12'd77,   5'd0,  `INSTR_ADDI_FUNCT, 5'd23, `INSTR_ITYPE_OP);
        dut.U_IM.memory[32] = rv_i(12'd33,   5'd0,  `INSTR_ADDI_FUNCT, 5'd23, `INSTR_ITYPE_OP);
        dut.U_IM.memory[33] = rv_i(12'd4,    5'd0,  3'b010, 5'd24, `INSTR_LW_OP);
        dut.U_IM.memory[34] = rv_r(7'b0000000, 5'd2,  5'd24, 3'b000, 5'd25);
        dut.U_IM.memory[35] = rv_r(7'b0000000, 5'd3,  5'd25, 3'b000, 5'd26);

        run_and_check_timing(260);

        check_reg(0,  32'd0);
        check_reg(1,  32'd10);
        check_reg(2,  32'd3);
        check_reg(3,  32'd13);
        check_reg(4,  32'd10);
        check_reg(5,  32'd8);
        check_reg(6,  32'd11);
        check_reg(7,  32'd3);
        check_reg(8,  32'd24);
        check_reg(9,  32'd3);
        check_reg(10, 32'hffff_fff0);
        check_reg(11, 32'hffff_fffe);
        check_reg(12, 32'd15);
        check_reg(13, 32'd13);
        check_reg(14, 32'd16);
        check_reg(15, 32'd7);
        check_reg(16, 32'd6);
        check_reg(17, 32'd88);
        check_reg(18, 32'd9);
        check_reg(19, 32'd108);
        check_reg(20, 32'd104);
        check_reg(21, 32'd22);
        check_reg(22, 32'd10);
        check_reg(23, 32'd33);
        check_reg(24, 32'd10);
        check_reg(25, 32'd13);
        check_reg(26, 32'd26);
        check_mem(0, 32'd13);
        check_mem(1, 32'd10);

        if (load_use_stall_count < 2) begin
            $display("FAIL: expected at least 2 load-use stalls, got %0d",
                     load_use_stall_count);
            fail = 1'b1;
        end
        if (load_branch_idex_stall_count < 1) begin
            $display("FAIL: expected load-branch ID/EX stall");
            fail = 1'b1;
        end
        if (load_branch_exmem_stall_count < 1) begin
            $display("FAIL: expected load-branch EX/MEM extra stall");
            fail = 1'b1;
        end
        if (load_branch_memwb_stall_count != 0) begin
            $display("FAIL: load-branch should use WB-hold forwarding instead of MEM/WB extra stall, got %0d",
                     load_branch_memwb_stall_count);
            fail = 1'b1;
        end
        if (redirect_count < 3) begin
            $display("FAIL: expected at least 3 redirects, got %0d", redirect_count);
            fail = 1'b1;
        end
        if ((forward_exmem_a_count < 1) || (forward_exmem_b_count < 1) ||
            (forward_memwb_a_count < 1) || (forward_wbhold_a_count < 1)) begin
            $display("FAIL: forwarding coverage too low: exmem_a=%0d exmem_b=%0d memwb_a=%0d memwb_b=%0d wbhold_a=%0d wbhold_b=%0d",
                      forward_exmem_a_count, forward_exmem_b_count,
                      forward_memwb_a_count, forward_memwb_b_count,
                      forward_wbhold_a_count, forward_wbhold_b_count);
            fail = 1'b1;
        end

        $display("TIMING COUNTS: stalls=%0d load_use=%0d load_branch_idex=%0d load_branch_exmem=%0d load_branch_memwb=%0d redirects=%0d",
                 stall_count, load_use_stall_count, load_branch_idex_stall_count,
                 load_branch_exmem_stall_count, load_branch_memwb_stall_count,
                 redirect_count);
        $display("FORWARD COUNTS: exmem_a=%0d exmem_b=%0d memwb_a=%0d memwb_b=%0d wbhold_a=%0d wbhold_b=%0d",
                 forward_exmem_a_count, forward_exmem_b_count,
                 forward_memwb_a_count, forward_memwb_b_count,
                 forward_wbhold_a_count, forward_wbhold_b_count);

        if (fail) begin
            $display("HAZARD TIMING TEST FAILED");
            $finish_and_return(1);
        end

        $display("HAZARD TIMING TEST PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
