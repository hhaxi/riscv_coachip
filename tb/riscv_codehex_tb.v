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

module riscv_codehex_tb;
    localparam [31:0] NOP = 32'h0000_0013;
    localparam [31:0] FINAL_PC = 32'h0000_0080;
    localparam [31:0] FINAL_INST = 32'h004e_ae03;

    reg clk;
    reg rst;
    integer cycle;
    integer i;
    integer run_cycles;
    integer completed_cycle;
    integer wb_valid_count;
    integer useful_wb_count;
    integer wb_valid_count_at_done;
    integer useful_wb_count_at_done;
    reg [1023:0] hex_file;
    reg [1023:0] wave_file;
    reg completed;

    wire [31:0] if_req_pc;
    wire [31:0] if_req_inst;
    wire [31:0] id_pc;
    wire [31:0] id_inst;
    wire [31:0] ex_pc;
    wire [31:0] ex_inst;
    wire [31:0] mem_pc;
    wire [31:0] mem_inst;
    wire [31:0] wb_pc;
    wire [31:0] wb_inst;

    wire [127:0] if_name;
    wire [127:0] id_name;
    wire [127:0] ex_name;
    wire [127:0] mem_name;
    wire [127:0] wb_name;
    wire final_wb;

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

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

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

    assign if_req_pc   = dut.NPC;
    assign if_req_inst = im_word(dut.NPC);
    assign id_pc       = dut.ifid_PC;
    assign id_inst     = dut.ifid_valid ? dut.out_ins : NOP;
    assign ex_pc       = dut.idex_PC;
    assign ex_inst     = dut.idex_valid ? im_word(dut.idex_PC) : NOP;
    assign mem_pc      = dut.exmem_PCA4 - 32'd4;
    assign mem_inst    = dut.exmem_valid ? im_word(mem_pc) : NOP;
    assign wb_pc       = dut.memwb_PCA4 - 32'd4;
    assign wb_inst     = dut.memwb_valid ? im_word(wb_pc) : NOP;

    assign if_name  = inst_name(if_req_inst);
    assign id_name  = inst_name(id_inst);
    assign ex_name  = inst_name(ex_inst);
    assign mem_name = inst_name(mem_inst);
    assign wb_name  = inst_name(wb_inst);
    assign final_wb = dut.memwb_valid && (wb_pc == FINAL_PC) && (wb_inst == FINAL_INST);

    function [31:0] im_word;
        input [31:0] pc;
        begin
            if (pc[31:13] != 19'b0) begin
                im_word = NOP;
            end
            else begin
                im_word = dut.U_IM.U_IM_SRAM.mem[pc[12:2]][31:0];
            end
        end
    endfunction

    function [127:0] inst_name;
        input [31:0] inst;
        reg [6:0] opcode;
        reg [2:0] funct3;
        reg [6:0] funct7;
        begin
            opcode = inst[6:0];
            funct3 = inst[14:12];
            funct7 = inst[31:25];
            case (opcode)
                7'b0110011: begin
                    case ({funct7, funct3})
                        10'b0000000_000: inst_name = "ADD";
                        10'b0100000_000: inst_name = "SUB";
                        10'b0000000_111: inst_name = "AND";
                        10'b0000000_110: inst_name = "OR";
                        10'b0000000_100: inst_name = "XOR";
                        10'b0000000_001: inst_name = "SLL";
                        10'b0000000_101: inst_name = "SRL";
                        10'b0100000_101: inst_name = "SRA";
                        default:         inst_name = "R_UNKNOWN";
                    endcase
                end
                7'b0010011: begin
                    case (funct3)
                        3'b000: inst_name = "ADDI";
                        3'b110: inst_name = "ORI";
                        default: inst_name = "I_UNKNOWN";
                    endcase
                end
                7'b0000011: inst_name = "LW";
                7'b0100011: inst_name = "SW";
                7'b1100011: begin
                    case (funct3)
                        3'b000: inst_name = "BEQ";
                        3'b001: inst_name = "BNE";
                        default: inst_name = "B_UNKNOWN";
                    endcase
                end
                7'b1101111: inst_name = "JAL";
                7'b1100111: inst_name = "JALR";
                default: begin
                    if (inst == NOP) begin
                        inst_name = "NOP";
                    end
                    else begin
                        inst_name = "UNKNOWN";
                    end
                end
            endcase
        end
    endfunction

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    always @(posedge clk) begin
        if (rst) begin
            cycle <= 0;
            completed <= 1'b0;
            completed_cycle <= -1;
            wb_valid_count <= 0;
            useful_wb_count <= 0;
            wb_valid_count_at_done <= 0;
            useful_wb_count_at_done <= 0;
        end
        else begin
            cycle <= cycle + 1;
            if (dut.memwb_valid) begin
                wb_valid_count <= wb_valid_count + 1;
                if (wb_inst != NOP) begin
                    useful_wb_count <= useful_wb_count + 1;
                end
            end

            if (!completed && final_wb) begin
                completed <= 1'b1;
                completed_cycle <= cycle;
                wb_valid_count_at_done <= wb_valid_count + 1;
                useful_wb_count_at_done <= useful_wb_count + ((wb_inst != NOP) ? 1 : 0);
                $display("CODEHEX completed at cycle=%0d final_wb_pc=%08x final_wb_inst=%08x",
                         cycle, wb_pc, wb_inst);
                $display("CODEHEX wb_valid_count=%0d useful_wb_count=%0d",
                         wb_valid_count + 1, useful_wb_count + ((wb_inst != NOP) ? 1 : 0));
                if ($test$plusargs("STOP_ON_DONE")) begin
                    #1 $finish;
                end
            end
        end
    end

`ifdef WAVE
    initial begin
        if (!$value$plusargs("VCD=%s", wave_file)) begin
            wave_file = "riscv/tb/riscv_codehex_tb.vcd";
        end
        $dumpfile(wave_file);
        $dumpvars(0, riscv_codehex_tb);
    end
`endif

    initial begin
        if (!$value$plusargs("HEX=%s", hex_file)) begin
            hex_file = "E:/riscv_comp_ini/riscv_comp/hex/code.hex";
        end
        if (!$value$plusargs("CYCLES=%d", run_cycles)) begin
            run_cycles = 900;
        end

        for (i = 0; i < 2048; i = i + 1) begin
            dut.U_IM.U_IM_SRAM.mem[i] = {32'b0, NOP};
            dut.U_DM.U_DM_SRAM.mem[i] = 64'b0;
        end
        for (i = 0; i < 32; i = i + 1) begin
            dut.U_RF.register[i] = 32'b0;
        end

        $display("CODEHEX loading %0s", hex_file);
        $readmemh(hex_file, dut.U_IM.U_IM_SRAM.mem, 0, 32);

        completed = 1'b0;
        completed_cycle = -1;
        wb_valid_count = 0;
        useful_wb_count = 0;
        wb_valid_count_at_done = 0;
        useful_wb_count_at_done = 0;

        rst = 1'b1;
        repeat (4) @(posedge clk);
        rst = 1'b0;
        repeat (run_cycles) @(posedge clk);

        $display("CODEHEX simulation window cycles=%0d", run_cycles);
        if (completed) begin
            $display("CODEHEX completion cycle=%0d wb_valid_count=%0d useful_wb_count=%0d",
                     completed_cycle, wb_valid_count_at_done, useful_wb_count_at_done);
        end
        else begin
            $display("CODEHEX WARNING: final instruction was not observed in WB within the simulation window");
        end
        $display("x01=%08x x02=%08x x03=%08x x04=%08x x05=%08x x06=%08x x07=%08x",
                 rf_x01, rf_x02, rf_x03, rf_x04, rf_x05, rf_x06, rf_x07);
        $display("x11=%08x x12=%08x x13=%08x x14=%08x x15=%08x x19=%08x",
                 rf_x11, rf_x12, rf_x13, rf_x14, rf_x15, rf_x19);
        $display("x23=%08x x24=%08x x27=%08x x28=%08x x29=%08x",
                 rf_x23, rf_x24, rf_x27, rf_x28, rf_x29);
        $finish;
    end

    always @(posedge clk) begin
        if ($test$plusargs("TRACE") && !rst) begin
            $display("C=%0d ID pc=%08x inst=%08x EX pc=%08x inst=%08x MEM pc=%08x inst=%08x WB pc=%08x inst=%08x RFWrite=%b WR=%0d WD=%08x",
                     cycle,
                     id_pc, id_inst,
                     ex_pc, ex_inst,
                     mem_pc, mem_inst,
                     wb_pc, wb_inst,
                     dut.RFWrite, dut.WR, dut.WD);
        end
    end
endmodule
