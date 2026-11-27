# ControlUnit Reset Synchronizer Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move the two-flop asynchronous-assert/synchronous-release reset logic from `riscv` into `ControlUnit` without deleting existing ports.

**Architecture:** The top-level keeps only a `rst_sync` wire and connects raw `rst` to `ControlUnit`. `ControlUnit` adds a `rst_sync` output and owns the two-bit reset pipeline; all existing reset consumers keep receiving the synchronized reset.

**Tech Stack:** Verilog-2001/SystemVerilog-2012, Icarus Verilog, PowerShell structural tests.

---

### Task 1: Add failing structural and reset behavior tests

**Files:**
- Modify: `tb/riscv_refactor_structure_test.ps1`
- Create: `tb/controlunit_reset_sync_tb.v`

- [ ] Extend the structure test to require no `always` block in top-level `riscv`, require a `ControlUnit.rst_sync` output, and locate the reset pipeline inside `ControlUnit`.
- [ ] Add a testbench that checks immediate assertion and release after two rising clock edges.
- [ ] Run both tests and confirm failure because the synchronizer is still in the top-level.

### Task 2: Move the synchronizer into ControlUnit

**Files:**
- Modify: `riscv.v`

- [ ] Remove top-level `rst_sr` and its sequential block.
- [ ] Connect top-level raw `rst` to `ControlUnit.rst` and connect the new `ControlUnit.rst_sync` output to the existing top-level wire.
- [ ] Add the two-bit reset pipeline and `rst_sync` output inside `ControlUnit`.
- [ ] Use `rst_sync` for existing `ControlUnit` sequential-state reset while preserving every existing port.

### Task 3: Verify behavior and regressions

**Files:**
- Test: `tb/riscv_refactor_structure_test.ps1`
- Test: `tb/controlunit_reset_sync_tb.v`
- Test: `tb/run_randdiff.py`

- [ ] Run the structural test and reset test; require PASS.
- [ ] Compile the CPU testbench with the updated monolithic RTL.
- [ ] Run the existing random differential regression and report the exact seed/pass count.
- [ ] Inspect the final diff for unintended interface or reset changes.
