`timescale 1ns / 1ps

module tb_riscv_difftest;
    reg clk;
    reg rst;
    wire [31:0] commit_pc;
    wire commit_valid;
    wire commit_rf_wen;
    wire [4:0] commit_rd;
    wire [31:0] commit_wd;
    wire [31:0] commit_inst;

    reg [31:0] im_mem [0:1023];
    reg [31:0] dm_mem [0:1023];

    integer cycle;
    integer commit_count;
    integer trace_fd;

    riscv u_riscv (
        .clk(clk),
        .rst(rst)
    );

    // Probe internal signals for commit trace
    assign commit_valid = u_riscv.memwb_valid;
    assign commit_pc    = u_riscv.memwb_PCA4 - 32'd4;
    assign commit_rf_wen = u_riscv.memwb_RFWrite;
    assign commit_rd    = u_riscv.memwb_WR;
    assign commit_wd    = u_riscv.WD;

    // Extract instruction word from IM SRAM array (for trace)
    // We need to read the IM SRAM behavioral model
    assign commit_inst = u_riscv.U_IM.U_IM_SRAM.mem[u_riscv.memwb_PCA4[12:2] - 12'd1];

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst = 1;
        cycle = 0;
        commit_count = 0;

        // Load hex file
        $readmemh("program.hex", u_riscv.U_IM.U_IM_SRAM.mem);

        trace_fd = $fopen("commit.trace", "w");
        $fdisplay(trace_fd, "# cycle pc inst rf_wen rf_waddr rf_wdata");

        #15 rst = 0;
    end

    always @(posedge clk) begin
        if (!rst) begin
            cycle <= cycle + 1;
            if (commit_valid) begin
                commit_count <= commit_count + 1;
                $fdisplay(trace_fd, "%0d %h %h %b %0d %h",
                    cycle,
                    commit_pc,
                    commit_inst,
                    commit_rf_wen,
                    commit_rf_wen ? commit_rd : 0,
                    commit_rf_wen ? commit_wd : 32'h0
                );
            end

            // Timeout
            if (cycle >= 5000) begin
                $display("TIMEOUT at cycle %0d, commits=%0d", cycle, commit_count);
                $fclose(trace_fd);
                $finish;
            end
        end
    end

    // Check for halt (ebreak or infinite loop detection)
    wire [31:0] if_inst = u_riscv.out_ins;
    wire halt_detected = (if_inst == 32'h00100073) ||  // ebreak
                         (if_inst == 32'h0000006f) ||  // j . (infinite loop)
                         (u_riscv.memwb_PCA4 == commit_pc && commit_valid && commit_count > 3);

    // Stop after 3 cycles of no new commits
    reg [2:0] idle_cnt;
    always @(posedge clk) begin
        if (!rst) begin
            if (commit_valid)
                idle_cnt <= 0;
            else if (idle_cnt < 7)
                idle_cnt <= idle_cnt + 1;
        end
    end

    always @(posedge clk) begin
        if (idle_cnt == 7) begin
            $display("IDLE: stopped at cycle %0d, commits=%0d", cycle, commit_count);
            $fclose(trace_fd);
            $finish;
        end
    end

endmodule
