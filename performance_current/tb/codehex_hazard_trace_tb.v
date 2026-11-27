`timescale 1ns / 1ps

// Diagnostic-only trace for checking whether code_hex contains an actual
// load-use or branch/JALR data stall.  It does not drive the DUT.
module codehex_hazard_trace_tb;
    reg clk;
    reg rst;
    integer i;
    integer cycle;
    integer stop_word;
    integer memwb_word;
    integer idx_ifid;
    integer idx_idex;
    integer idx_exmem;
    integer idx_memwb;
    integer stop_event;
    reg [31:0] ifid_inst;
    reg [31:0] idex_inst;
    reg [31:0] exmem_inst;
    reg [31:0] memwb_inst;

    localparam [31:0] PERF_NOP = 32'h0000_0013;
    localparam [31:0] PERF_HALT = 32'h0000_006f;
    localparam [6:0] LOAD_OP = 7'b0000011;
    localparam [6:0] BTYPE_OP = 7'b1100011;
    localparam [6:0] JALR_OP = 7'b1100111;

    riscv dut(.clk(clk), .rst(rst));
    always #5 clk = ~clk;

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        cycle = 0;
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

    always @(posedge clk) begin
        if (!dut.rst_sync) begin
            cycle = cycle + 1;
            ifid_inst = PERF_NOP;
            idex_inst = PERF_NOP;
            exmem_inst = PERF_NOP;
            memwb_inst = PERF_NOP;
            if (dut.ifid_valid) begin
                idx_ifid = dut.ifid_PC[12:2];
                ifid_inst = dut.U_IM.memory.mem[idx_ifid][31:0];
            end
            if (dut.idex_valid) begin
                idx_idex = (dut.idex_PCA4 - 32'd4) >> 2;
                idex_inst = dut.U_IM.memory.mem[idx_idex][31:0];
            end
            if (dut.exmem_valid) begin
                idx_exmem = (dut.exmem_PCA4 - 32'd4) >> 2;
                exmem_inst = dut.U_IM.memory.mem[idx_exmem][31:0];
            end
            if (dut.memwb_valid) begin
                idx_memwb = (dut.memwb_PCA4 - 32'd4) >> 2;
                memwb_inst = dut.U_IM.memory.mem[idx_memwb][31:0];
            end

            // Print every load/branch/JALR in flight and every cycle in which
            // any detector asserts. This is intentionally verbose enough to
            // expose a missed dynamic dependency.
            if ((ifid_inst[6:0] == LOAD_OP) ||
                (idex_inst[6:0] == LOAD_OP) ||
                (exmem_inst[6:0] == LOAD_OP) ||
                (ifid_inst[6:0] == BTYPE_OP) ||
                (idex_inst[6:0] == BTYPE_OP) ||
                (ifid_inst[6:0] == JALR_OP) ||
                (idex_inst[6:0] == JALR_OP) ||
                dut.U_ControlUnit.load_use_stall ||
                dut.U_ControlUnit.branch_data_stall ||
                dut.U_ControlUnit.exmem_load_use_stall) begin
                $display(
                    "TRACE cycle=%0d IFID(pc=%0d,inst=%08x,v=%b) ID/EX(pc=%0d,inst=%08x,v=%b) EX/MEM(pc=%0d,inst=%08x,v=%b) MEM/WB(pc=%0d,inst=%08x,v=%b) load_use=%b branch_data=%b exmem_load_branch=%b stall=%b BranchStall=%b PipeRedirect=%b",
                    cycle,
                    dut.ifid_PC, ifid_inst, dut.ifid_valid,
                    dut.idex_PCA4 - 32'd4, idex_inst, dut.idex_valid,
                    dut.exmem_PCA4 - 32'd4, exmem_inst, dut.exmem_valid,
                    dut.memwb_PCA4 - 32'd4, memwb_inst, dut.memwb_valid,
                    dut.U_ControlUnit.load_use_stall,
                    dut.U_ControlUnit.branch_data_stall,
                    dut.U_ControlUnit.exmem_load_use_stall,
                    dut.U_ControlUnit.stall,
                    dut.BranchStall, dut.PipeRedirect
                );
            end

            if (dut.memwb_valid) begin
                memwb_word = (dut.memwb_PCA4 - 32'd4) >> 2;
                stop_event = (memwb_word == stop_word);
                if (stop_event) begin
                    $display("TRACE_DONE cycles=%0d", cycle);
                    $finish;
                end
            end
        end
    end
endmodule
