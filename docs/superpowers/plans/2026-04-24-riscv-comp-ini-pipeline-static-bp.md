# RISC-V Comp Ini Pipeline Static BP Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Convert `E:\riscv_comp_ini\riscv_comp` RTL from the original multi-cycle template into a five-stage pipeline with static branch prediction while keeping top-level wiring names and instance relationships intact.

**Architecture:** Keep [riscv.v](E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\riscv.v) structurally close to the template and push all new state into existing submodules. `IR` becomes IF/ID storage, `Flopr` instances carry ID/EX and EX/MEM sideband state, `DM` carries MEM/WB state, `ControlUnit` becomes the pipeline control plane, and `NPC` handles static prediction and redirect selection.

**Tech Stack:** Verilog, iverilog/vvp regression in `sim/run_all_riscv_tests.ps1`

---

### Task 1: Baseline and Regression Fence

**Files:**
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\sim\run_all_riscv_tests.ps1`
- Test: `E:\riscv_comp - 副本\work_riscv_comp_ini\sim\run_all_riscv_tests.ps1`

- [ ] **Step 1: Add a top-level structure guard**

Check `rtl/riscv.v` for forbidden `always` blocks before compiling tests.

- [ ] **Step 2: Run regression to capture the red baseline**

Run: `powershell -ExecutionPolicy Bypass -File 'E:\riscv_comp - 副本\work_riscv_comp_ini\sim\run_all_riscv_tests.ps1'`
Expected: baseline failures or original behavior snapshot before refactor.

### Task 2: Convert IF and Prediction Path

**Files:**
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\IR.v`
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\PC.v`
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\NPC.v`
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\riscv.v`
- Test: `E:\riscv_comp - 副本\work_riscv_comp_ini\tb\riscv_set06_beq_test.v`
- Test: `E:\riscv_comp - 副本\work_riscv_comp_ini\tb\riscv_set07_bne_test.v`
- Test: `E:\riscv_comp - 副本\work_riscv_comp_ini\tb\riscv_set08_jal_test.v`

- [ ] **Step 1: Make `IR` the IF/ID register**
- [ ] **Step 2: Extend `NPC` for static prediction and redirect**
- [ ] **Step 3: Extend `PC` only as a PC register with any extra metadata outputs required by the fixed top-level**
- [ ] **Step 4: Rewire top-level instances only by adding wires/ports, without adding glue logic**
- [ ] **Step 5: Run branch/jump focused tests**

### Task 3: Move Pipeline State into Existing Storage Modules

**Files:**
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\Flopr.v`
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\DM.v`
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\RF.v`
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\MUX_3to1.v`
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\MUX_3to1_LMD.v`
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\MUX_2to1_A.v`
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\MUX_3to1_B.v`
- Test: `E:\riscv_comp - 副本\work_riscv_comp_ini\tb\riscv_set01_logic_test.v`
- Test: `E:\riscv_comp - 副本\work_riscv_comp_ini\tb\riscv_set02_shift_test.v`
- Test: `E:\riscv_comp - 副本\work_riscv_comp_ini\tb\riscv_set03_immediate_test.v`
- Test: `E:\riscv_comp - 副本\work_riscv_comp_ini\tb\riscv_set04_mem_pos_test.v`
- Test: `E:\riscv_comp - 副本\work_riscv_comp_ini\tb\riscv_set05_mem_neg_test.v`

- [ ] **Step 1: Extend `Flopr` so the existing `U_A`, `U_B`, and `U_ALUOut` instances can carry ID/EX and EX/MEM sideband state**
- [ ] **Step 2: Extend `DM` so it captures MEM/WB state**
- [ ] **Step 3: Extend `RF` and the data muxes so fixed top-level signals `RD1/RD2/WR/WD/PCA4` acquire pipeline-stage semantics without renaming**
- [ ] **Step 4: Run ALU and memory regression tests**

### Task 4: Replace Multi-cycle FSM with Pipeline Control Plane

**Files:**
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\ControlUnit.v`
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\rtl\riscv.v`
- Test: `E:\riscv_comp - 副本\work_riscv_comp_ini\tb\riscv_instr_test.v`
- Test: `E:\riscv_comp - 副本\work_riscv_comp_ini\tb\riscv_set09_loop_test.v`
- Test: `E:\riscv_comp - 副本\work_riscv_comp_ini\tb\riscv_set10_fullmix_test.v`

- [ ] **Step 1: Replace FSM sequencing with combinational decode plus stage-valid control**
- [ ] **Step 2: Add load-use stall and load-to-control extra stall behavior inside the submodule control path**
- [ ] **Step 3: Add branch/jump flush behavior without adding top-level always blocks**
- [ ] **Step 4: Run mixed pipeline tests**

### Task 5: Finish Verification and Sync Back

**Files:**
- Modify: `E:\riscv_comp - 副本\work_riscv_comp_ini\sim\run_all_riscv_tests.ps1`
- Sync to: `E:\riscv_comp_ini\riscv_comp\rtl\*.v`
- Test: `E:\riscv_comp - 副本\work_riscv_comp_ini\sim\run_all_riscv_tests.ps1`

- [ ] **Step 1: Run the full regression suite in the working copy**

Run: `powershell -ExecutionPolicy Bypass -File 'E:\riscv_comp - 副本\work_riscv_comp_ini\sim\run_all_riscv_tests.ps1'`
Expected: `ALL RISC-V TESTS PASSED`

- [ ] **Step 2: Re-run targeted branch/jump tests to confirm prediction and hazard handling**

- [ ] **Step 3: Sync the updated RTL from the working copy back to `E:\riscv_comp_ini\riscv_comp`**

- [ ] **Step 4: Run the full regression suite in `E:\riscv_comp_ini\riscv_comp`**

