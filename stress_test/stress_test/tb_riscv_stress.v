`timescale 1ns / 1ps

module tb_riscv_stress;
    localparam integer MEM_DEPTH = 2048;
    localparam integer MAX_CYCLES = 200000;
    localparam [31:0] NOP = 32'h0000_0013;

    reg clk;
    reg rst;
    reg [31:0] imem_word [0:MEM_DEPTH-1];
    reg [31:0] expected_reg [0:31];
    reg [1023:0] hex_file;
    reg [1023:0] result_file;
    reg [1023:0] log_file;
    reg [1023:0] line;
    reg [31:0] hex_word;
    integer cycle_count;
    integer i;
    integer fd;
    integer result_fd;
    integer log_fd;
    integer line_status;
    integer loaded_words;
    integer fail_kind;
    integer fail_index;
    reg [31:0] fail_actual;
    reg [31:0] fail_expected;

`include "stress_test/stress_expected.vh"

    riscv U_CPU (
        .clk(clk),
        .rst(rst)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        rst = 1'b1;
        cycle_count = 0;
        fail_kind = 0;
        fail_index = 0;
        fail_actual = 32'b0;
        fail_expected = 32'b0;

        if (!$value$plusargs("LOG=%s", log_file)) begin
            log_file = "verify_stress/run.log";
        end
        log_fd = $fopen(log_file, "w");
        if (log_fd == 0) begin
            $display("ERROR: cannot open log file '%0s'", log_file);
            $finish;
        end

        init_expected_values;
        load_program;

        repeat (5) @(posedge clk);
        rst = 1'b0;
    end

    always @(posedge clk) begin
        if (rst) begin
            cycle_count <= 0;
        end
        else begin
            cycle_count <= cycle_count + 1;
        end
    end

    always @(negedge clk) begin
        if (!rst) begin
            if (U_CPU.U_DM.U_DM_SRAM.mem[STRESS_DONE_WORD][31:0] === STRESS_DONE_VALUE) begin
                check_result;
                finish_test(0);
            end

            if (cycle_count >= MAX_CYCLES) begin
                fail_kind = 3;
                fail_index = 0;
                fail_actual = U_CPU.U_DM.U_DM_SRAM.mem[STRESS_DONE_WORD][31:0];
                fail_expected = STRESS_DONE_VALUE;
                finish_test(1);
            end
        end
    end

    task load_program;
        begin
            for (i = 0; i < MEM_DEPTH; i = i + 1) begin
                imem_word[i] = NOP;
                U_CPU.U_IM.U_IM_SRAM.mem[i] = {32'b0, NOP};
                U_CPU.U_DM.U_DM_SRAM.mem[i] = 64'b0;
            end

            for (i = 0; i < 32; i = i + 1) begin
                U_CPU.U_RF.register[i] = 32'b0;
            end

            if (!$value$plusargs("HEX=%s", hex_file)) begin
                hex_file = "stress_test/stress_code.hex";
            end

            fd = $fopen(hex_file, "r");
            if (fd == 0) begin
                $display("ERROR: cannot open hex file '%0s'. Use +HEX=<file>.", hex_file);
                $fdisplay(log_fd, "ERROR: cannot open hex file '%0s'. Use +HEX=<file>.", hex_file);
                $finish;
            end

            loaded_words = 0;
            while (!$feof(fd) && (loaded_words < MEM_DEPTH)) begin
                line = 0;
                line_status = $fgets(line, fd);
                if ($sscanf(line, "%h", hex_word) == 1) begin
                    imem_word[loaded_words] = hex_word;
                    U_CPU.U_IM.U_IM_SRAM.mem[loaded_words] = {32'b0, hex_word};
                    loaded_words = loaded_words + 1;
                end
            end
            $fclose(fd);

            $display("Loading instruction hex: %0s (%0d words)", hex_file, loaded_words);
            $fdisplay(log_fd, "Loading instruction hex: %0s (%0d words)", hex_file, loaded_words);
            $display("Static instruction count: %0d", STRESS_INSTR_COUNT);
            $fdisplay(log_fd, "Static instruction count: %0d", STRESS_INSTR_COUNT);
        end
    endtask

    task record_failure;
        input integer kind;
        input integer index;
        input [31:0] actual;
        input [31:0] expected;
        begin
            if (fail_kind == 0) begin
                fail_kind = kind;
                fail_index = index;
                fail_actual = actual;
                fail_expected = expected;
            end
        end
    endtask

    task check_reg;
        input integer reg_idx;
        input [31:0] expected;
        begin
            if (U_CPU.U_RF.register[reg_idx] !== expected) begin
                record_failure(1, reg_idx, U_CPU.U_RF.register[reg_idx], expected);
            end
        end
    endtask

    task check_dmem32;
        input integer word_addr;
        input [31:0] expected;
        begin
            if (U_CPU.U_DM.U_DM_SRAM.mem[word_addr][31:0] !== expected) begin
                record_failure(2, word_addr, U_CPU.U_DM.U_DM_SRAM.mem[word_addr][31:0], expected);
            end
        end
    endtask

    task check_result;
        begin
            for (i = 10; i <= 31; i = i + 1) begin
                check_reg(i, expected_reg[i]);
            end

            for (i = 10; i <= 31; i = i + 1) begin
                check_dmem32(STRESS_SIG_BASE_WORD + (i - 10), expected_reg[i]);
            end

            check_dmem32(STRESS_DONE_WORD, STRESS_DONE_VALUE);
        end
    endtask

    task write_first_error;
        input integer out_fd;
        begin
            if (fail_kind == 1) begin
                $fdisplay(out_fd, "first_error=REG x%0d actual=0x%08x expected=0x%08x",
                          fail_index, fail_actual, fail_expected);
            end
            else if (fail_kind == 2) begin
                $fdisplay(out_fd, "first_error=DMEM word[%0d] byte_addr=0x%08x actual=0x%08x expected=0x%08x",
                          fail_index, fail_index << 2, fail_actual, fail_expected);
            end
            else if (fail_kind == 3) begin
                $fdisplay(out_fd, "first_error=TIMEOUT done_word_actual=0x%08x expected=0x%08x",
                          fail_actual, fail_expected);
            end
        end
    endtask

    task print_summary;
        input integer out_fd;
        input integer timeout_seen;
        begin
            $fdisplay(out_fd, "============================================================");
            if ((fail_kind == 0) && !timeout_seen) begin
                $fdisplay(out_fd, "PASS");
            end
            else begin
                $fdisplay(out_fd, "FAIL");
                write_first_error(out_fd);
            end
            $fdisplay(out_fd, "cycle_count=%0d", cycle_count);
            $fdisplay(out_fd, "static_instruction_count=%0d", STRESS_INSTR_COUNT);
            $fdisplay(out_fd, "end_condition=DMEM word[%0d] low32 == 0x%08x",
                      STRESS_DONE_WORD, STRESS_DONE_VALUE);
            $fdisplay(out_fd, "============================================================");
        end
    endtask

    task display_summary;
        input integer timeout_seen;
        begin
            $display("============================================================");
            if ((fail_kind == 0) && !timeout_seen) begin
                $display("PASS");
            end
            else begin
                $display("FAIL");
                if (fail_kind == 1) begin
                    $display("first_error=REG x%0d actual=0x%08x expected=0x%08x",
                             fail_index, fail_actual, fail_expected);
                end
                else if (fail_kind == 2) begin
                    $display("first_error=DMEM word[%0d] byte_addr=0x%08x actual=0x%08x expected=0x%08x",
                             fail_index, fail_index << 2, fail_actual, fail_expected);
                end
                else if (fail_kind == 3) begin
                    $display("first_error=TIMEOUT done_word_actual=0x%08x expected=0x%08x",
                             fail_actual, fail_expected);
                end
            end
            $display("cycle_count=%0d", cycle_count);
            $display("static_instruction_count=%0d", STRESS_INSTR_COUNT);
            $display("end_condition=DMEM word[%0d] low32 == 0x%08x",
                     STRESS_DONE_WORD, STRESS_DONE_VALUE);
            $display("============================================================");
        end
    endtask

    task finish_test;
        input integer timeout_seen;
        begin
            if (!$value$plusargs("RESULT=%s", result_file)) begin
                result_file = "verify_stress/result.txt";
            end

            result_fd = $fopen(result_file, "w");
            if (result_fd == 0) begin
                $display("ERROR: cannot open result file '%0s'", result_file);
                $fdisplay(log_fd, "ERROR: cannot open result file '%0s'", result_file);
                $finish;
            end

            display_summary(timeout_seen);
            print_summary(log_fd, timeout_seen);
            print_summary(result_fd, timeout_seen);
            $fclose(result_fd);
            $fclose(log_fd);
            $finish;
        end
    endtask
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
