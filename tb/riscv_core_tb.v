`timescale 1ns / 1ps

module TS1N65LPLL2048X64M8(
    input         CLK,
    input         CEB,
    input         WEB,
    input  [10:0] A,
    input  [63:0] D,
    input  [63:0] BWEB,
    output reg [63:0] Q,
    input  [1:0]  TSEL
);
    reg [63:0] mem [0:2047];
    integer i;

    initial begin
        Q = 64'b0;
        for (i = 0; i < 2048; i = i + 1) begin
            mem[i] = 64'b0;
        end
    end

    always @(posedge CLK) begin
        if (!CEB) begin
            Q <= mem[A];
            if (!WEB) begin
                if (BWEB[ 0] == 1'b0) mem[A][ 0 +: 8] <= D[ 0 +: 8];
                if (BWEB[ 8] == 1'b0) mem[A][ 8 +: 8] <= D[ 8 +: 8];
                if (BWEB[16] == 1'b0) mem[A][16 +: 8] <= D[16 +: 8];
                if (BWEB[24] == 1'b0) mem[A][24 +: 8] <= D[24 +: 8];
                if (BWEB[32] == 1'b0) mem[A][32 +: 8] <= D[32 +: 8];
                if (BWEB[40] == 1'b0) mem[A][40 +: 8] <= D[40 +: 8];
                if (BWEB[48] == 1'b0) mem[A][48 +: 8] <= D[48 +: 8];
                if (BWEB[56] == 1'b0) mem[A][56 +: 8] <= D[56 +: 8];
            end
        end
    end
endmodule

module riscv_core_tb;
    reg clk;
    reg rst;
    integer cycle;
    integer errors;
    integer i;
    reg [31:0] alu_test_a;
    reg [31:0] alu_test_b;
    reg [3:0] alu_test_op;
    reg [8:0] alu_test_ctrl;
    wire alu_test_zero;
    wire [31:0] alu_test_result;
    wire [31:0] alu_test_addr_result;
    reg ir_test_rst;
    reg ir_test_write;
    reg ir_test_flush;
    reg [31:0] ir_test_in;
    wire [31:0] ir_test_out;
    reg flopr_test_rst;
    reg flopr_test_en;
    reg [31:0] flopr_test_in;
    wire [31:0] flopr_test_out;
    wire [31:0] flopr_test_out_dup;
    wire [6:0] ir_test_opcode;
    wire [2:0] ir_test_funct3;
    wire [6:0] ir_test_funct7;
    wire [4:0] ir_test_rs1;
    wire [4:0] ir_test_rs2;
    wire [4:0] ir_test_rd;
    wire [11:0] ir_test_imm12;
    wire [20:1] ir_test_offset20;
    wire [11:0] ir_test_offset;
    wire [31:0] rf_x00;
    wire [31:0] rf_x01;
    wire [31:0] rf_x02;
    wire [31:0] rf_x03;
    wire [31:0] rf_x04;
    wire [31:0] rf_x05;
    wire [31:0] rf_x06;
    wire [31:0] rf_x07;
    wire [31:0] rf_x08;
    wire [31:0] rf_x09;
    wire [31:0] rf_x10;
    wire [31:0] rf_x11;
    wire [31:0] rf_x12;
    wire [31:0] rf_x13;
    wire [31:0] rf_x14;
    wire [31:0] rf_x15;
    wire [31:0] rf_x16;
    wire [31:0] rf_x17;
    wire [31:0] rf_x18;
    wire [31:0] rf_x19;
    wire [31:0] rf_x20;
    wire [31:0] rf_x21;
    wire [31:0] rf_x22;
    wire [31:0] rf_x23;
    wire [31:0] rf_x24;
    wire [31:0] rf_x25;
    wire [31:0] rf_x26;
    wire [31:0] rf_x27;
    wire [31:0] rf_x28;
    wire [31:0] rf_x29;
    wire [31:0] rf_x30;
    wire [31:0] rf_x31;

    assign rf_x00 = dut.U_RF.register[0];
    assign rf_x01 = dut.U_RF.register[1];
    assign rf_x02 = dut.U_RF.register[2];
    assign rf_x03 = dut.U_RF.register[3];
    assign rf_x04 = dut.U_RF.register[4];
    assign rf_x05 = dut.U_RF.register[5];
    assign rf_x06 = dut.U_RF.register[6];
    assign rf_x07 = dut.U_RF.register[7];
    assign rf_x08 = dut.U_RF.register[8];
    assign rf_x09 = dut.U_RF.register[9];
    assign rf_x10 = dut.U_RF.register[10];
    assign rf_x11 = dut.U_RF.register[11];
    assign rf_x12 = dut.U_RF.register[12];
    assign rf_x13 = dut.U_RF.register[13];
    assign rf_x14 = dut.U_RF.register[14];
    assign rf_x15 = dut.U_RF.register[15];
    assign rf_x16 = dut.U_RF.register[16];
    assign rf_x17 = dut.U_RF.register[17];
    assign rf_x18 = dut.U_RF.register[18];
    assign rf_x19 = dut.U_RF.register[19];
    assign rf_x20 = dut.U_RF.register[20];
    assign rf_x21 = dut.U_RF.register[21];
    assign rf_x22 = dut.U_RF.register[22];
    assign rf_x23 = dut.U_RF.register[23];
    assign rf_x24 = dut.U_RF.register[24];
    assign rf_x25 = dut.U_RF.register[25];
    assign rf_x26 = dut.U_RF.register[26];
    assign rf_x27 = dut.U_RF.register[27];
    assign rf_x28 = dut.U_RF.register[28];
    assign rf_x29 = dut.U_RF.register[29];
    assign rf_x30 = dut.U_RF.register[30];
    assign rf_x31 = dut.U_RF.register[31];

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    ALU alu_direct_test(
        .A(alu_test_a),
        .B(alu_test_b),
        .ALUOp(alu_test_op),
        .ALUCtrl(alu_test_ctrl),
        .zero(alu_test_zero),
        .ALU_result(alu_test_result),
        .Addr_result(alu_test_addr_result)
    );

    IR ir_direct_test(
        .in_ins(ir_test_in),
        .clk(clk),
        .rst(ir_test_rst),
        .IRWrite(ir_test_write),
        .PipeFlush(ir_test_flush),
        .out_ins(ir_test_out),
        .opcode(ir_test_opcode),
        .Funct3(ir_test_funct3),
        .Funct7(ir_test_funct7),
        .rs1(ir_test_rs1),
        .rs2(ir_test_rs2),
        .rd(ir_test_rd),
        .Imm12(ir_test_imm12),
        .Offset20(ir_test_offset20),
        .Offset(ir_test_offset)
    );

    Flopr flopr_dup_direct_test(
        .clk(clk),
        .rst(flopr_test_rst),
        .in_data(flopr_test_in),
        .PipeFlush(1'b0),
        .PipeEn(flopr_test_en),
        .A_PC_in(32'b0),
        .A_PCA4_in(32'b0),
        .A_rs1_in(5'b0),
        .A_valid_in(1'b0),
        .A_RFWrite_in(1'b0),
        .A_DMCtrl_in(1'b0),
        .A_ALUSrcA_in(1'b0),
        .B_Imm32_in(32'b0),
        .B_Offset_in(12'b0),
        .B_Offset20_in(20'b0),
        .B_opcode_in(7'b0),
        .B_Funct3_in(3'b0),
        .B_rs2_in(5'b0),
        .B_WR_in(5'b0),
        .B_ALUSrcB_in(2'b0),
        .B_NPCOp_in(2'b0),
        .B_WDSel_in(2'b0),
        .B_ALUOp_in(4'b0),
        .B_ALUCtrl_in(9'b0),
        .EX_PCA4_in(32'b0),
        .EX_store_data_in(32'b0),
        .EX_WR_in(5'b0),
        .EX_WDSel_in(2'b0),
        .EX_valid_in(1'b0),
        .EX_RFWrite_in(1'b0),
        .EX_DMCtrl_in(1'b0),
        .out_data(flopr_test_out),
        .out_data_dup(flopr_test_out_dup),
        .A_PC_out(),
        .A_PCA4_out(),
        .A_rs1_out(),
        .A_valid_out(),
        .A_RFWrite_out(),
        .A_DMCtrl_out(),
        .A_ALUSrcA_out(),
        .B_Imm32_out(),
        .B_Offset_out(),
        .B_Offset20_out(),
        .B_opcode_out(),
        .B_Funct3_out(),
        .B_rs2_out(),
        .B_WR_out(),
        .B_ALUSrcB_out(),
        .B_NPCOp_out(),
        .B_WDSel_out(),
        .B_ALUOp_out(),
        .B_ALUCtrl_out(),
        .EX_PCA4_out(),
        .EX_store_data_out(),
        .EX_WR_out(),
        .EX_WDSel_out(),
        .EX_valid_out(),
        .EX_RFWrite_out(),
        .EX_DMCtrl_out()
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

`ifdef WAVE
    reg [1023:0] wave_file;

    initial begin
        if (!$value$plusargs("VCD=%s", wave_file)) begin
            wave_file = "riscv/tb/riscv_core_tb.vcd";
        end
        $dumpfile(wave_file);
        $dumpvars(0, riscv_core_tb);
    end
`endif

    always @(posedge clk) begin
        if (rst) begin
            cycle <= 0;
        end
        else begin
            cycle <= cycle + 1;
        end
    end

`ifdef TRACE
    always @(posedge clk) begin
        if (!rst) begin
            $display("TRACE c=%0d PC=%08x NPC=%08x ifid_v=%b ifid_pc=%08x inst=%08x dec_b=%b idex_b=%b alu_b_sel=%b idex_v=%b idex_op=%07b idex_rd=%0d alu_ctrl=%09b A=%08x B=%08x alu=%08x imm=%08x exmem_v=%b exmem_rd=%0d memwb_v=%b memwb_rd=%0d wsel=%0d rfwe=%b wd=%08x x3=%08x x4=%08x",
                     cycle,
                     dut.PC,
                     dut.NPC,
                     dut.ifid_valid,
                     dut.ifid_PC,
                     dut.out_ins,
                     dut.Dec_ALUSrcB,
                     dut.idex_ALUSrcB,
                     dut.ALUSrcB,
                     dut.idex_valid,
                     dut.idex_opcode,
                     dut.idex_WR,
                     dut.ALUCtrl,
                     dut.A,
                     dut.B,
                     dut.ALU_result,
                     dut.idex_Imm32,
                     dut.exmem_valid,
                     dut.exmem_WR,
                     dut.memwb_valid,
                     dut.memwb_WR,
                     dut.memwb_WDSel,
                     dut.RFWrite,
                     dut.WD,
                     dut.U_RF.register[3],
                     dut.U_RF.register[4]);
        end
    end
`endif

    function [31:0] enc_r;
        input [6:0] funct7;
        input [4:0] rs2;
        input [4:0] rs1;
        input [2:0] funct3;
        input [4:0] rd;
        input [6:0] opcode;
        begin
            enc_r = {funct7, rs2, rs1, funct3, rd, opcode};
        end
    endfunction

    function [31:0] enc_i;
        input [11:0] imm;
        input [4:0] rs1;
        input [2:0] funct3;
        input [4:0] rd;
        input [6:0] opcode;
        begin
            enc_i = {imm, rs1, funct3, rd, opcode};
        end
    endfunction

    function [31:0] enc_s;
        input [11:0] imm;
        input [4:0] rs2;
        input [4:0] rs1;
        input [2:0] funct3;
        input [6:0] opcode;
        begin
            enc_s = {imm[11:5], rs2, rs1, funct3, imm[4:0], opcode};
        end
    endfunction

    function [31:0] enc_b;
        input [12:1] imm;
        input [4:0] rs2;
        input [4:0] rs1;
        input [2:0] funct3;
        input [6:0] opcode;
        begin
            enc_b = {imm[12], imm[10:5], rs2, rs1, funct3, imm[4:1], imm[11], opcode};
        end
    endfunction

    function [31:0] enc_j;
        input [20:1] imm;
        input [4:0] rd;
        input [6:0] opcode;
        begin
            enc_j = {imm[20], imm[10:1], imm[11], imm[19:12], rd, opcode};
        end
    endfunction

    function [31:0] addi;
        input [4:0] rd;
        input [4:0] rs1;
        input integer imm;
        begin
            addi = enc_i(imm[11:0], rs1, 3'b000, rd, 7'b0010011);
        end
    endfunction

    function [31:0] ori;
        input [4:0] rd;
        input [4:0] rs1;
        input integer imm;
        begin
            ori = enc_i(imm[11:0], rs1, 3'b110, rd, 7'b0010011);
        end
    endfunction

    function [31:0] lw;
        input [4:0] rd;
        input [4:0] rs1;
        input integer imm;
        begin
            lw = enc_i(imm[11:0], rs1, 3'b010, rd, 7'b0000011);
        end
    endfunction

    function [31:0] sw;
        input [4:0] rs2;
        input [4:0] rs1;
        input integer imm;
        begin
            sw = enc_s(imm[11:0], rs2, rs1, 3'b010, 7'b0100011);
        end
    endfunction

    function [31:0] add;
        input [4:0] rd;
        input [4:0] rs1;
        input [4:0] rs2;
        begin
            add = enc_r(7'b0000000, rs2, rs1, 3'b000, rd, 7'b0110011);
        end
    endfunction

    function [31:0] sub;
        input [4:0] rd;
        input [4:0] rs1;
        input [4:0] rs2;
        begin
            sub = enc_r(7'b0100000, rs2, rs1, 3'b000, rd, 7'b0110011);
        end
    endfunction

    function [31:0] beq;
        input [4:0] rs1;
        input [4:0] rs2;
        input integer imm;
        begin
            beq = enc_b(imm[12:1], rs2, rs1, 3'b000, 7'b1100011);
        end
    endfunction

    function [31:0] bne;
        input [4:0] rs1;
        input [4:0] rs2;
        input integer imm;
        begin
            bne = enc_b(imm[12:1], rs2, rs1, 3'b001, 7'b1100011);
        end
    endfunction

    function [31:0] jal;
        input [4:0] rd;
        input integer imm;
        begin
            jal = enc_j(imm[20:1], rd, 7'b1101111);
        end
    endfunction

    function [31:0] nop;
        begin
            nop = 32'h0000_0013;
        end
    endfunction

    task clear_memories;
        begin
            for (i = 0; i < 2048; i = i + 1) begin
                dut.U_IM.U_IM_SRAM.mem[i] = {32'b0, nop()};
                dut.U_DM.U_DM_SRAM.mem[i] = 64'b0;
            end
            for (i = 0; i < 32; i = i + 1) begin
                dut.U_RF.register[i] = 32'b0;
            end
        end
    endtask

    task put_inst;
        input integer index;
        input [31:0] inst;
        begin
            dut.U_IM.U_IM_SRAM.mem[index] = {32'b0, inst};
        end
    endtask

    task reset_core;
        begin
            rst = 1'b1;
            repeat (4) @(posedge clk);
            rst = 1'b0;
        end
    endtask

    task expect_reg;
        input [4:0] reg_id;
        input [31:0] expected;
        begin
            if (dut.U_RF.register[reg_id] !== expected) begin
                $display("FAIL cycle=%0d x%0d expected=%08x actual=%08x",
                         cycle, reg_id, expected, dut.U_RF.register[reg_id]);
                errors = errors + 1;
            end
        end
    endtask

    task expect_dmem_word;
        input integer word_index;
        input [31:0] expected;
        begin
            if (dut.U_DM.U_DM_SRAM.mem[word_index][31:0] !== expected) begin
                $display("FAIL cycle=%0d dmem[%0d] expected=%08x actual=%08x",
                         cycle, word_index, expected, dut.U_DM.U_DM_SRAM.mem[word_index][31:0]);
                errors = errors + 1;
            end
        end
    endtask

    task test_load_use_latency_and_result;
        begin
            $display("TEST load_use_latency_and_result");
            clear_memories();
            errors = 0;

            put_inst(0, addi(5'd1, 5'd0, 64));
            put_inst(1, addi(5'd2, 5'd0, 7));
            put_inst(2, sw(5'd2, 5'd1, 0));
            put_inst(3, lw(5'd3, 5'd1, 0));
            put_inst(4, add(5'd4, 5'd3, 5'd3));
            put_inst(5, addi(5'd5, 5'd4, 1));
            put_inst(6, sw(5'd5, 5'd1, 4));
            put_inst(7, nop());

            reset_core();
            repeat (18) @(posedge clk);

            expect_reg(5'd3, 32'd7);
            expect_reg(5'd4, 32'd14);
            expect_reg(5'd5, 32'd15);
            expect_dmem_word(17, 32'd15);

            if (cycle > 18) begin
                $display("FAIL load-use program exceeded target cycle window: cycle=%0d", cycle);
                errors = errors + 1;
            end
        end
    endtask

    task test_alu_onehot_control;
        begin
            $display("TEST alu_onehot_control");

            alu_test_a = 32'h0000_000f;
            alu_test_b = 32'h0000_0003;
            alu_test_op = 4'hf;

            alu_test_ctrl = 9'b000000001;
            #1;
            if (alu_test_result !== 32'h0000_0012) begin
                $display("FAIL onehot add expected=00000012 actual=%08x", alu_test_result);
                errors = errors + 1;
            end

            alu_test_ctrl = 9'b000000010;
            #1;
            if (alu_test_result !== 32'h0000_000c) begin
                $display("FAIL onehot sub expected=0000000c actual=%08x", alu_test_result);
                errors = errors + 1;
            end

            alu_test_ctrl = 9'b001000000;
            #1;
            if (alu_test_result !== 32'h0000_0078) begin
                $display("FAIL onehot sll expected=00000078 actual=%08x", alu_test_result);
                errors = errors + 1;
            end

            alu_test_a = 32'h0000_0040;
            alu_test_b = 32'h0000_000c;
            alu_test_ctrl = 9'b000000010;
            #1;
            if (alu_test_result !== 32'h0000_0034 ||
                alu_test_addr_result !== 32'h0000_004c) begin
                $display("FAIL ALU address result sub=%08x addr=%08x",
                         alu_test_result, alu_test_addr_result);
                errors = errors + 1;
            end
        end
    endtask

    task test_ir_field_decode;
        begin
            $display("TEST ir_field_decode");

            ir_test_rst = 1'b1;
            ir_test_write = 1'b0;
            ir_test_flush = 1'b0;
            ir_test_in = 32'hffff_ffff;
            @(posedge clk);
            ir_test_rst = 1'b0;
            ir_test_write = 1'b1;

            ir_test_in = beq(5'd9, 5'd10, -16);
            @(posedge clk);
            #1;
            if (ir_test_opcode !== 7'b1100011 ||
                ir_test_funct3 !== 3'b000 ||
                ir_test_rs1 !== 5'd9 ||
                ir_test_rs2 !== 5'd10 ||
                ir_test_offset !== 12'b111111111000) begin
                $display("FAIL IR branch fields opcode=%07b funct3=%03b rs1=%0d rs2=%0d off=%03x",
                         ir_test_opcode, ir_test_funct3, ir_test_rs1, ir_test_rs2, ir_test_offset);
                errors = errors + 1;
            end

            ir_test_in = lw(5'd3, 5'd1, 20);
            @(posedge clk);
            #1;
            if (ir_test_opcode !== 7'b0000011 ||
                ir_test_rd !== 5'd3 ||
                ir_test_rs1 !== 5'd1 ||
                ir_test_imm12 !== 12'd20 ||
                ir_test_offset !== 12'd20) begin
                $display("FAIL IR load fields opcode=%07b rd=%0d rs1=%0d imm=%03x off=%03x",
                         ir_test_opcode, ir_test_rd, ir_test_rs1, ir_test_imm12, ir_test_offset);
                errors = errors + 1;
            end

            ir_test_write = 1'b0;
            ir_test_in = addi(5'd7, 5'd0, 123);
            @(posedge clk);
            #1;
            if (ir_test_out !== lw(5'd3, 5'd1, 20)) begin
                $display("FAIL IRWrite hold expected=%08x actual=%08x",
                         lw(5'd3, 5'd1, 20), ir_test_out);
                errors = errors + 1;
            end

            ir_test_flush = 1'b1;
            @(posedge clk);
            ir_test_flush = 1'b0;
            #1;
            if (ir_test_out !== nop()) begin
                $display("FAIL IR flush expected nop actual=%08x", ir_test_out);
                errors = errors + 1;
            end
        end
    endtask

    task test_flopr_duplicate_output;
        begin
            $display("TEST flopr_duplicate_output");

            flopr_test_rst = 1'b1;
            flopr_test_en = 1'b0;
            flopr_test_in = 32'h0000_0000;
            @(posedge clk);
            flopr_test_rst = 1'b0;
            flopr_test_en = 1'b1;
            flopr_test_in = 32'h1234_5678;
            @(posedge clk);
            #1;
            if (flopr_test_out !== 32'h1234_5678 ||
                flopr_test_out_dup !== 32'h1234_5678) begin
                $display("FAIL Flopr duplicate output out=%08x dup=%08x",
                         flopr_test_out, flopr_test_out_dup);
                errors = errors + 1;
            end

            flopr_test_en = 1'b0;
            flopr_test_in = 32'hffff_0000;
            @(posedge clk);
            #1;
            if (flopr_test_out !== 32'h1234_5678 ||
                flopr_test_out_dup !== 32'h1234_5678) begin
                $display("FAIL Flopr duplicate hold out=%08x dup=%08x",
                         flopr_test_out, flopr_test_out_dup);
                errors = errors + 1;
            end
        end
    endtask

    task test_alu_forwarding_chain;
        begin
            $display("TEST alu_forwarding_chain");
            clear_memories();

            put_inst(0, addi(5'd1, 5'd0, 10));
            put_inst(1, add(5'd2, 5'd1, 5'd1));
            put_inst(2, sub(5'd3, 5'd2, 5'd1));
            put_inst(3, ori(5'd4, 5'd3, 3));
            put_inst(4, nop());

            reset_core();
            repeat (12) @(posedge clk);

            expect_reg(5'd1, 32'd10);
            expect_reg(5'd2, 32'd20);
            expect_reg(5'd3, 32'd10);
            expect_reg(5'd4, 32'd11);
        end
    endtask

    task test_store_data_forwarding;
        begin
            $display("TEST store_data_forwarding");
            clear_memories();

            put_inst(0, addi(5'd1, 5'd0, 128));
            put_inst(1, addi(5'd2, 5'd0, 6));
            put_inst(2, add(5'd3, 5'd2, 5'd2));
            put_inst(3, sw(5'd3, 5'd1, 0));
            put_inst(4, lw(5'd4, 5'd1, 0));
            put_inst(5, nop());

            reset_core();
            repeat (16) @(posedge clk);

            expect_reg(5'd3, 32'd12);
            expect_reg(5'd4, 32'd12);
            expect_dmem_word(32, 32'd12);
        end
    endtask

    task test_branch_forwarding_result;
        begin
            $display("TEST branch_forwarding_result");
            clear_memories();

            put_inst(0, addi(5'd1, 5'd0, 3));
            put_inst(1, addi(5'd2, 5'd0, 3));
            put_inst(2, beq(5'd1, 5'd2, 8));
            put_inst(3, addi(5'd3, 5'd0, 111));
            put_inst(4, addi(5'd3, 5'd0, 222));
            put_inst(5, bne(5'd1, 5'd2, 8));
            put_inst(6, addi(5'd4, 5'd0, 9));
            put_inst(7, nop());

            reset_core();
            repeat (20) @(posedge clk);

            expect_reg(5'd3, 32'd222);
            expect_reg(5'd4, 32'd9);
        end
    endtask

    task test_branch_taken_id_stage_window;
        begin
            $display("TEST branch_taken_id_stage_window");
            clear_memories();

            put_inst(0, addi(5'd1, 5'd0, 5));
            put_inst(1, addi(5'd2, 5'd0, 5));
            put_inst(2, nop());
            put_inst(3, beq(5'd1, 5'd2, 8));
            put_inst(4, addi(5'd4, 5'd0, 111));
            put_inst(5, addi(5'd3, 5'd0, 222));
            put_inst(6, nop());

            reset_core();
            repeat (12) @(posedge clk);

            expect_reg(5'd3, 32'd222);
            expect_reg(5'd4, 32'd0);
        end
    endtask

    task test_jal_link_and_flush;
        begin
            $display("TEST jal_link_and_flush");
            clear_memories();

            put_inst(0, jal(5'd5, 8));
            put_inst(1, addi(5'd6, 5'd0, 111));
            put_inst(2, addi(5'd7, 5'd0, 222));
            put_inst(3, nop());

            reset_core();
            repeat (14) @(posedge clk);

            expect_reg(5'd5, 32'd4);
            expect_reg(5'd6, 32'd0);
            expect_reg(5'd7, 32'd222);
        end
    endtask

    task test_load_to_branch_stalls_until_data_ready;
        begin
            $display("TEST load_to_branch_stalls_until_data_ready");
            clear_memories();

            put_inst(0, addi(5'd1, 5'd0, 96));
            put_inst(1, addi(5'd2, 5'd0, 11));
            put_inst(2, sw(5'd2, 5'd1, 0));
            put_inst(3, lw(5'd3, 5'd1, 0));
            put_inst(4, beq(5'd3, 5'd2, 8));
            put_inst(5, addi(5'd4, 5'd0, 111));
            put_inst(6, addi(5'd6, 5'd0, 222));
            put_inst(7, nop());

            reset_core();
            repeat (18) @(posedge clk);

            expect_reg(5'd3, 32'd11);
            expect_reg(5'd4, 32'd0);
            expect_reg(5'd6, 32'd222);
        end
    endtask

    task test_btfnt_backward_branch_target_cache;
        integer sample;
        integer redirect_count;
        reg [31:0] loop_branch;
        begin
            $display("TEST btfnt_backward_branch_target_cache");
            clear_memories();

            loop_branch = bne(5'd1, 5'd2, -4);
            redirect_count = 0;

            put_inst(0, addi(5'd1, 5'd0, 0));
            put_inst(1, addi(5'd2, 5'd0, 5));
            put_inst(2, addi(5'd1, 5'd1, 1));
            put_inst(3, loop_branch);
            put_inst(4, addi(5'd3, 5'd0, 9));
            put_inst(5, nop());

            reset_core();
            for (sample = 0; sample < 32; sample = sample + 1) begin
                @(posedge clk);
                #1;
                if (dut.ifid_valid &&
                    dut.ifid_PC == 32'h0000_000c &&
                    dut.out_ins == loop_branch &&
                    dut.PipeRedirect) begin
                    redirect_count = redirect_count + 1;
                end
            end

            expect_reg(5'd1, 32'd5);
            expect_reg(5'd3, 32'd9);
            if (redirect_count !== 2) begin
                $display("FAIL BTFNT target-cache redirect_count expected=2 actual=%0d",
                         redirect_count);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        errors = 0;
        rst = 1'b1;
        clear_memories();

        test_alu_onehot_control();
        test_ir_field_decode();
        test_flopr_duplicate_output();
        test_load_use_latency_and_result();
        test_alu_forwarding_chain();
        test_store_data_forwarding();
        test_branch_forwarding_result();
        test_branch_taken_id_stage_window();
        test_jal_link_and_flush();
        test_load_to_branch_stalls_until_data_ready();
        test_btfnt_backward_branch_target_cache();

        if (errors == 0) begin
            $display("PASS riscv_core_tb");
            $finish;
        end
        else begin
            $display("FAIL riscv_core_tb errors=%0d", errors);
            $fatal(1);
        end
    end
endmodule
