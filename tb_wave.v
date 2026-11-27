`timescale 1ns / 1ps

module TS1N65LPLL2048X64M8(
    input CLK, input CEB, input WEB,
    input [10:0] A, input [63:0] D, input [63:0] BWEB,
    output reg [63:0] Q, input [1:0] TSEL
);
    reg [63:0] mem [0:2047]; integer i;
    initial begin Q = 64'b0; for (i=0;i<2048;i=i+1) mem[i]=64'b0; end
    always @(posedge CLK) begin
        if (!CEB) begin
            Q <= mem[A];
            if (!WEB) begin
                if (BWEB[ 0]==1'b0) mem[A][ 0+:8]<=D[ 0+:8];
                if (BWEB[ 8]==1'b0) mem[A][ 8+:8]<=D[ 8+:8];
                if (BWEB[16]==1'b0) mem[A][16+:8]<=D[16+:8];
                if (BWEB[24]==1'b0) mem[A][24+:8]<=D[24+:8];
                if (BWEB[32]==1'b0) mem[A][32+:8]<=D[32+:8];
                if (BWEB[40]==1'b0) mem[A][40+:8]<=D[40+:8];
                if (BWEB[48]==1'b0) mem[A][48+:8]<=D[48+:8];
                if (BWEB[56]==1'b0) mem[A][56+:8]<=D[56+:8];
            end
        end
    end
endmodule

module tb_wave;
    localparam [31:0] NOP = 32'h00000013;
    reg clk, rst;
    integer cycle, i;

    riscv dut(.clk(clk), .rst(rst));

    always #5 clk = ~clk;

    initial begin
        clk = 0; rst = 1; cycle = 0;
        for (i = 0; i < 2048; i = i + 1) begin
            dut.U_IM.U_IM_SRAM.mem[i] = {32'b0, NOP};
            dut.U_DM.U_DM_SRAM.mem[i] = 64'b0;
        end
        for (i = 0; i < 32; i = i + 1)
            dut.U_RF.register[i] = 32'b0;
        $readmemh("program.hex", dut.U_IM.U_IM_SRAM.mem, 0, 255);
        repeat (4) @(posedge clk);
        @(negedge clk);
        rst = 0;
    end

    // Instruction name function - simple mnemonic for GTKWave (16 chars)
    function [127:0] inst_name;
        input [31:0] inst;
        reg [6:0] op; reg [2:0] f3; reg [6:0] f7;
        begin
            op = inst[6:0]; f3 = inst[14:12]; f7 = inst[31:25];
            case (op)
                7'b0110011: case ({f7,f3})
                    10'b0000000000: inst_name = "ADD            ";
                    10'b0100000000: inst_name = "SUB            ";
                    10'b0000000111: inst_name = "AND            ";
                    10'b0000000110: inst_name = "OR             ";
                    10'b0000000100: inst_name = "XOR            ";
                    10'b0000000001: inst_name = "SLL            ";
                    10'b0000000101: if (f7==0) inst_name = "SRL            "; else inst_name = "SRA            ";
                    default:         inst_name = "R_UNK          ";
                endcase
                7'b0010011: case(f3)
                    3'b000: inst_name = "ADDI           ";
                    3'b110: inst_name = "ORI            ";
                    default: inst_name = "I_UNK          ";
                endcase
                7'b0000011: inst_name = "LW             ";
                7'b0100011: inst_name = "SW             ";
                7'b1100011: case(f3) 3'b000: inst_name = "BEQ            "; 3'b001: inst_name = "BNE            "; default: inst_name = "B_UNK          "; endcase
                7'b1101111: inst_name = "JAL            ";
                7'b1100111: inst_name = "JALR           ";
                default: inst_name = (inst==NOP) ? "NOP            " : "UNKNOWN        ";
            endcase
        end
    endfunction

    // Helper: read IM word at a given PC
    function [31:0] im_word;
        input [31:0] pc;
        begin
            if (pc[31:13] != 19'b0) im_word = NOP;
            else im_word = dut.U_IM.U_IM_SRAM.mem[pc[12:2]][31:0];
        end
    endfunction

    // === Stage PC and instruction word ===
    wire [31:0] if_req_pc   = dut.PC;
    wire [31:0] if_req_inst = im_word(dut.PC);
    wire [31:0] id_pc       = dut.ifid_PC;
    wire [31:0] id_inst     = dut.ifid_valid ? dut.out_ins : NOP;
    wire [31:0] ex_pc       = dut.idex_PCA4 - 32'd4;
    wire [31:0] ex_inst     = dut.idex_valid ? im_word(ex_pc) : NOP;
    wire [31:0] mem_pc      = dut.exmem_PCA4 - 32'd4;
    wire [31:0] mem_inst    = dut.exmem_valid ? im_word(mem_pc) : NOP;
    wire [31:0] wb_pc       = dut.memwb_PCA4 - 32'd4;
    wire [31:0] wb_inst     = dut.memwb_valid ? im_word(wb_pc) : NOP;

    // === Stage instruction names (128-bit ASCII) ===
    wire [127:0] if_name  = inst_name(if_req_inst);
    wire [127:0] id_name  = inst_name(id_inst);
    wire [127:0] ex_name  = inst_name(ex_inst);
    wire [127:0] mem_name = inst_name(mem_inst);
    wire [127:0] wb_name  = inst_name(wb_inst);

    // === Register file probes ===
    wire [31:0] rf_x00 = dut.U_RF.register[0];
    wire [31:0] rf_x01 = dut.U_RF.register[1];
    wire [31:0] rf_x02 = dut.U_RF.register[2];
    wire [31:0] rf_x03 = dut.U_RF.register[3];
    wire [31:0] rf_x04 = dut.U_RF.register[4];
    wire [31:0] rf_x05 = dut.U_RF.register[5];
    wire [31:0] rf_x06 = dut.U_RF.register[6];
    wire [31:0] rf_x07 = dut.U_RF.register[7];
    wire [31:0] rf_x08 = dut.U_RF.register[8];
    wire [31:0] rf_x09 = dut.U_RF.register[9];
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

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, tb_wave);
    end

    always @(posedge clk) begin
        if (!rst) begin
            cycle <= cycle + 1;
            if (cycle <= 200) begin
                $display("c%0d | IF[%h %s] ID[%h v%b %s] EX[%h v%b %s] MEM[%h v%b %s] WB[%h v%b wr=%0d wd=%h %s] | redir=%b stall=%b flush=%b",
                    cycle,
                    if_req_pc, if_name, id_pc, dut.ifid_valid, id_name,
                    ex_pc, dut.idex_valid, ex_name,
                    mem_pc, dut.exmem_valid, mem_name,
                    wb_pc, dut.memwb_valid, dut.WR, dut.WD, wb_name,
                    dut.PipeRedirect, dut.U_ControlUnit.stall, dut.PipeFlushIDEX);
            end
            if (cycle >= 300) $finish;
        end
    end
endmodule