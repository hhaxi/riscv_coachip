# RISC-V Five-Stage Pipeline Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor the current multi-cycle CPU into a five-stage pipeline while preserving top-level ports, key internal names, and architectural behavior.

**Architecture:** Keep [riscv.v](/E:/riscv_comp/rtl/riscv.v) as the top-level integration point, preserve `U_IM/U_DM/U_RF/U_ALU/U_PC/U_ControlUnit`, replace FSM-style control with decode bundles, and add explicit pipeline-register plus hazard/forwarding modules. Verification stays on `iverilog` and `vvp` only.

**Tech Stack:** Verilog, Icarus Verilog (`iverilog`), `vvp`, PowerShell regression scripts

---

### Task 1: Add Failing Pipeline-Oriented Tests

**Files:**
- Create: `E:\riscv_comp\tb\riscv_pipeline_forwarding_test.v`
- Create: `E:\riscv_comp\tb\riscv_pipeline_load_use_test.v`
- Modify: `E:\riscv_comp\sim\run_all_riscv_tests.ps1`
- Test: `E:\riscv_comp\tb\riscv_pipeline_forwarding_test.v`
- Test: `E:\riscv_comp\tb\riscv_pipeline_load_use_test.v`

- [ ] **Step 1: Write a failing forwarding throughput test**
- [ ] **Step 2: Run only the forwarding test and verify it fails under the current multi-cycle core**
Run: `iverilog -g2012 -I rtl -I rtl/includes -I tb -o sim/riscv_pipeline_forwarding_test.vvp rtl/*.v tb/riscv_pipeline_forwarding_test.v`
Run: `vvp .\sim\riscv_pipeline_forwarding_test.vvp`
Expected: failure due to incorrect cycle budget or missing forwarding behavior

- [ ] **Step 3: Write a failing load-use hazard test**
- [ ] **Step 4: Run only the load-use test and verify it fails under the current multi-cycle core**
Run: `iverilog -g2012 -I rtl -I rtl/includes -I tb -o sim/riscv_pipeline_load_use_test.vvp rtl/*.v tb/riscv_pipeline_load_use_test.v`
Run: `vvp .\sim\riscv_pipeline_load_use_test.vvp`
Expected: failure due to missing one-cycle stall/forwarded pipeline behavior

- [ ] **Step 5: Register the new tests in the regression script**

### Task 2: Add Pipeline Infrastructure Modules

**Files:**
- Create: `E:\riscv_comp\rtl\IF_ID.v`
- Create: `E:\riscv_comp\rtl\ID_EX.v`
- Create: `E:\riscv_comp\rtl\EX_MEM.v`
- Create: `E:\riscv_comp\rtl\MEM_WB.v`
- Create: `E:\riscv_comp\rtl\HazardUnit.v`
- Create: `E:\riscv_comp\rtl\ForwardUnit.v`

- [ ] **Step 1: Add `IF_ID` with reset, stall, and flush support**
- [ ] **Step 2: Add `ID_EX` with reset and bubble injection support**
- [ ] **Step 3: Add `EX_MEM` and `MEM_WB` with valid-bit transport**
- [ ] **Step 4: Add `HazardUnit` for load-use stall and control flush generation**
- [ ] **Step 5: Add `ForwardUnit` for EX/MEM and MEM/WB forwarding decisions**
- [ ] **Step 6: Compile the RTL after adding the new modules**
Run: `iverilog -g2012 -I rtl -I rtl/includes -I tb -o sim/pipeline_infra_sanity.vvp rtl/*.v tb/riscv_instr_test.v`
Expected: compile may still fail because top-level rewiring is not done yet; syntax errors in new modules must be resolved

### Task 3: Refactor Decode and ALU Control for Pipelining

**Files:**
- Modify: `E:\riscv_comp\rtl\ControlUnit.v`
- Modify: `E:\riscv_comp\rtl\alu.v`

- [ ] **Step 1: Replace the FSM in `ControlUnit.v` with decode-oriented per-instruction control bundles**
- [ ] **Step 2: Preserve existing module name `U_ControlUnit` and stable signal naming where practical**
- [ ] **Step 3: Keep ALU operations compatible with the existing ISA subset and branch compare semantics**
- [ ] **Step 4: Compile a decode/ALU sanity build**
Run: `iverilog -g2012 -I rtl -I rtl/includes -I tb -o sim/pipeline_decode_sanity.vvp rtl/*.v tb/riscv_instr_test.v`
Expected: compile may still fail until top-level `riscv.v` is rewired, but `ControlUnit.v` and `alu.v` syntax must be clean

### Task 4: Rewire `riscv.v` into a Five-Stage Pipeline

**Files:**
- Modify: `E:\riscv_comp\rtl\riscv.v`
- Modify: `E:\riscv_comp\rtl\PC.v` only if needed to keep the PC interface stable while supporting stall/redirection
- Modify: `E:\riscv_comp\rtl\IR.v` only if needed to preserve compatibility mirrors

- [ ] **Step 1: Rebuild IF stage around `PC`, `IM`, and `IF_ID`**
- [ ] **Step 2: Rebuild ID stage around `RF`, immediate generation, and `ControlUnit` decode outputs**
- [ ] **Step 3: Rebuild EX stage around forwarding, branch/jump resolution, and `ALU`**
- [ ] **Step 4: Rebuild MEM stage around `DM`**
- [ ] **Step 5: Rebuild WB stage around the final write-back mux**
- [ ] **Step 6: Preserve `U_IM`, `U_DM`, `U_RF`, `U_ALU`, `U_PC`, and `U_ControlUnit` instance names**
- [ ] **Step 7: Preserve or remap legacy observability signals like `out_ins`, `RD1`, `RD2`, `A`, `B`, `ALU_result`, `ALU_result_r`, `DR_out`, `WD`, and `WR`**
- [ ] **Step 8: Compile the first end-to-end pipeline build**
Run: `iverilog -g2012 -I rtl -I rtl/includes -I tb -o sim/pipeline_end_to_end.vvp rtl/*.v tb/riscv_instr_test.v`
Expected: compile succeeds

### Task 5: Bring Up Core Functionality Incrementally

**Files:**
- Modify: `E:\riscv_comp\rtl\riscv.v`
- Modify: `E:\riscv_comp\rtl\ControlUnit.v`
- Modify: `E:\riscv_comp\rtl\alu.v`

- [ ] **Step 1: Run the forwarding test and implement the minimum logic to make it pass**
- [ ] **Step 2: Re-run the forwarding test and confirm green**
- [ ] **Step 3: Run the load-use test and implement the minimum logic to make it pass**
- [ ] **Step 4: Re-run the load-use test and confirm green**
- [ ] **Step 5: Run `tb/riscv_instr_test.v` and fix regressions until it passes**
- [ ] **Step 6: Run `tb/riscv_codehex_test.v` and fix regressions until it passes**

### Task 6: Update Existing Regressions for Pipeline Timing

**Files:**
- Modify: `E:\riscv_comp\tb\riscv_instr_test.v`
- Modify: `E:\riscv_comp\tb\riscv_codehex_test.v`
- Modify: `E:\riscv_comp\tb\riscv_set01_logic_test.v`
- Modify: `E:\riscv_comp\tb\riscv_set02_shift_test.v`
- Modify: `E:\riscv_comp\tb\riscv_set03_immediate_test.v`
- Modify: `E:\riscv_comp\tb\riscv_set04_mem_pos_test.v`
- Modify: `E:\riscv_comp\tb\riscv_set05_mem_neg_test.v`
- Modify: `E:\riscv_comp\tb\riscv_set06_beq_test.v`
- Modify: `E:\riscv_comp\tb\riscv_set07_bne_test.v`
- Modify: `E:\riscv_comp\tb\riscv_set08_jal_test.v`
- Modify: `E:\riscv_comp\tb\riscv_set09_loop_test.v`
- Modify: `E:\riscv_comp\tb\riscv_set10_fullmix_test.v`

- [ ] **Step 1: Replace multi-cycle-biased wait counts with pipeline-safe budgets where necessary**
- [ ] **Step 2: Preserve the architectural assertions on final register and memory state**
- [ ] **Step 3: Re-run each modified test individually after changes**

### Task 7: Run Full Verification and Compare Performance

**Files:**
- Modify: `E:\riscv_comp\sim\run_all_riscv_tests.ps1` if new tests remain to be included

- [ ] **Step 1: Run the full regression suite**
Run: `powershell -ExecutionPolicy Bypass -File sim/run_all_riscv_tests.ps1`
Expected: all tests pass

- [ ] **Step 2: Record at least one before/after cycle comparison using the same instruction sequence**
- [ ] **Step 3: Verify that the five-stage pipeline is not slower than the current implementation**
- [ ] **Step 4: Summarize changed files, compatibility guarantees, and any residual risks**
