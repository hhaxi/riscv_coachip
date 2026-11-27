`timescale 1ns / 1ps

module riscv_difftest_trace;
    reg clk;
    reg rst;
    integer i;
    integer cycle;
    integer max_cycles;
    integer trace_fd;
    reg [1023:0] program_path;
    reg [1023:0] trace_path;

    wire [31:0] commit_pc;
    wire [31:0] commit_inst;
    wire commit_rf_wen;
    wire [4:0] commit_rf_waddr;
    wire [31:0] commit_rf_wdata;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    assign commit_pc = dut.memwb_PCA4 - 32'd4;
    assign commit_inst = dut.U_IM.memory[commit_pc[11:2]];
    assign commit_rf_wen = dut.RFWrite && (dut.WR != 5'b0);
    assign commit_rf_waddr = dut.WR;
    assign commit_rf_wdata = commit_rf_wen ? dut.WD : 32'b0;

    always #5 clk = ~clk;

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        cycle = 0;

        if (!$value$plusargs("PROGRAM=%s", program_path)) begin
            program_path = "hex/code.hex";
        end
        if (!$value$plusargs("TRACE=%s", trace_path)) begin
            trace_path = "tools/difftest_lite/commit.trace";
        end
        if (!$value$plusargs("CYCLES=%d", max_cycles)) begin
            max_cycles = 300;
        end

        for (i = 0; i < 1024; i = i + 1) begin
            dut.U_IM.memory[i] = 32'h0000_0013;
            dut.U_DM.memory[i] = 32'h0000_0000;
        end
        for (i = 0; i < 32; i = i + 1) begin
            dut.U_RF.register[i] = 32'h0000_0000;
        end

        $readmemh(program_path, dut.U_IM.memory);

        trace_fd = $fopen(trace_path, "w");
        if (trace_fd == 0) begin
            $display("FAIL: cannot open trace file");
            $finish_and_return(1);
        end
        $fdisplay(trace_fd, "# cycle pc inst rf_wen rf_waddr rf_wdata");

        #15 rst = 1'b0;
        repeat (max_cycles) begin
            @(posedge clk);
        end

        $fclose(trace_fd);
        $display("DIFFTEST TRACE DONE: %0d cycles -> %0s", max_cycles, trace_path);
        $finish;
    end

    always @(posedge clk) begin
        if (rst) begin
            cycle = 0;
        end
        else begin
            cycle = cycle + 1;
            if (dut.memwb_valid) begin
                $fdisplay(trace_fd, "%0d %08x %08x %0d %02x %08x",
                          cycle,
                          commit_pc,
                          commit_inst,
                          commit_rf_wen,
                          commit_rf_waddr,
                          commit_rf_wdata);
            end
        end
    end
endmodule
