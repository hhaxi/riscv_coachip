`timescale 1ns / 1ps
`include "ctrl_signal_def.v"

module riscv_full_program_wave_test;
    reg clk;
    reg rst;
    reg fail;

    reg seen_add;
    reg seen_sub;
    reg seen_and;
    reg seen_or;
    reg seen_xor;
    reg seen_addi;
    reg seen_ori;
    reg seen_sll;
    reg seen_srl;
    reg seen_sra;
    reg seen_lw;
    reg seen_sw;
    reg seen_beq;
    reg seen_bne;
    reg seen_jal;
    reg seen_jalr;

    reg seen_exmem_forward_a;
    reg seen_exmem_forward_b;
    reg seen_memwb_forward_a;
    reg seen_memwb_forward_b;
    reg seen_store_data_exmem_forward;
    reg seen_store_data_memwb_forward;
    reg seen_load_use_branch_stall;
    reg seen_load_use_store_stall;
    reg seen_load_use_alu_stall;
    reg seen_branch_redirect;
    reg seen_jal_redirect;
    reg seen_jalr_redirect;
    reg seen_pc8_decode_second_instr;

    integer stall_count;
    integer branch_redirect_count;
    integer jal_redirect_count;
    integer jalr_redirect_count;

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

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    `include "riscv_test_common.vh"

    initial begin
        $dumpfile("sim/riscv_full_program_wave_test.vcd");
        $dumpvars(0, riscv_full_program_wave_test);
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            seen_add <= 1'b0;
            seen_sub <= 1'b0;
            seen_and <= 1'b0;
            seen_or <= 1'b0;
            seen_xor <= 1'b0;
            seen_addi <= 1'b0;
            seen_ori <= 1'b0;
            seen_sll <= 1'b0;
            seen_srl <= 1'b0;
            seen_sra <= 1'b0;
            seen_lw <= 1'b0;
            seen_sw <= 1'b0;
            seen_beq <= 1'b0;
            seen_bne <= 1'b0;
            seen_jal <= 1'b0;
            seen_jalr <= 1'b0;

            seen_exmem_forward_a <= 1'b0;
            seen_exmem_forward_b <= 1'b0;
            seen_memwb_forward_a <= 1'b0;
            seen_memwb_forward_b <= 1'b0;
            seen_store_data_exmem_forward <= 1'b0;
            seen_store_data_memwb_forward <= 1'b0;
            seen_load_use_branch_stall <= 1'b0;
            seen_load_use_store_stall <= 1'b0;
            seen_load_use_alu_stall <= 1'b0;
            seen_branch_redirect <= 1'b0;
            seen_jal_redirect <= 1'b0;
            seen_jalr_redirect <= 1'b0;
            seen_pc8_decode_second_instr <= 1'b0;

            stall_count <= 0;
            branch_redirect_count <= 0;
            jal_redirect_count <= 0;
            jalr_redirect_count <= 0;
        end
        else begin
            if (dut.idex_valid) begin
                case (dut.idex_opcode)
                    `INSTR_RTYPE_OP: begin
                        case ({dut.idex_Funct7, dut.idex_Funct3})
                            `INSTR_ADD_FUNCT: seen_add <= 1'b1;
                            `INSTR_SUB_FUNCT: seen_sub <= 1'b1;
                            `INSTR_AND_FUNCT: seen_and <= 1'b1;
                            `INSTR_OR_FUNCT:  seen_or <= 1'b1;
                            `INSTR_XOR_FUNCT: seen_xor <= 1'b1;
                            `INSTR_SLL_FUNCT: seen_sll <= 1'b1;
                            `INSTR_SRL_FUNCT: seen_srl <= 1'b1;
                            `INSTR_SRA_FUNCT: seen_sra <= 1'b1;
                            default: begin
                            end
                        endcase
                    end
                    `INSTR_ITYPE_OP: begin
                        case (dut.idex_Funct3)
                            `INSTR_ADDI_FUNCT: seen_addi <= 1'b1;
                            `INSTR_ORI_FUNCT:  seen_ori <= 1'b1;
                            default: begin
                            end
                        endcase
                    end
                    `INSTR_LW_OP: begin
                        seen_lw <= 1'b1;
                    end
                    `INSTR_SW_OP: begin
                        seen_sw <= 1'b1;
                    end
                    `INSTR_BTYPE_OP: begin
                        if (dut.idex_Funct3 == `INSTR_BEQ_FUNCT) begin
                            seen_beq <= 1'b1;
                        end
                        if (dut.idex_Funct3 == `INSTR_BNE_FUNCT) begin
                            seen_bne <= 1'b1;
                        end
                    end
                    `INSTR_JAL_OP: begin
                        seen_jal <= 1'b1;
                    end
                    `INSTR_JALR_OP: begin
                        seen_jalr <= 1'b1;
                    end
                    default: begin
                    end
                endcase
            end

            if (dut.exmem_valid && dut.exmem_RFWrite && (dut.exmem_WR != 5'b0) &&
                (dut.exmem_WR == dut.idex_rs1) && (dut.exmem_WDSel != `WDSel_FromMEM)) begin
                seen_exmem_forward_a <= 1'b1;
            end
            if (dut.exmem_valid && dut.exmem_RFWrite && (dut.exmem_WR != 5'b0) &&
                (dut.exmem_WR == dut.idex_rs2) && (dut.exmem_WDSel != `WDSel_FromMEM)) begin
                seen_exmem_forward_b <= 1'b1;
            end
            if (dut.memwb_valid && dut.memwb_RFWrite && (dut.memwb_WR != 5'b0) &&
                !((dut.exmem_valid && dut.exmem_RFWrite && (dut.exmem_WR != 5'b0) &&
                   (dut.exmem_WR == dut.idex_rs1) && (dut.exmem_WDSel != `WDSel_FromMEM))) &&
                (dut.memwb_WR == dut.idex_rs1)) begin
                seen_memwb_forward_a <= 1'b1;
            end
            if (dut.memwb_valid && dut.memwb_RFWrite && (dut.memwb_WR != 5'b0) &&
                !((dut.exmem_valid && dut.exmem_RFWrite && (dut.exmem_WR != 5'b0) &&
                   (dut.exmem_WR == dut.idex_rs2) && (dut.exmem_WDSel != `WDSel_FromMEM))) &&
                (dut.memwb_WR == dut.idex_rs2)) begin
                seen_memwb_forward_b <= 1'b1;
            end

            if (dut.idex_valid && dut.idex_DMCtrl == `DMCtrl_WR) begin
                if (dut.exmem_valid && dut.exmem_RFWrite && (dut.exmem_WR != 5'b0) &&
                    (dut.exmem_WR == dut.idex_rs2) && (dut.exmem_WDSel != `WDSel_FromMEM)) begin
                    seen_store_data_exmem_forward <= 1'b1;
                end
                if (dut.memwb_valid && dut.memwb_RFWrite && (dut.memwb_WR != 5'b0) &&
                    !((dut.exmem_valid && dut.exmem_RFWrite && (dut.exmem_WR != 5'b0) &&
                       (dut.exmem_WR == dut.idex_rs2) && (dut.exmem_WDSel != `WDSel_FromMEM))) &&
                    (dut.memwb_WR == dut.idex_rs2)) begin
                    seen_store_data_memwb_forward <= 1'b1;
                end
            end

            if (dut.stall) begin
                stall_count <= stall_count + 1;
                case (dut.opcode)
                    `INSTR_BTYPE_OP: seen_load_use_branch_stall <= 1'b1;
                    `INSTR_SW_OP:    seen_load_use_store_stall <= 1'b1;
                    `INSTR_RTYPE_OP: seen_load_use_alu_stall <= 1'b1;
                    default: begin
                    end
                endcase
            end

            if (dut.pc_redirect) begin
                if (dut.is_branch_ex) begin
                    seen_branch_redirect <= 1'b1;
                    branch_redirect_count <= branch_redirect_count + 1;
                end
                if (dut.is_jal_ex) begin
                    seen_jal_redirect <= 1'b1;
                    jal_redirect_count <= jal_redirect_count + 1;
                end
                if (dut.is_jalr_ex) begin
                    seen_jalr_redirect <= 1'b1;
                    jalr_redirect_count <= jalr_redirect_count + 1;
                end
            end

            if (dut.PC == 32'd8) begin
                if (dut.out_ins == rv_i(12'd3, 5'd0, `INSTR_ADDI_FUNCT, 5'd2, `INSTR_ITYPE_OP)) begin
                    seen_pc8_decode_second_instr <= 1'b1;
                end
            end
        end
    end

    initial begin
        init_state();

        // Program map:
        //  0..35  : all 16 supported instructions + basic control flow
        // 36..41  : explicit EX/MEM and MEM/WB forwarding on both source operands
        // 42..46  : branch compare on freshly produced ALU result + flush check
        // 47..48  : load -> store data hazard
        // 49..50  : load -> ALU hazard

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

        dut.U_IM.memory[36] = rv_i(12'd9,    5'd0, `INSTR_ADDI_FUNCT, 5'd29, `INSTR_ITYPE_OP);
        dut.U_IM.memory[37] = rv_i(12'd1,    5'd0, `INSTR_ADDI_FUNCT, 5'd31, `INSTR_ITYPE_OP);
        dut.U_IM.memory[38] = rv_r(7'b0000000, 5'd31, 5'd29, 3'b000, 5'd5);
        dut.U_IM.memory[39] = rv_i(12'd4,    5'd0, `INSTR_ADDI_FUNCT, 5'd30, `INSTR_ITYPE_OP);
        dut.U_IM.memory[40] = rv_i(12'd2,    5'd0, `INSTR_ADDI_FUNCT, 5'd26, `INSTR_ITYPE_OP);
        dut.U_IM.memory[41] = rv_r(7'b0100000, 5'd30, 5'd26, 3'b000, 5'd6);
        dut.U_IM.memory[42] = rv_i(12'd6,    5'd0, `INSTR_ADDI_FUNCT, 5'd7,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[43] = rv_i(12'd6,    5'd0, `INSTR_ADDI_FUNCT, 5'd8,  `INSTR_ITYPE_OP);
        dut.U_IM.memory[44] = rv_r(7'b0100000, 5'd8,  5'd7,  3'b000, 5'd9);
        dut.U_IM.memory[45] = rv_b(13'd8,    5'd0,  5'd9,  `INSTR_BEQ_FUNCT);
        dut.U_IM.memory[46] = rv_i(12'd123,  5'd0, `INSTR_ADDI_FUNCT, 5'd10, `INSTR_ITYPE_OP);
        dut.U_IM.memory[47] = rv_i(12'd0,    5'd0, 3'b010, 5'd11, `INSTR_LW_OP);
        dut.U_IM.memory[48] = rv_s(12'd8,    5'd11, 5'd0, 3'b010);
        dut.U_IM.memory[49] = rv_i(12'd4,    5'd0, 3'b010, 5'd12, `INSTR_LW_OP);
        dut.U_IM.memory[50] = rv_r(7'b0000000, 5'd1,  5'd12, 3'b000, 5'd28);

        run_cycles(180);

        check_reg(1,  32'd5);
        check_reg(2,  32'd3);
        check_reg(3,  32'd8);
        check_reg(4,  32'd2);
        check_reg(5,  32'd10);
        check_reg(6,  32'hffff_fffe);
        check_reg(7,  32'd6);
        check_reg(8,  32'd6);
        check_reg(9,  32'd0);
        check_reg(10, 32'd1);
        check_reg(11, 32'd8);
        check_reg(12, 32'd15);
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
        check_reg(26, 32'd2);
        check_reg(27, 32'd0);
        check_reg(28, 32'd20);
        check_reg(29, 32'd9);
        check_reg(30, 32'd4);
        check_reg(31, 32'd1);
        check_mem(0, 32'd8);
        check_mem(1, 32'd15);
        check_mem(2, 32'd8);

        if (!seen_add) begin $display("FAIL: add not covered"); fail = 1'b1; end
        if (!seen_sub) begin $display("FAIL: sub not covered"); fail = 1'b1; end
        if (!seen_and) begin $display("FAIL: and not covered"); fail = 1'b1; end
        if (!seen_or) begin $display("FAIL: or not covered"); fail = 1'b1; end
        if (!seen_xor) begin $display("FAIL: xor not covered"); fail = 1'b1; end
        if (!seen_addi) begin $display("FAIL: addi not covered"); fail = 1'b1; end
        if (!seen_ori) begin $display("FAIL: ori not covered"); fail = 1'b1; end
        if (!seen_sll) begin $display("FAIL: sll not covered"); fail = 1'b1; end
        if (!seen_srl) begin $display("FAIL: srl not covered"); fail = 1'b1; end
        if (!seen_sra) begin $display("FAIL: sra not covered"); fail = 1'b1; end
        if (!seen_lw) begin $display("FAIL: lw not covered"); fail = 1'b1; end
        if (!seen_sw) begin $display("FAIL: sw not covered"); fail = 1'b1; end
        if (!seen_beq) begin $display("FAIL: beq not covered"); fail = 1'b1; end
        if (!seen_bne) begin $display("FAIL: bne not covered"); fail = 1'b1; end
        if (!seen_jal) begin $display("FAIL: jal not covered"); fail = 1'b1; end
        if (!seen_jalr) begin $display("FAIL: jalr not covered"); fail = 1'b1; end

        if (!seen_exmem_forward_a) begin $display("FAIL: EX/MEM -> EX rs1 forwarding not observed"); fail = 1'b1; end
        if (!seen_exmem_forward_b) begin $display("FAIL: EX/MEM -> EX rs2 forwarding not observed"); fail = 1'b1; end
        if (!seen_memwb_forward_a) begin $display("FAIL: MEM/WB -> EX rs1 forwarding not observed"); fail = 1'b1; end
        if (!seen_memwb_forward_b) begin $display("FAIL: MEM/WB -> EX rs2 forwarding not observed"); fail = 1'b1; end
        if (!seen_store_data_exmem_forward) begin $display("FAIL: store-data EX/MEM forwarding not observed"); fail = 1'b1; end
        if (!seen_store_data_memwb_forward) begin $display("FAIL: store-data MEM/WB forwarding not observed"); fail = 1'b1; end
        if (!seen_load_use_branch_stall) begin $display("FAIL: load-use branch stall not observed"); fail = 1'b1; end
        if (!seen_load_use_store_stall) begin $display("FAIL: load-use store stall not observed"); fail = 1'b1; end
        if (!seen_load_use_alu_stall) begin $display("FAIL: load-use ALU stall not observed"); fail = 1'b1; end
        if (!seen_branch_redirect) begin $display("FAIL: branch redirect not observed"); fail = 1'b1; end
        if (!seen_jal_redirect) begin $display("FAIL: jal redirect not observed"); fail = 1'b1; end
        if (!seen_jalr_redirect) begin $display("FAIL: jalr redirect not observed"); fail = 1'b1; end
        if (!seen_pc8_decode_second_instr) begin $display("FAIL: expected decode to see instruction 2 when PC reached 8"); fail = 1'b1; end
        if (stall_count < 4) begin $display("FAIL: expected at least 4 stall cycles, got %0d", stall_count); fail = 1'b1; end
        if (branch_redirect_count < 5) begin $display("FAIL: expected at least 5 taken branches, got %0d", branch_redirect_count); fail = 1'b1; end
        if (jal_redirect_count != 1) begin $display("FAIL: expected 1 jal redirect, got %0d", jal_redirect_count); fail = 1'b1; end
        if (jalr_redirect_count != 1) begin $display("FAIL: expected 1 jalr redirect, got %0d", jalr_redirect_count); fail = 1'b1; end

        if (fail) begin
            $display("FULL PROGRAM WAVE TEST FAILED");
            $finish_and_return(1);
        end

        $display("FULL PROGRAM WAVE TEST PASSED");
        $display("Instruction coverage: add/sub/and/or/xor/addi/ori/sll/srl/sra/lw/sw/beq/bne/jal/jalr");
        $display("Hazard coverage: EX/MEM fwd, MEM/WB fwd, store-data fwd, load-use stall, branch/jal/jalr flush");
        $display("Counters: stalls=%0d branches=%0d jal=%0d jalr=%0d",
                 stall_count, branch_redirect_count, jal_redirect_count, jalr_redirect_count);
        $display("Waveform: sim/riscv_full_program_wave_test.vcd");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
