`timescale 1ns / 1ps

module riscv_codehex_test;
    reg clk;
    reg rst;
    reg fail;
    reg completed;
    integer i;

    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    task check_reg;
        input integer idx;
        input [31:0] expected;
        begin
            if (dut.U_RF.register[idx] !== expected) begin
                $display("FAIL: x%0d expected 0x%08x, got 0x%08x", idx, expected, dut.U_RF.register[idx]);
                fail = 1'b1;
            end
        end
    endtask

    task check_mem;
        input integer idx;
        input [31:0] expected;
        begin
            if (dut.U_DM.memory[idx] !== expected) begin
                $display("FAIL: mem[%0d] expected 0x%08x, got 0x%08x", idx, expected, dut.U_DM.memory[idx]);
                fail = 1'b1;
            end
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        fail = 1'b0;
        completed = 1'b0;

        $dumpfile("sim/riscv_codehex_test.vcd");
        $dumpvars(0, riscv_codehex_test.dut.U_PC);
        $dumpvars(0, riscv_codehex_test.dut.U_IR);
        $dumpvars(0, riscv_codehex_test.dut.U_ControlUnit);
        $dumpvars(0, riscv_codehex_test.dut.U_NPC);
        $dumpvars(0, riscv_codehex_test.dut.U_EXT);
        $dumpvars(0, riscv_codehex_test.dut.U_MUX_2to1_A);
        $dumpvars(0, riscv_codehex_test.dut.U_MUX_3to1_B);
        $dumpvars(0, riscv_codehex_test.dut.U_ALU);
        $dumpvars(0, riscv_codehex_test.dut.U_ALUOut);
        $dumpvars(0, riscv_codehex_test.dut.U_MUX_3to1_LMD);
        $dumpvars(0, riscv_codehex_test.clk);
        $dumpvars(0, riscv_codehex_test.rst);
        $dumpvars(0, riscv_codehex_test.dut.PC);
        $dumpvars(0, riscv_codehex_test.dut.NPC);
        $dumpvars(0, riscv_codehex_test.dut.out_ins);
        $dumpvars(0, riscv_codehex_test.dut.RD1);
        $dumpvars(0, riscv_codehex_test.dut.RD2);
        $dumpvars(0, riscv_codehex_test.dut.RD1_r);
        $dumpvars(0, riscv_codehex_test.dut.RD2_r);
        $dumpvars(0, riscv_codehex_test.dut.Imm32);
        $dumpvars(0, riscv_codehex_test.dut.Offset);
        $dumpvars(0, riscv_codehex_test.dut.A);
        $dumpvars(0, riscv_codehex_test.dut.B);
        $dumpvars(0, riscv_codehex_test.dut.ALU_result);
        $dumpvars(0, riscv_codehex_test.dut.ALU_result_r);
        $dumpvars(0, riscv_codehex_test.dut.WD);
        $dumpvars(0, riscv_codehex_test.dut.WR);

        for (i = 0; i < 1024; i = i + 1) begin
            dut.U_IM.memory[i] = 32'h0000_0013;
            dut.U_DM.memory[i] = 32'h0;
        end

        for (i = 0; i < 32; i = i + 1) begin
            dut.U_RF.register[i] = 32'h0;
        end

        $readmemh("hex/code.hex", dut.U_IM.memory);

        #15 rst = 1'b0;

        begin : wait_for_completion
            for (i = 0; i < 1800; i = i + 1) begin
                @(posedge clk);
                #1;
                if ((dut.PC >= 32'd132) &&
                    (dut.PC < 32'd4096) &&
                    (dut.U_RF.register[2] == 32'h0000_00c0) &&
                    (dut.U_RF.register[3] == 32'h0000_00c0) &&
                    (dut.U_RF.register[28] == 32'h0000_00ab) &&
                    (dut.U_DM.memory[20] == 32'h0000_00ab)) begin
                    completed = 1'b1;
                    disable wait_for_completion;
                end
            end
        end

        if (!completed) begin
            $display("FAIL: code.hex program did not reach completion before timeout");
            $finish_and_return(1);
        end

        check_reg(0,  32'h0000_0000);
        check_reg(1,  32'h0000_0008);
        check_reg(2,  32'h0000_00c0);
        check_reg(3,  32'h0000_00c0);
        check_reg(4,  32'h0000_0004);
        check_reg(5,  32'h0000_00c0);
        check_reg(6,  32'h0000_0008);
        check_reg(7,  32'h0000_00c0);
        check_reg(11, 32'h0000_0014);
        check_reg(12, 32'h0000_0004);
        check_reg(13, 32'h0000_000d);
        check_reg(14, 32'h0000_000c);
        check_reg(15, 32'h0000_0080);
        check_reg(19, 32'h0000_0004);
        check_reg(23, 32'h0000_007b);
        check_reg(24, 32'h0000_0678);
        check_reg(27, 32'h0000_00ab);
        check_reg(28, 32'h0000_00ab);
        check_reg(29, 32'h0000_004c);

        check_mem(0,  32'h0000_000c);
        check_mem(1,  32'h0000_0000);
        check_mem(20, 32'h0000_00ab);

        if (fail) begin
            $display("CODE.HEX TEST FAILED");
            $finish_and_return(1);
        end

        $display("CODE.HEX TEST PASSED");
        $finish;
    end

    always #5 clk = ~clk;
endmodule
