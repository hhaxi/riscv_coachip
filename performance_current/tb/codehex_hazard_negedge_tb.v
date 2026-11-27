`timescale 1ns / 1ps

// Independent edge-sampling check for code_hex.  The monitor samples the
// combinational hazard signals on the falling edge, separate from the main
// performance monitor's rising-edge accounting.
module codehex_hazard_negedge_tb;
    reg clk;
    reg rst;
    reg done;
    integer i;
    integer cycle;
    integer stall_cycles;
    integer load_use_cycles;
    integer branch_data_cycles;
    integer exmem_load_branch_cycles;
    integer mismatch_cycles;
    integer stop_word;
    integer stop_idx;

    localparam [31:0] PERF_NOP = 32'h0000_0013;

    riscv dut(.clk(clk), .rst(rst));
    always #5 clk = ~clk;

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        done = 1'b0;
        cycle = 0;
        stall_cycles = 0;
        load_use_cycles = 0;
        branch_data_cycles = 0;
        exmem_load_branch_cycles = 0;
        mismatch_cycles = 0;
        stop_word = 32;

        for (i = 0; i < 2048; i = i + 1) begin
            dut.U_IM.memory.mem[i] = {32'b0, PERF_NOP};
            dut.U_DM.memory.mem[i] = 64'b0;
        end
        for (i = 0; i < 32; i = i + 1)
            dut.U_RF.register[i] = 32'b0;
        $readmemh(
            "E:/riscv_comp_ini/riscv_comp/artifacts/perf_compare/programs/code_hex.hex",
            dut.U_IM.memory.mem, 0, stop_word
        );
        repeat (5) @(posedge clk);
        rst = 1'b0;
    end

    // Detect the final instruction at its MEM/WB observation point.
    always @(posedge clk) begin
        if (!dut.rst_sync && dut.memwb_valid) begin
            stop_idx = (dut.memwb_PCA4 - 32'd4) >> 2;
            if (stop_idx == stop_word)
                done = 1'b1;
        end
    end

    always @(negedge clk) begin
        if (!dut.rst_sync) begin
            cycle = cycle + 1;
            if (dut.U_ControlUnit.stall)
                stall_cycles = stall_cycles + 1;
            if (dut.U_ControlUnit.load_use_stall)
                load_use_cycles = load_use_cycles + 1;
            if (dut.U_ControlUnit.branch_data_stall)
                branch_data_cycles = branch_data_cycles + 1;
            if (dut.U_ControlUnit.exmem_load_use_stall)
                exmem_load_branch_cycles =
                    exmem_load_branch_cycles + 1;
            if (dut.U_ControlUnit.stall !== !dut.PCWrite)
                mismatch_cycles = mismatch_cycles + 1;

            if (done) begin
                $display(
                    "NEGEDGE_RESULT cycles=%0d stall=%0d load_use=%0d branch_data=%0d exmem_load_branch=%0d pcwrite_mismatch=%0d",
                    cycle, stall_cycles, load_use_cycles,
                    branch_data_cycles, exmem_load_branch_cycles,
                    mismatch_cycles
                );
                $finish;
            end
        end
    end
endmodule
