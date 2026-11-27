# RISC-V Five-Stage Pipeline Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Convert the existing RTL to a five-stage RISC-V pipeline with backward-taken/forward-not-taken static branch prediction.

**Architecture:** Keep the top-level netlist shape intact and move pipeline state into existing submodules. Use ID-stage prediction because IM is synchronous, EX-stage resolution, EX/MEM and MEM/WB forwarding, and one-cycle load-use stalls.

**Tech Stack:** Verilog/SystemVerilog via `iverilog -g2012`, existing PowerShell regression runner.

---

### Task 1: Red Regression

**Files:**
- Modify: `tb/riscv_set10_fullmix_test.v`

- [ ] Add load-use, store-data forwarding, and backward loop checks to the existing fullmix test.
- [ ] Reduce the fullmix cycle budget enough that the current multicycle implementation fails.
- [ ] Run `powershell -ExecutionPolicy Bypass -File sim/run_all_riscv_tests.ps1` and confirm the fullmix regression fails before RTL changes.

### Task 2: Pipeline Control And Metadata

**Files:**
- Modify: `rtl/ControlUnit.v`
- Modify: `rtl/PC.v`
- Modify: `rtl/NPC.v`

- [ ] Replace the multicycle FSM with pipeline stage metadata in `ControlUnit.v`.
- [ ] Emit stage-aligned EX/MEM/WB controls, forwarding selects, load-use stall, and flush signals.
- [ ] Add PC stage outputs and redirect/hold behavior in `PC.v`.
- [ ] Add ID prediction and EX resolve next-PC computation in `NPC.v`.

### Task 3: Datapath Stage Alignment

**Files:**
- Modify: `rtl/Flopr.v`
- Modify: `rtl/RF.v`
- Modify: `rtl/MUX_2to1_A.v`
- Modify: `rtl/MUX_3to1_B.v`
- Modify: `rtl/MUX_3to1.v`
- Modify: `rtl/MUX_3to1_LMD.v`
- Modify: `rtl/DM.v`
- Modify: `rtl/IM.v`
- Modify: `rtl/riscv.v`

- [ ] Add enable/flush support to existing operand flops.
- [ ] Add RF WB read bypass.
- [ ] Add EX forwarding for ALU and store data paths.
- [ ] Add MEM/WB data alignment for ALU/load/link writeback.
- [ ] Add top-level wires and new port connections only.

### Task 4: Verification

**Files:**
- Run only.

- [ ] Run the targeted fullmix test until it passes.
- [ ] Run the full regression script.
- [ ] Inspect failures and fix using a failing-test-first loop.
