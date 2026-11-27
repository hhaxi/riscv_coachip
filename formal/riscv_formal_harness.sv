`timescale 1ns/1ps

module riscv_formal_harness(
    input clk,
    input rst
);
    riscv dut(
        .clk(clk),
        .rst(rst)
    );

    reg past_valid;
    reg past_stall;
    reg past_redirect;
    reg past_flush_idex;
    reg [31:0] past_pc;
    reg [31:0] past_ifid_pc;
    reg [31:0] past_ifid_pca4;
    reg past_ifid_valid;
    reg past_ifid_predict_taken;

`ifdef FORMAL
    initial begin
        assume(rst);
    end

    always @(posedge clk) begin
        if (past_valid) begin
            assume(!rst);
        end
    end
`endif

`ifdef FORMAL
`define ASSERT_TRUE(NAME, COND) assert(COND);
`else
`define ASSERT_TRUE(NAME, COND) \
    if (((COND) !== 1'b1)) begin \
        $display("ASSERT_FAIL %s time=%0t pc=%08x ifid_pc=%08x idex_pc=%08x", NAME, $time, dut.PC, dut.ifid_PC, dut.idex_PC); \
        $fatal(1); \
    end
`endif

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            past_valid <= 1'b0;
            past_stall <= 1'b0;
            past_redirect <= 1'b0;
            past_flush_idex <= 1'b0;
            past_pc <= 32'b0;
            past_ifid_pc <= 32'b0;
            past_ifid_pca4 <= 32'b0;
            past_ifid_valid <= 1'b0;
            past_ifid_predict_taken <= 1'b0;
        end
        else begin
            if (past_valid) begin
                `ASSERT_TRUE("rfwrite_gated_by_memwb_valid", dut.RFWrite == (dut.memwb_valid && dut.memwb_RFWrite))
                `ASSERT_TRUE("dmctrl_gated_by_exmem_valid", dut.DMCtrl == (dut.exmem_valid && dut.exmem_DMCtrl))
                `ASSERT_TRUE("mem_write_gated_by_ex_stage", dut.U_DM.write_en == (!rst && dut.idex_valid && dut.exmem_pipe_en && dut.idex_DMCtrl))
                `ASSERT_TRUE("imem_read_gated_by_pcwrite", dut.U_IM.read_en == (!rst && dut.InsMemRW && dut.PCWrite))
                `ASSERT_TRUE("x0_storage_stays_zero", dut.U_RF.register[0] === 32'b0)

                if (dut.rs1 == 5'b0) begin
                    `ASSERT_TRUE("rs1_x0_reads_zero", dut.RD1 === 32'b0)
                end
                if (dut.rs2 == 5'b0) begin
                    `ASSERT_TRUE("rs2_x0_reads_zero", dut.RD2 === 32'b0)
                end

                if (!dut.memwb_valid) begin
                    `ASSERT_TRUE("invalid_memwb_has_no_rfwrite", !dut.RFWrite)
                end
                if (!dut.exmem_valid) begin
                    `ASSERT_TRUE("invalid_exmem_has_no_store", !dut.DMCtrl)
                end

                if (past_flush_idex) begin
                    `ASSERT_TRUE("flush_idex_clears_idex_valid", !dut.idex_valid)
                end

                if (past_redirect) begin
                    `ASSERT_TRUE("redirect_flushes_ifid", !dut.ifid_valid)
                end

                if (past_stall && !past_redirect) begin
                    `ASSERT_TRUE("stall_holds_pc", dut.PC == past_pc)
                    `ASSERT_TRUE("stall_holds_ifid_pc", dut.ifid_PC == past_ifid_pc)
                    `ASSERT_TRUE("stall_holds_ifid_pca4", dut.ifid_PCA4 == past_ifid_pca4)
                    `ASSERT_TRUE("stall_holds_ifid_valid", dut.ifid_valid == past_ifid_valid)
                    `ASSERT_TRUE("stall_holds_ifid_prediction", dut.ifid_predict_taken == past_ifid_predict_taken)
                end
            end

            past_valid <= 1'b1;
            past_stall <= dut.U_ControlUnit.stall;
            past_redirect <= dut.PipeRedirect;
            past_flush_idex <= dut.PipeFlushIDEX;
            past_pc <= dut.PC;
            past_ifid_pc <= dut.ifid_PC;
            past_ifid_pca4 <= dut.ifid_PCA4;
            past_ifid_valid <= dut.ifid_valid;
            past_ifid_predict_taken <= dut.ifid_predict_taken;
        end
    end

`undef ASSERT_TRUE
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
