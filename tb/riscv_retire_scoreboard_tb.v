`timescale 1ns / 1ps

module riscv_retire_scoreboard_tb;
    localparam integer MEM_DEPTH = 2048;
    localparam integer STORE_Q_DEPTH = 64;
    localparam integer DEFAULT_MAX_CYCLES = 200000;
    localparam [31:0] NOP = 32'h0000_0013;

    reg clk;
    reg rst;

    reg [31:0] imem [0:MEM_DEPTH-1];
    reg [31:0] golden_dmem [0:MEM_DEPTH-1];
    reg [31:0] golden_reg [0:31];
    reg [31:0] golden_pc;

    reg [1023:0] hex_file;
    reg [1023:0] result_file;
    reg [1023:0] line;
    reg [31:0] hex_word;
    integer fd;
    integer result_fd;
    integer line_status;
    integer loaded_words;
    integer i;

    integer cycle_count;
    integer retire_count;
    integer max_cycles;
    integer done_word;
    reg [31:0] done_value;
    reg completed;
    integer errors;

    reg [10:0] store_q_addr [0:STORE_Q_DEPTH-1];
    reg [31:0] store_q_data [0:STORE_Q_DEPTH-1];
    integer store_q_head;
    integer store_q_tail;
    integer store_q_count;
    reg last_wb_seen;
    reg [31:0] last_wb_pc;
    reg [31:0] last_wb_inst;
    reg [4:0] last_wb_wr;
    reg [31:0] last_wb_wd;
    reg last_wb_rfwrite;

    wire [31:0] wb_pc;
    wire [31:0] wb_inst;
    wire [31:0] expected_inst;

    riscv dut (
        .clk(clk),
        .rst(rst)
    );

    assign wb_pc = dut.memwb_PCA4 - 32'd4;
    assign wb_inst = dut.memwb_valid ? imem[wb_pc[12:2]] : NOP;
    assign expected_inst = imem[golden_pc[12:2]];

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    function [31:0] sext12;
        input [11:0] imm;
        begin
            sext12 = {{20{imm[11]}}, imm};
        end
    endfunction

    function [31:0] b_imm;
        input [31:0] inst;
        reg [12:0] imm13;
        begin
            imm13 = {inst[31], inst[7], inst[30:25], inst[11:8], 1'b0};
            b_imm = {{19{imm13[12]}}, imm13};
        end
    endfunction

    function [31:0] j_imm;
        input [31:0] inst;
        reg [20:0] imm21;
        begin
            imm21 = {inst[31], inst[19:12], inst[20], inst[30:21], 1'b0};
            j_imm = {{11{imm21[20]}}, imm21};
        end
    endfunction

    function [31:0] s_imm;
        input [31:0] inst;
        reg [11:0] imm12;
        begin
            imm12 = {inst[31:25], inst[11:7]};
            s_imm = sext12(imm12);
        end
    endfunction

    function [31:0] sra32;
        input [31:0] value;
        input [4:0] shamt;
        begin
            sra32 = $signed(value) >>> shamt;
        end
    endfunction

    task record_error;
        input [1023:0] msg;
        begin
            if (errors == 0) begin
                $display("%0s", msg);
                if (result_fd != 0) begin
                    $fdisplay(result_fd, "%0s", msg);
                end
            end
            errors = errors + 1;
        end
    endtask

    task clear_state;
        begin
            for (i = 0; i < MEM_DEPTH; i = i + 1) begin
                imem[i] = NOP;
                golden_dmem[i] = 32'b0;
                dut.U_IM.memory.mem[i] = {32'b0, NOP};
                dut.U_DM.memory.mem[i] = 64'b0;
            end
            for (i = 0; i < 32; i = i + 1) begin
                golden_reg[i] = 32'b0;
                dut.U_RF.register[i] = 32'b0;
            end
            golden_pc = 32'b0;
            cycle_count = 0;
            retire_count = 0;
            completed = 1'b0;
            errors = 0;
            store_q_head = 0;
            store_q_tail = 0;
            store_q_count = 0;
            last_wb_seen = 1'b0;
            last_wb_pc = 32'b0;
            last_wb_inst = 32'b0;
            last_wb_wr = 5'b0;
            last_wb_wd = 32'b0;
            last_wb_rfwrite = 1'b0;
        end
    endtask

    task load_program;
        begin
            if (!$value$plusargs("HEX=%s", hex_file)) begin
                hex_file = "stress_test/stress_test/stress_code.hex";
            end
            fd = $fopen(hex_file, "r");
            if (fd == 0) begin
                $display("ERROR: cannot open hex file '%0s'", hex_file);
                $fatal(1);
            end

            loaded_words = 0;
            while (!$feof(fd) && (loaded_words < MEM_DEPTH)) begin
                line = 0;
                line_status = $fgets(line, fd);
                if ($sscanf(line, "%h", hex_word) == 1) begin
                    imem[loaded_words] = hex_word;
                    dut.U_IM.memory.mem[loaded_words] = {32'b0, hex_word};
                    loaded_words = loaded_words + 1;
                end
            end
            $fclose(fd);
            $display("SCOREBOARD loading %0s (%0d words)", hex_file, loaded_words);
        end
    endtask

    task push_store_event;
        input [10:0] addr;
        input [31:0] data;
        begin
            if (store_q_count == STORE_Q_DEPTH) begin
                record_error("FAIL store queue overflow");
            end
            else begin
                store_q_addr[store_q_tail] = addr;
                store_q_data[store_q_tail] = data;
                store_q_tail = (store_q_tail + 1) % STORE_Q_DEPTH;
                store_q_count = store_q_count + 1;
            end
        end
    endtask

    task pop_and_check_store;
        input [10:0] expected_addr;
        input [31:0] expected_data;
        begin
            if (store_q_count == 0) begin
                $display("FAIL retire=%0d pc=%08x expected store addr=%0d data=%08x but no DUT store was observed",
                         retire_count, golden_pc, expected_addr, expected_data);
                if (result_fd != 0) begin
                    $fdisplay(result_fd, "FAIL missing_store retire=%0d pc=%08x expected_addr=%0d expected_data=%08x",
                              retire_count, golden_pc, expected_addr, expected_data);
                end
                errors = errors + 1;
            end
            else begin
                if ((store_q_addr[store_q_head] !== expected_addr) ||
                    (store_q_data[store_q_head] !== expected_data)) begin
                    $display("FAIL retire=%0d pc=%08x store mismatch actual addr=%0d data=%08x expected addr=%0d data=%08x",
                             retire_count, golden_pc,
                             store_q_addr[store_q_head], store_q_data[store_q_head],
                             expected_addr, expected_data);
                    if (result_fd != 0) begin
                        $fdisplay(result_fd, "FAIL store_mismatch retire=%0d pc=%08x actual_addr=%0d actual_data=%08x expected_addr=%0d expected_data=%08x",
                                  retire_count, golden_pc,
                                  store_q_addr[store_q_head], store_q_data[store_q_head],
                                  expected_addr, expected_data);
                    end
                    errors = errors + 1;
                end
                store_q_head = (store_q_head + 1) % STORE_Q_DEPTH;
                store_q_count = store_q_count - 1;
            end
        end
    endtask

    task golden_step;
        input [31:0] inst;
        output reg exp_rfwrite;
        output reg [4:0] exp_rd;
        output reg [31:0] exp_wdata;
        output reg exp_store;
        output reg [10:0] exp_store_word;
        output reg [31:0] exp_store_data;
        output reg [31:0] exp_next_pc;
        reg [6:0] opcode;
        reg [2:0] funct3;
        reg [6:0] funct7;
        reg [4:0] rs1;
        reg [4:0] rs2;
        reg [31:0] lhs;
        reg [31:0] rhs;
        reg [31:0] addr;
        begin
            opcode = inst[6:0];
            funct3 = inst[14:12];
            funct7 = inst[31:25];
            exp_rd = inst[11:7];
            rs1 = inst[19:15];
            rs2 = inst[24:20];
            lhs = golden_reg[rs1];
            rhs = golden_reg[rs2];

            exp_rfwrite = 1'b0;
            exp_wdata = 32'b0;
            exp_store = 1'b0;
            exp_store_word = 11'b0;
            exp_store_data = 32'b0;
            exp_next_pc = golden_pc + 32'd4;

            case (opcode)
                7'b0110011: begin
                    exp_rfwrite = 1'b1;
                    case ({funct7, funct3})
                        10'b0000000_000: exp_wdata = lhs + rhs;
                        10'b0100000_000: exp_wdata = lhs - rhs;
                        10'b0000000_111: exp_wdata = lhs & rhs;
                        10'b0000000_110: exp_wdata = lhs | rhs;
                        10'b0000000_100: exp_wdata = lhs ^ rhs;
                        10'b0000000_001: exp_wdata = lhs << rhs[4:0];
                        10'b0000000_101: exp_wdata = lhs >> rhs[4:0];
                        10'b0100000_101: exp_wdata = sra32(lhs, rhs[4:0]);
                        default: begin
                            $display("FAIL unsupported R-type inst=%08x pc=%08x", inst, golden_pc);
                            errors = errors + 1;
                        end
                    endcase
                end
                7'b0010011: begin
                    exp_rfwrite = 1'b1;
                    case (funct3)
                        3'b000: exp_wdata = lhs + sext12(inst[31:20]);
                        3'b110: exp_wdata = lhs | sext12(inst[31:20]);
                        default: begin
                            $display("FAIL unsupported I-type inst=%08x pc=%08x", inst, golden_pc);
                            errors = errors + 1;
                        end
                    endcase
                end
                7'b0000011: begin
                    if (funct3 != 3'b010) begin
                        $display("FAIL unsupported load inst=%08x pc=%08x", inst, golden_pc);
                        errors = errors + 1;
                    end
                    exp_rfwrite = 1'b1;
                    addr = lhs + sext12(inst[31:20]);
                    exp_wdata = golden_dmem[{1'b0, addr[11:2]}];
                end
                7'b0100011: begin
                    if (funct3 != 3'b010) begin
                        $display("FAIL unsupported store inst=%08x pc=%08x", inst, golden_pc);
                        errors = errors + 1;
                    end
                    addr = lhs + s_imm(inst);
                    exp_store = 1'b1;
                    exp_store_word = {1'b0, addr[11:2]};
                    exp_store_data = rhs;
                end
                7'b1100011: begin
                    case (funct3)
                        3'b000: if (lhs == rhs) exp_next_pc = golden_pc + b_imm(inst);
                        3'b001: if (lhs != rhs) exp_next_pc = golden_pc + b_imm(inst);
                        default: begin
                            $display("FAIL unsupported branch inst=%08x pc=%08x", inst, golden_pc);
                            errors = errors + 1;
                        end
                    endcase
                end
                7'b1101111: begin
                    exp_rfwrite = 1'b1;
                    exp_wdata = golden_pc + 32'd4;
                    exp_next_pc = golden_pc + j_imm(inst);
                end
                7'b1100111: begin
                    if (funct3 != 3'b000) begin
                        $display("FAIL unsupported jalr inst=%08x pc=%08x", inst, golden_pc);
                        errors = errors + 1;
                    end
                    exp_rfwrite = 1'b1;
                    exp_wdata = golden_pc + 32'd4;
                    exp_next_pc = (lhs + sext12(inst[31:20])) & 32'hffff_fffe;
                end
                default: begin
                    $display("FAIL unsupported opcode inst=%08x pc=%08x", inst, golden_pc);
                    errors = errors + 1;
                end
            endcase
        end
    endtask

    task check_retire;
        reg exp_rfwrite;
        reg [4:0] exp_rd;
        reg [31:0] exp_wdata;
        reg exp_store;
        reg [10:0] exp_store_word;
        reg [31:0] exp_store_data;
        reg [31:0] exp_next_pc;
        reg [31:0] cur_expected_inst;
        integer skipped_branches;
        begin
            skipped_branches = 0;
            while ((wb_pc !== golden_pc) &&
                   (imem[golden_pc[12:2]][6:0] == 7'b1100011) &&
                   (skipped_branches < 8)) begin
                golden_step(imem[golden_pc[12:2]], exp_rfwrite, exp_rd, exp_wdata,
                            exp_store, exp_store_word, exp_store_data, exp_next_pc);
                if (exp_rfwrite || exp_store) begin
                    $display("FAIL internal scoreboard error: branch has side effect pc=%08x inst=%08x",
                             golden_pc, imem[golden_pc[12:2]]);
                    errors = errors + 1;
                end
                if ($test$plusargs("SB_TRACE")) begin
                    $display("SB branch-only retire=%0d pc=%08x inst=%08x next=%08x x2=%08x x3=%08x x4=%08x x5=%08x",
                             retire_count, golden_pc, imem[golden_pc[12:2]], exp_next_pc,
                             golden_reg[2], golden_reg[3], golden_reg[4], golden_reg[5]);
                end
                golden_pc = exp_next_pc;
                retire_count = retire_count + 1;
                skipped_branches = skipped_branches + 1;
            end

            cur_expected_inst = imem[golden_pc[12:2]];

            if (wb_pc !== golden_pc) begin
                $display("FAIL retire=%0d pc mismatch actual=%08x expected=%08x actual_inst=%08x expected_inst=%08x",
                         retire_count, wb_pc, golden_pc, wb_inst, cur_expected_inst);
                if (result_fd != 0) begin
                    $fdisplay(result_fd, "FAIL pc_mismatch retire=%0d actual_pc=%08x expected_pc=%08x actual_inst=%08x expected_inst=%08x",
                              retire_count, wb_pc, golden_pc, wb_inst, cur_expected_inst);
                end
                errors = errors + 1;
            end
            if (wb_inst !== cur_expected_inst) begin
                $display("FAIL retire=%0d inst mismatch pc=%08x actual=%08x expected=%08x",
                         retire_count, golden_pc, wb_inst, cur_expected_inst);
                if (result_fd != 0) begin
                    $fdisplay(result_fd, "FAIL inst_mismatch retire=%0d pc=%08x actual=%08x expected=%08x",
                              retire_count, golden_pc, wb_inst, cur_expected_inst);
                end
                errors = errors + 1;
            end

            golden_step(cur_expected_inst, exp_rfwrite, exp_rd, exp_wdata,
                        exp_store, exp_store_word, exp_store_data, exp_next_pc);

            if ($test$plusargs("SB_TRACE")) begin
                $display("SB retire=%0d pc=%08x inst=%08x next=%08x rfwe=%b rd=%0d wd=%08x store=%b saddr=%0d sdata=%08x x2=%08x x3=%08x x4=%08x x5=%08x x30=%08x",
                         retire_count, golden_pc, cur_expected_inst, exp_next_pc,
                         exp_rfwrite, exp_rd, exp_wdata,
                         exp_store, exp_store_word, exp_store_data,
                         golden_reg[2], golden_reg[3], golden_reg[4], golden_reg[5], golden_reg[30]);
            end

            if (exp_rfwrite) begin
                if (dut.memwb_WR !== exp_rd) begin
                    $display("FAIL retire=%0d pc=%08x rd mismatch actual=x%0d expected=x%0d",
                             retire_count, golden_pc, dut.memwb_WR, exp_rd);
                    errors = errors + 1;
                end
                if ((exp_rd != 5'b0) && (dut.WD !== exp_wdata)) begin
                    $display("FAIL retire=%0d pc=%08x write data mismatch x%0d actual=%08x expected=%08x",
                             retire_count, golden_pc, exp_rd, dut.WD, exp_wdata);
                    if (result_fd != 0) begin
                        $fdisplay(result_fd, "FAIL wdata_mismatch retire=%0d pc=%08x rd=%0d actual=%08x expected=%08x",
                                  retire_count, golden_pc, exp_rd, dut.WD, exp_wdata);
                    end
                    errors = errors + 1;
                end
                if (exp_rd != 5'b0) begin
                    golden_reg[exp_rd] = exp_wdata;
                end
            end
            else if (dut.memwb_RFWrite) begin
                $display("FAIL retire=%0d pc=%08x unexpected RF write rd=x%0d wd=%08x",
                         retire_count, golden_pc, dut.memwb_WR, dut.WD);
                errors = errors + 1;
            end

            if (exp_store) begin
                pop_and_check_store(exp_store_word, exp_store_data);
                golden_dmem[exp_store_word] = exp_store_data;
                if ((done_word >= 0) && (exp_store_word == done_word[10:0]) &&
                    (exp_store_data == done_value)) begin
                    completed = 1'b1;
                end
            end

            if (golden_reg[0] !== 32'b0 || dut.U_RF.register[0] !== 32'b0) begin
                $display("FAIL x0 changed golden=%08x dut=%08x", golden_reg[0], dut.U_RF.register[0]);
                errors = errors + 1;
                golden_reg[0] = 32'b0;
            end

            golden_pc = exp_next_pc;
            retire_count = retire_count + 1;
        end
    endtask

    task finish_with_status;
        begin
            if (store_q_count != 0) begin
                $display("FAIL unretired_store_events=%0d", store_q_count);
                errors = errors + 1;
            end

            if (errors == 0 && completed) begin
                $display("PASS retire_scoreboard retire_count=%0d cycle_count=%0d", retire_count, cycle_count);
                if (result_fd != 0) begin
                    $fdisplay(result_fd, "PASS");
                    $fdisplay(result_fd, "retire_count=%0d", retire_count);
                    $fdisplay(result_fd, "cycle_count=%0d", cycle_count);
                end
                $finish;
            end
            else begin
                if (!completed) begin
                    $display("FAIL completion sentinel not observed retire_count=%0d cycle_count=%0d", retire_count, cycle_count);
                    if (result_fd != 0) begin
                        $fdisplay(result_fd, "FAIL completion_not_observed retire_count=%0d cycle_count=%0d",
                                  retire_count, cycle_count);
                    end
                end
                else if (result_fd != 0) begin
                    $fdisplay(result_fd, "FAIL errors=%0d retire_count=%0d cycle_count=%0d",
                              errors, retire_count, cycle_count);
                end
                $fatal(1);
            end
        end
    endtask

    always @(posedge clk) begin
        if (rst) begin
            cycle_count <= 0;
        end
        else begin
            cycle_count <= cycle_count + 1;
        end
    end

    always @(negedge clk) begin
        if (!rst && !completed && errors == 0) begin
            if (dut.U_DM.write_en) begin
                push_store_event(dut.U_DM.sram_addr, dut.U_DM.sram_d[31:0]);
            end

            if (!dut.memwb_valid) begin
                last_wb_seen = 1'b0;
            end
            else if (!last_wb_seen ||
                     (wb_pc !== last_wb_pc) ||
                     (wb_inst !== last_wb_inst) ||
                     (dut.memwb_WR !== last_wb_wr) ||
                     (dut.WD !== last_wb_wd) ||
                     (dut.memwb_RFWrite !== last_wb_rfwrite)) begin
                check_retire();
                last_wb_seen = 1'b1;
                last_wb_pc = wb_pc;
                last_wb_inst = wb_inst;
                last_wb_wr = dut.memwb_WR;
                last_wb_wd = dut.WD;
                last_wb_rfwrite = dut.memwb_RFWrite;
            end

            if (completed || errors != 0) begin
                finish_with_status();
            end
            else if (cycle_count >= max_cycles) begin
                $display("FAIL timeout cycle_count=%0d retire_count=%0d", cycle_count, retire_count);
                errors = errors + 1;
                finish_with_status();
            end
        end
    end

    initial begin
        if (!$value$plusargs("RESULT=%s", result_file)) begin
            result_file = "verify_scoreboard/result.txt";
        end
        result_fd = $fopen(result_file, "w");
        if (result_fd == 0) begin
            $display("ERROR: cannot open result file '%0s'", result_file);
            $fatal(1);
        end

        if (!$value$plusargs("MAX_CYCLES=%d", max_cycles)) begin
            max_cycles = DEFAULT_MAX_CYCLES;
        end
        if (!$value$plusargs("DONE_WORD=%d", done_word)) begin
            done_word = -1;
        end
        if (!$value$plusargs("DONE_VALUE=%h", done_value)) begin
            done_value = 32'h0;
        end

        rst = 1'b1;
        clear_state();
        load_program();
        repeat (5) @(posedge clk);
        rst = 1'b0;
    end
endmodule

`ifndef USE_VENDOR_SRAM
module TS1N65LPLL2048X64M8 (
    input CLK,
    input CEB,
    input WEB,
    input [10:0] A,
    input [63:0] D,
    input [63:0] BWEB,
    output reg [63:0] Q,
    input [1:0] TSEL
);
    reg [63:0] mem [0:2047];
    integer bit_idx;

    initial begin
        Q = 64'b0;
    end

    always @(posedge CLK) begin
        if (!CEB) begin
            if (!WEB) begin
                for (bit_idx = 0; bit_idx < 64; bit_idx = bit_idx + 1) begin
                    if (!BWEB[bit_idx]) begin
                        mem[A][bit_idx] <= D[bit_idx];
                    end
                end
            end
            Q <= mem[A];
        end
    end
endmodule
`endif
