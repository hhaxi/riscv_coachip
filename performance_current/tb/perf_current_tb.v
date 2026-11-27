`timescale 1ns / 1ps

module perf_current_tb;
    reg clk;
    reg rst;
    integer i;
    integer cycles;
    integer retired;
    integer alu_count;
    integer load_count;
    integer store_count;
    integer branch_count;
    integer jump_count;
    integer stop_word;
    integer has_halt;
    integer max_cycles;
    integer commit_word;
    integer stop_event;
    integer j;
    reg [31:0] commit_pc;
    reg [31:0] commit_inst;
    reg [31:0] rf_hash;
    reg [31:0] dm_hash;
    reg [2047:0] program_path;

    localparam [31:0] PERF_NOP  = 32'h0000_0013;
    localparam [31:0] PERF_HALT = 32'h0000_006f;

    riscv dut(.clk(clk), .rst(rst));

    always #5 clk = ~clk;

    task count_inst;
        input [31:0] inst;
        begin
            case (inst[6:0])
                7'b0110011, 7'b0010011: alu_count = alu_count + 1;
                7'b0000011: load_count = load_count + 1;
                7'b0100011: store_count = store_count + 1;
                7'b1100011: branch_count = branch_count + 1;
                7'b1101111, 7'b1100111: jump_count = jump_count + 1;
                default: begin end
            endcase
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        cycles = 0;
        retired = 0;
        alu_count = 0;
        load_count = 0;
        store_count = 0;
        branch_count = 0;
        jump_count = 0;
        stop_word = 0;
        has_halt = 0;
        max_cycles = 200000;

        if (!$value$plusargs("PROGRAM=%s", program_path)) begin
            $display("FAIL: missing +PROGRAM");
            $finish_and_return(1);
        end
        if (!$value$plusargs("STOP_WORD=%d", stop_word)) begin
            $display("FAIL: missing +STOP_WORD");
            $finish_and_return(1);
        end
        if (!$value$plusargs("HAS_HALT=%d", has_halt)) begin
            has_halt = 0;
        end
        if (!$value$plusargs("MAX_CYCLES=%d", max_cycles)) begin
            max_cycles = 200000;
        end

        for (i = 0; i < 2048; i = i + 1) begin
            dut.U_IM.memory.mem[i] = {32'b0, PERF_NOP};
            dut.U_DM.memory.mem[i] = 64'b0;
        end
        for (i = 0; i < 32; i = i + 1) begin
            dut.U_RF.register[i] = 32'b0;
        end

        $readmemh(program_path, dut.U_IM.memory.mem, 0, stop_word);
        repeat (5) @(posedge clk);
        rst = 1'b0;
    end

    always @(posedge clk) begin
        if (!dut.rst_sync) begin
            cycles = cycles + 1;
            stop_event = 0;

            // Branches are resolved in ID and some correctly predicted branches
            // do not appear as distinct MEM/WB events. Count an accepted branch
            // at its architectural resolution point; count other instructions
            // from MEM/WB below.
            if (dut.ifid_valid && dut.PCWrite &&
                (dut.out_ins[6:0] == 7'b1100011)) begin
                retired = retired + 1;
                branch_count = branch_count + 1;
            end

            if (dut.memwb_valid) begin
                commit_pc = dut.memwb_PCA4 - 32'd4;
                commit_word = commit_pc[12:2];
                commit_inst = dut.U_IM.memory.mem[commit_word][31:0];

                if ((has_halt != 0) && (commit_word == stop_word) &&
                    (commit_inst == PERF_HALT)) begin
                    stop_event = 1;
                end
                else if ((has_halt == 0) && (commit_word == stop_word)) begin
                    stop_event = 1;
                end

                if ((commit_inst != PERF_NOP) &&
                    (commit_inst[6:0] != 7'b1100011) &&
                    !((has_halt != 0) && (commit_word == stop_word) &&
                      (commit_inst == PERF_HALT))) begin
                    retired = retired + 1;
                    count_inst(commit_inst);
                end

                if (stop_event) begin
                    rf_hash = 32'h1357_9bdf;
                    dm_hash = 32'h2468_ace0;
                    for (j = 0; j < 32; j = j + 1) begin
                        rf_hash = {rf_hash[30:0], rf_hash[31]} ^
                                  dut.U_RF.register[j] ^ j;
                    end
                    // Keep the same 1024-word architectural-state hash window
                    // used by the original multi-cycle/pipeline comparison.
                    for (j = 0; j < 1024; j = j + 1) begin
                        dm_hash = {dm_hash[28:0], dm_hash[31:29]} ^
                                  dut.U_DM.memory.mem[j][31:0] ^ j;
                    end
                    $display("PERF_RESULT mode=current_rtl cycles=%0d retired=%0d alu=%0d load=%0d store=%0d branch=%0d jump=%0d stop_word=%0d rf_hash=%08x dm_hash=%08x",
                             cycles, retired, alu_count, load_count, store_count,
                             branch_count, jump_count, stop_word, rf_hash, dm_hash);
                    $finish;
                end
            end

            if (cycles >= max_cycles) begin
                $display("PERF_TIMEOUT mode=current_rtl cycles=%0d retired=%0d", cycles, retired);
                $finish_and_return(1);
            end
        end
    end
endmodule
