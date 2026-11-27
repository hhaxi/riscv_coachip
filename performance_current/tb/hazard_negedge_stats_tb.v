`timescale 1ns / 1ps

// Independent falling-edge monitor used to cross-check the primary
// rising-edge hazard statistics. It counts only control-stall signals.
module hazard_negedge_stats_tb;
    reg clk;
    reg rst;
    integer i;
    integer cycles;
    integer stop_word;
    integer has_halt;
    integer max_cycles;
    integer commit_word;
    integer stop_event;
    integer stall_cycles;
    integer load_use_cycles;
    integer branch_data_cycles;
    integer exmem_load_branch_cycles;
    integer normal_load_use_cycles;
    integer branch_idex_nonload_cycles;
    integer branch_idex_load_cycles;
    integer branch_exmem_load_cycles;
    integer mixed_overlap_cycles;
    integer pcwrite_mismatch_cycles;
    reg [31:0] commit_inst;
    reg [2047:0] program_path;

    localparam [31:0] PERF_NOP  = 32'h0000_0013;
    localparam [31:0] PERF_HALT = 32'h0000_006f;

    riscv dut(.clk(clk), .rst(rst));
    always #5 clk = ~clk;

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        cycles = 0;
        stop_word = 0;
        has_halt = 0;
        max_cycles = 200000;
        stall_cycles = 0;
        load_use_cycles = 0;
        branch_data_cycles = 0;
        exmem_load_branch_cycles = 0;
        normal_load_use_cycles = 0;
        branch_idex_nonload_cycles = 0;
        branch_idex_load_cycles = 0;
        branch_exmem_load_cycles = 0;
        mixed_overlap_cycles = 0;
        pcwrite_mismatch_cycles = 0;

        if (!$value$plusargs("PROGRAM=%s", program_path)) begin
            $display("FAIL: missing +PROGRAM");
            $finish_and_return(1);
        end
        if (!$value$plusargs("STOP_WORD=%d", stop_word)) begin
            $display("FAIL: missing +STOP_WORD");
            $finish_and_return(1);
        end
        if (!$value$plusargs("HAS_HALT=%d", has_halt))
            has_halt = 0;
        if (!$value$plusargs("MAX_CYCLES=%d", max_cycles))
            max_cycles = 200000;

        for (i = 0; i < 2048; i = i + 1) begin
            dut.U_IM.memory.mem[i] = {32'b0, PERF_NOP};
            dut.U_DM.memory.mem[i] = 64'b0;
        end
        for (i = 0; i < 32; i = i + 1)
            dut.U_RF.register[i] = 32'b0;
        $readmemh(program_path, dut.U_IM.memory.mem, 0, stop_word);
        repeat (5) @(posedge clk);
        rst = 1'b0;
    end

    always @(negedge clk) begin
        if (!dut.rst_sync) begin
            cycles = cycles + 1;

            if (dut.U_ControlUnit.load_use_stall)
                load_use_cycles = load_use_cycles + 1;
            if (dut.U_ControlUnit.branch_data_stall)
                branch_data_cycles = branch_data_cycles + 1;
            if (dut.U_ControlUnit.exmem_load_use_stall)
                exmem_load_branch_cycles =
                    exmem_load_branch_cycles + 1;

            if (dut.U_ControlUnit.stall) begin
                stall_cycles = stall_cycles + 1;
                case ({
                    dut.U_ControlUnit.branch_data_stall,
                    dut.U_ControlUnit.exmem_load_use_stall,
                    dut.U_ControlUnit.load_use_stall
                })
                    3'b001:
                        normal_load_use_cycles =
                            normal_load_use_cycles + 1;
                    3'b100:
                        branch_idex_nonload_cycles =
                            branch_idex_nonload_cycles + 1;
                    3'b101:
                        branch_idex_load_cycles =
                            branch_idex_load_cycles + 1;
                    3'b010:
                        branch_exmem_load_cycles =
                            branch_exmem_load_cycles + 1;
                    default:
                        mixed_overlap_cycles =
                            mixed_overlap_cycles + 1;
                endcase
            end

            if (dut.U_ControlUnit.stall !== !dut.PCWrite)
                pcwrite_mismatch_cycles =
                    pcwrite_mismatch_cycles + 1;

            stop_event = 0;
            if (dut.memwb_valid) begin
                commit_word = (dut.memwb_PCA4 - 32'd4) >> 2;
                commit_inst =
                    dut.U_IM.memory.mem[commit_word][31:0];
                if ((has_halt != 0) &&
                    (commit_word == stop_word) &&
                    (commit_inst == PERF_HALT))
                    stop_event = 1;
                else if ((has_halt == 0) &&
                         (commit_word == stop_word))
                    stop_event = 1;
            end

            if (stop_event) begin
                $display(
                    "NEGEDGE_HAZARD_RESULT cycles=%0d stall=%0d load_use=%0d branch_data=%0d exmem_load_branch=%0d normal_load_use=%0d branch_idex_nonload=%0d branch_idex_load=%0d branch_exmem_load=%0d mixed_overlap=%0d pcwrite_mismatch=%0d",
                    cycles, stall_cycles, load_use_cycles,
                    branch_data_cycles, exmem_load_branch_cycles,
                    normal_load_use_cycles,
                    branch_idex_nonload_cycles,
                    branch_idex_load_cycles,
                    branch_exmem_load_cycles,
                    mixed_overlap_cycles,
                    pcwrite_mismatch_cycles
                );
                $finish;
            end

            if (cycles >= max_cycles) begin
                $display("NEGEDGE_TIMEOUT cycles=%0d", cycles);
                $finish_and_return(1);
            end
        end
    end
endmodule
