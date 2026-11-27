`timescale 1ns / 1ps

// Read-only performance monitor for the current monolithic RTL.
// It does not drive any internal control signal; it only observes the DUT.
module hazard_forward_stats_tb;
    reg clk;
    reg rst;

    integer i;
    integer j;
    integer cycles;
    integer retired;
    integer stop_word;
    integer has_halt;
    integer max_cycles;
    integer commit_word;
    integer stop_event;

    integer stall_cycles;
    integer stall_episodes;
    integer branch_stall_cycles;
    integer redirect_suppressed_hazard_cycles;
    integer redirect_flush_cycles;

    // Raw, potentially overlapping detector outputs.
    integer raw_load_use_cycles;
    integer raw_branch_data_cycles;
    integer raw_exmem_load_branch_cycles;

    // Mutually exclusive effective-stall categories.
    integer normal_load_use_cycles;
    integer branch_idex_nonload_cycles;
    integer branch_idex_load_cycles;
    integer branch_exmem_load_cycles;
    integer mixed_overlap_cycles;

    // Meaningful forwarding selections, qualified by the consuming opcode.
    integer forward_cycles;
    integer forward_and_stall_cycles;
    integer forward_operand_events;
    integer exmem_forward_operands;
    integer memwb_forward_operands;
    integer wbhold_forward_operands;
    integer npc_exmem_forward_operands;
    integer npc_memwb_forward_operands;
    integer store_data_forward_operands;

    integer ex_word;
    reg [31:0] ex_inst;
    reg ex_uses_rs1;
    reg ex_uses_rs2;
    reg ex_is_store;
    reg id_uses_rs1;
    reg id_uses_rs2;
    reg any_forward_this_cycle;
    reg prev_stall;

    reg id_rs1_exmem_match;
    reg id_rs1_memwb_match;
    reg id_rs2_exmem_match;
    reg id_rs2_memwb_match;

    reg [31:0] commit_pc;
    reg [31:0] commit_inst;
    reg [31:0] rf_hash;
    reg [31:0] dm_hash;
    reg [2047:0] program_path;

    localparam [31:0] PERF_NOP  = 32'h0000_0013;
    localparam [31:0] PERF_HALT = 32'h0000_006f;

    localparam [6:0] RTYPE_OP = 7'b0110011;
    localparam [6:0] ITYPE_OP = 7'b0010011;
    localparam [6:0] LOAD_OP  = 7'b0000011;
    localparam [6:0] STORE_OP = 7'b0100011;
    localparam [6:0] BTYPE_OP = 7'b1100011;
    localparam [6:0] JALR_OP  = 7'b1100111;
    // WDSel_FromMEM is 2'b01 in both RTL variants.  EX/MEM loads are
    // deliberately excluded from the ID-stage forwarding count.
    localparam [1:0] WDSel_FROM_MEM = 2'b01;

    riscv dut(.clk(clk), .rst(rst));

    wire mon_load_use = dut.U_ControlUnit.load_use_stall;
    wire mon_branch_data = dut.U_ControlUnit.branch_data_stall;
    wire mon_exmem_load_branch = dut.U_ControlUnit.exmem_load_use_stall;
    wire mon_stall = dut.U_ControlUnit.stall;

    always #5 clk = ~clk;

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        cycles = 0;
        retired = 0;
        stop_word = 0;
        has_halt = 0;
        max_cycles = 200000;

        stall_cycles = 0;
        stall_episodes = 0;
        branch_stall_cycles = 0;
        redirect_suppressed_hazard_cycles = 0;
        redirect_flush_cycles = 0;

        raw_load_use_cycles = 0;
        raw_branch_data_cycles = 0;
        raw_exmem_load_branch_cycles = 0;

        normal_load_use_cycles = 0;
        branch_idex_nonload_cycles = 0;
        branch_idex_load_cycles = 0;
        branch_exmem_load_cycles = 0;
        mixed_overlap_cycles = 0;

        forward_cycles = 0;
        forward_and_stall_cycles = 0;
        forward_operand_events = 0;
        exmem_forward_operands = 0;
        memwb_forward_operands = 0;
        wbhold_forward_operands = 0;
        npc_exmem_forward_operands = 0;
        npc_memwb_forward_operands = 0;
        store_data_forward_operands = 0;
        prev_stall = 1'b0;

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

    always @(posedge clk) begin
        if (!dut.rst_sync) begin
            cycles = cycles + 1;
            stop_event = 0;

            // Raw detector counts show overlap. Effective categories below are
            // mutually exclusive and therefore sum exactly to stall_cycles.
            if (mon_load_use)
                raw_load_use_cycles = raw_load_use_cycles + 1;
            if (mon_branch_data)
                raw_branch_data_cycles = raw_branch_data_cycles + 1;
            if (mon_exmem_load_branch)
                raw_exmem_load_branch_cycles =
                    raw_exmem_load_branch_cycles + 1;

            if ((mon_load_use || mon_branch_data ||
                 mon_exmem_load_branch) && dut.PipeRedirect)
                redirect_suppressed_hazard_cycles =
                    redirect_suppressed_hazard_cycles + 1;

            if (mon_stall) begin
                stall_cycles = stall_cycles + 1;
                if (!prev_stall)
                    stall_episodes = stall_episodes + 1;

                case ({mon_branch_data, mon_exmem_load_branch,
                       mon_load_use})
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
                        mixed_overlap_cycles = mixed_overlap_cycles + 1;
                endcase
            end

            if (dut.BranchStall && mon_stall)
                branch_stall_cycles = branch_stall_cycles + 1;

            if (dut.PipeFlushIDEX && !mon_stall)
                redirect_flush_cycles = redirect_flush_cycles + 1;

            // Recover the EX-stage opcode from its PC. This prevents immediate
            // fields that happen to equal a register number from being counted
            // as consumed source operands.
            ex_inst = PERF_NOP;
            ex_uses_rs1 = 1'b0;
            ex_uses_rs2 = 1'b0;
            ex_is_store = 1'b0;
            if (dut.idex_valid) begin
                ex_word = (dut.idex_PCA4 - 32'd4) >> 2;
                if ((ex_word >= 0) && (ex_word < 2048))
                    ex_inst = dut.U_IM.memory.mem[ex_word][31:0];

                case (ex_inst[6:0])
                    RTYPE_OP: begin
                        ex_uses_rs1 = 1'b1;
                        ex_uses_rs2 = 1'b1;
                    end
                    ITYPE_OP, LOAD_OP: begin
                        ex_uses_rs1 = 1'b1;
                    end
                    STORE_OP: begin
                        ex_uses_rs1 = 1'b1;
                        ex_uses_rs2 = 1'b1;
                        ex_is_store = 1'b1;
                    end
                    default: begin
                    end
                endcase
            end

            any_forward_this_cycle = 1'b0;

            if (dut.idex_valid && ex_uses_rs1) begin
                if (dut.U_ControlUnit.match_ex_rs1_exmem) begin
                    exmem_forward_operands = exmem_forward_operands + 1;
                    forward_operand_events = forward_operand_events + 1;
                    any_forward_this_cycle = 1'b1;
                end
                else if (dut.U_ControlUnit.match_ex_rs1_memwb) begin
                    memwb_forward_operands = memwb_forward_operands + 1;
                    forward_operand_events = forward_operand_events + 1;
                    any_forward_this_cycle = 1'b1;
                end
                else if (dut.U_ControlUnit.match_ex_rs1_wb) begin
                    wbhold_forward_operands = wbhold_forward_operands + 1;
                    forward_operand_events = forward_operand_events + 1;
                    any_forward_this_cycle = 1'b1;
                end
            end

            if (dut.idex_valid && ex_uses_rs2) begin
                if (dut.U_ControlUnit.match_ex_rs2_exmem) begin
                    exmem_forward_operands = exmem_forward_operands + 1;
                    forward_operand_events = forward_operand_events + 1;
                    any_forward_this_cycle = 1'b1;
                    if (ex_is_store)
                        store_data_forward_operands =
                            store_data_forward_operands + 1;
                end
                else if (dut.U_ControlUnit.match_ex_rs2_memwb) begin
                    memwb_forward_operands = memwb_forward_operands + 1;
                    forward_operand_events = forward_operand_events + 1;
                    any_forward_this_cycle = 1'b1;
                    if (ex_is_store)
                        store_data_forward_operands =
                            store_data_forward_operands + 1;
                end
                else if (dut.U_ControlUnit.match_ex_rs2_wb) begin
                    wbhold_forward_operands = wbhold_forward_operands + 1;
                    forward_operand_events = forward_operand_events + 1;
                    any_forward_this_cycle = 1'b1;
                    if (ex_is_store)
                        store_data_forward_operands =
                            store_data_forward_operands + 1;
                end
            end

            // ID-stage forwarding used by B-type and JALR resolution in NPC.
            id_uses_rs1 = dut.ifid_valid && !dut.BranchStall &&
                          ((dut.out_ins[6:0] == BTYPE_OP) ||
                           (dut.out_ins[6:0] == JALR_OP));
            id_uses_rs2 = dut.ifid_valid && !dut.BranchStall &&
                          (dut.out_ins[6:0] == BTYPE_OP);

            id_rs1_exmem_match = id_uses_rs1 &&
                                 dut.exmem_valid &&
                                 dut.exmem_RFWrite &&
                                 (dut.exmem_WR != 5'b0) &&
                                 (dut.exmem_WDSel != WDSel_FROM_MEM) &&
                                 (dut.exmem_WR == dut.rs1);
            id_rs1_memwb_match = id_uses_rs1 &&
                                 !id_rs1_exmem_match &&
                                 dut.memwb_valid &&
                                 dut.memwb_RFWrite &&
                                 (dut.memwb_WR != 5'b0) &&
                                 (dut.memwb_WR == dut.rs1);
            id_rs2_exmem_match = id_uses_rs2 &&
                                 dut.exmem_valid &&
                                 dut.exmem_RFWrite &&
                                 (dut.exmem_WR != 5'b0) &&
                                 (dut.exmem_WDSel != WDSel_FROM_MEM) &&
                                 (dut.exmem_WR == dut.rs2);
            id_rs2_memwb_match = id_uses_rs2 &&
                                 !id_rs2_exmem_match &&
                                 dut.memwb_valid &&
                                 dut.memwb_RFWrite &&
                                 (dut.memwb_WR != 5'b0) &&
                                 (dut.memwb_WR == dut.rs2);

            if (id_rs1_exmem_match) begin
                npc_exmem_forward_operands =
                    npc_exmem_forward_operands + 1;
                forward_operand_events = forward_operand_events + 1;
                any_forward_this_cycle = 1'b1;
            end
            else if (id_rs1_memwb_match) begin
                npc_memwb_forward_operands =
                    npc_memwb_forward_operands + 1;
                forward_operand_events = forward_operand_events + 1;
                any_forward_this_cycle = 1'b1;
            end

            if (id_rs2_exmem_match) begin
                npc_exmem_forward_operands =
                    npc_exmem_forward_operands + 1;
                forward_operand_events = forward_operand_events + 1;
                any_forward_this_cycle = 1'b1;
            end
            else if (id_rs2_memwb_match) begin
                npc_memwb_forward_operands =
                    npc_memwb_forward_operands + 1;
                forward_operand_events = forward_operand_events + 1;
                any_forward_this_cycle = 1'b1;
            end

            if (any_forward_this_cycle) begin
                forward_cycles = forward_cycles + 1;
                if (mon_stall)
                    forward_and_stall_cycles =
                        forward_and_stall_cycles + 1;
            end

            prev_stall = mon_stall;

            // Use the same retirement definition as perf_current_tb.
            if (dut.ifid_valid && dut.PCWrite &&
                (dut.out_ins[6:0] == BTYPE_OP))
                retired = retired + 1;

            if (dut.memwb_valid) begin
                commit_pc = dut.memwb_PCA4 - 32'd4;
                commit_word = commit_pc[12:2];
                commit_inst =
                    dut.U_IM.memory.mem[commit_word][31:0];

                if ((has_halt != 0) && (commit_word == stop_word) &&
                    (commit_inst == PERF_HALT))
                    stop_event = 1;
                else if ((has_halt == 0) &&
                         (commit_word == stop_word))
                    stop_event = 1;

                if ((commit_inst != PERF_NOP) &&
                    (commit_inst[6:0] != BTYPE_OP) &&
                    !((has_halt != 0) &&
                      (commit_word == stop_word) &&
                      (commit_inst == PERF_HALT)))
                    retired = retired + 1;

                if (stop_event) begin
                    rf_hash = 32'h1357_9bdf;
                    dm_hash = 32'h2468_ace0;
                    for (j = 0; j < 32; j = j + 1)
                        rf_hash = {rf_hash[30:0], rf_hash[31]} ^
                                  dut.U_RF.register[j] ^ j;
                    for (j = 0; j < 1024; j = j + 1)
                        dm_hash = {dm_hash[28:0], dm_hash[31:29]} ^
                                  dut.U_DM.memory.mem[j][31:0] ^ j;

                    $display("HAZARD_RESULT cycles=%0d retired=%0d stall_cycles=%0d stall_episodes=%0d branch_stall_cycles=%0d raw_load_use=%0d raw_branch_data=%0d raw_exmem_load_branch=%0d normal_load_use=%0d branch_idex_nonload=%0d branch_idex_load=%0d branch_exmem_load=%0d mixed_overlap=%0d redirect_suppressed=%0d redirect_flush=%0d forward_cycles=%0d forward_stall_overlap=%0d forward_operands=%0d exmem_forward=%0d memwb_forward=%0d wbhold_forward=%0d npc_exmem_forward=%0d npc_memwb_forward=%0d store_data_forward=%0d rf_hash=%08x dm_hash=%08x",
                             cycles, retired, stall_cycles,
                             stall_episodes, branch_stall_cycles,
                             raw_load_use_cycles,
                             raw_branch_data_cycles,
                             raw_exmem_load_branch_cycles,
                             normal_load_use_cycles,
                             branch_idex_nonload_cycles,
                             branch_idex_load_cycles,
                             branch_exmem_load_cycles,
                             mixed_overlap_cycles,
                             redirect_suppressed_hazard_cycles,
                             redirect_flush_cycles,
                             forward_cycles,
                             forward_and_stall_cycles,
                             forward_operand_events,
                             exmem_forward_operands,
                             memwb_forward_operands,
                             wbhold_forward_operands,
                             npc_exmem_forward_operands,
                             npc_memwb_forward_operands,
                             store_data_forward_operands,
                             rf_hash, dm_hash);
                    $finish;
                end
            end

            if (cycles >= max_cycles) begin
                $display("HAZARD_TIMEOUT cycles=%0d retired=%0d",
                         cycles, retired);
                $finish_and_return(1);
            end
        end
    end
endmodule
