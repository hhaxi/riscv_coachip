`timescale 1ns / 1ps

module branch_pred_accuracy_tb;
    reg clk;
    reg rst;
    integer i;
    integer j;
    integer cycles;
    integer stop_word;
    integer has_halt;
    integer max_cycles;
    integer commit_word;
    integer stop_event;

    integer branch_total;
    integer branch_correct;
    integer branch_mispredict;
    integer predicted_taken;
    integer predicted_not_taken;
    integer actual_taken;
    integer actual_not_taken;
    integer true_positive;
    integer true_negative;
    integer false_positive;
    integer false_negative;
    integer backward_total;
    integer backward_correct;
    integer forward_total;
    integer forward_correct;
    integer branch_stall_cycles;

    reg [31:0] commit_pc;
    reg [31:0] commit_inst;
    reg [31:0] rf_hash;
    reg [31:0] dm_hash;
    reg [2047:0] program_path;

    localparam [31:0] PERF_NOP  = 32'h0000_0013;
    localparam [31:0] PERF_HALT = 32'h0000_006f;
    localparam [6:0]  BTYPE_OP  = 7'b1100011;

    riscv dut(.clk(clk), .rst(rst));

    always #5 clk = ~clk;

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        cycles = 0;
        stop_word = 0;
        has_halt = 0;
        max_cycles = 200000;

        branch_total = 0;
        branch_correct = 0;
        branch_mispredict = 0;
        predicted_taken = 0;
        predicted_not_taken = 0;
        actual_taken = 0;
        actual_not_taken = 0;
        true_positive = 0;
        true_negative = 0;
        false_positive = 0;
        false_negative = 0;
        backward_total = 0;
        backward_correct = 0;
        forward_total = 0;
        forward_correct = 0;
        branch_stall_cycles = 0;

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

            // Count held branch cycles separately. They are not prediction events.
            if (dut.ifid_valid && (dut.out_ins[6:0] == BTYPE_OP) &&
                dut.BranchStall) begin
                branch_stall_cycles = branch_stall_cycles + 1;
            end

            // U_NPC.is_btype_id is true once, when the ID-stage branch is valid
            // and all branch operands are ready. P is the prediction carried with
            // that branch; A is the forwarded-operand comparison result.
            if (dut.U_NPC.is_btype_id) begin
                branch_total = branch_total + 1;

                if (dut.U_NPC.branch_predict_taken_id)
                    predicted_taken = predicted_taken + 1;
                else
                    predicted_not_taken = predicted_not_taken + 1;

                if (dut.U_NPC.branch_taken_id)
                    actual_taken = actual_taken + 1;
                else
                    actual_not_taken = actual_not_taken + 1;

                if (dut.U_NPC.branch_predict_taken_id ==
                    dut.U_NPC.branch_taken_id) begin
                    branch_correct = branch_correct + 1;
                    if (dut.U_NPC.id_Offset[11])
                        backward_correct = backward_correct + 1;
                    else
                        forward_correct = forward_correct + 1;
                end
                else begin
                    branch_mispredict = branch_mispredict + 1;
                end

                if (dut.U_NPC.id_Offset[11])
                    backward_total = backward_total + 1;
                else
                    forward_total = forward_total + 1;

                case ({dut.U_NPC.branch_predict_taken_id,
                       dut.U_NPC.branch_taken_id})
                    2'b11: true_positive  = true_positive + 1;
                    2'b00: true_negative  = true_negative + 1;
                    2'b10: false_positive = false_positive + 1;
                    2'b01: false_negative = false_negative + 1;
                endcase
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

                if (stop_event) begin
                    rf_hash = 32'h1357_9bdf;
                    dm_hash = 32'h2468_ace0;
                    for (j = 0; j < 32; j = j + 1) begin
                        rf_hash = {rf_hash[30:0], rf_hash[31]} ^
                                  dut.U_RF.register[j] ^ j;
                    end
                    for (j = 0; j < 1024; j = j + 1) begin
                        dm_hash = {dm_hash[28:0], dm_hash[31:29]} ^
                                  dut.U_DM.memory.mem[j][31:0] ^ j;
                    end

                    $display("BRANCH_RESULT cycles=%0d total=%0d correct=%0d mispredict=%0d pred_taken=%0d pred_not_taken=%0d actual_taken=%0d actual_not_taken=%0d tp=%0d tn=%0d fp=%0d fn=%0d backward_total=%0d backward_correct=%0d forward_total=%0d forward_correct=%0d stall_cycles=%0d rf_hash=%08x dm_hash=%08x",
                             cycles, branch_total, branch_correct,
                             branch_mispredict, predicted_taken,
                             predicted_not_taken, actual_taken,
                             actual_not_taken, true_positive, true_negative,
                             false_positive, false_negative, backward_total,
                             backward_correct, forward_total, forward_correct,
                             branch_stall_cycles, rf_hash, dm_hash);
                    $finish;
                end
            end

            if (cycles >= max_cycles) begin
                $display("BRANCH_TIMEOUT cycles=%0d total=%0d", cycles,
                         branch_total);
                $finish_and_return(1);
            end
        end
    end
endmodule
