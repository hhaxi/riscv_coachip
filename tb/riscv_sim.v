`timescale 1 ps / 1 ps

module riscv_sim ();
    reg clk, rst;
    reg [31:0] code_mem [0:1023];
    integer i;
    integer row;
    integer col;

    riscv U_RISCV(
        .clk(clk), .rst(rst)
    );

    initial begin
`ifdef USE_CONTEST_SRAM
        for (i = 0; i < 1024; i = i + 1) begin
            code_mem[i] = 32'h0000_0000;
        end
        $readmemh("../hex/code.hex", code_mem);

        for (i = 0; i < 2048; i = i + 1) begin
            if (i < 1024) begin
                U_RISCV.U_IM.U_IM_SRAM.PRELOAD[i] = {32'b0, code_mem[i]};
            end
            else begin
                U_RISCV.U_IM.U_IM_SRAM.PRELOAD[i] = 64'b0;
            end

            row = (i >> 3);
            col = (i & 3'b111);
            U_RISCV.U_IM.U_IM_SRAM.MEMORY[row][col] = U_RISCV.U_IM.U_IM_SRAM.PRELOAD[i];
        end
        $display("SRAM instruction memory initialized from code.hex");
`else
        $readmemh("../hex/code.hex", U_RISCV.U_IM.memory);
        $display("Instruction memory initialized");
`endif

        clk = 1;
        #5;
        rst = 1;
        #20;
        rst = 0;
    end

    always
        #(50) clk = ~clk;

    initial begin
`ifdef DUMP_FSDB
        $fsdbDumpfile("riscv.fsdb");
        $fsdbDumpvars(0, riscv_sim, "+all");
`else
        $dumpfile("riscv.vcd");
        $dumpvars(0, riscv_sim);
`endif
    end

    initial begin
        #50000;
        $display("Simulation timeout - stopping");
        $finish;
    end

endmodule
