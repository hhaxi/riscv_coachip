# RISC-V Control Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Simplify the selected pipeline/control paths in `riscv.v` while preserving supported ISA behavior and adopting valid-gated payload storage.

**Architecture:** Keep the existing pipeline and hazard architecture. Remove only the user-selected redundant fields, use the registered 4-bit ALU operation directly, share one registered ALU result, and separate valid-state reset/propagation from payload updates.

**Tech Stack:** Verilog/SystemVerilog-2012, Icarus Verilog, PowerShell regression scripts.

---

### Task 1: Add structural regression coverage

**Files:**
- Create: `tb/riscv_refactor_structure_test.ps1`
- Test: `riscv.v`

- [ ] Add assertions for removed names, binary ALU control, one ALU result register, and valid-gated payload updates.
- [ ] Run the test against the current RTL and verify it fails for the requested missing refactor.

### Task 2: Refactor selected control and data paths

**Files:**
- Modify: `riscv.v`

- [ ] Remove `Dec_NPCOp` and `idex_NPCOp` without changing NPC behavior.
- [ ] Remove `exmem_store_data` and its unused pipeline path while retaining EX-stage store forwarding.
- [ ] Remove `ALUOp_BR` and use a harmless ALU default for branch pipeline entries.
- [ ] Remove the 9-bit `ALUCtrl` path and make ALU select directly from 4-bit `ALUOp`.
- [ ] Merge `ALU_result_dm_r` into `ALU_result_r`.
- [ ] Apply valid-only reset and valid-gated payload updates to Flopr, MEM/WB, and WBHold.

### Task 3: Verify behavior and structure

**Files:**
- Test: `tb/riscv_refactor_structure_test.ps1`
- Test: `tb/riscv_core_tb.v`
- Test: `stress_test/hazard_test/tb_riscv_hazard.v`
- Test: `stress_test/stress_test/tb_riscv_stress.v`
- Test: `tb/riscv_retire_scoreboard_tb.v`

- [ ] Run the structural test and require all checks to pass.
- [ ] Compile all testbenches with warnings enabled.
- [ ] Run core, hazard, and stress tests.
- [ ] Run all 20 random differential seeds.
- [ ] Review the final RTL diff for unintended signal removal.

