# AX7020 Pure PL CPU Bring-Up Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring the existing RISC-V CPU onto the AX7020 FPGA in a pure PL Vivado project without modifying the current CPU RTL files.

**Architecture:** Keep the verified CPU as the core under test. Add FPGA-only wrappers in this directory for SRAM compatibility, board-level clock/reset, simple LED/key bring-up, and later MMIO/HDMI tile output.

**Tech Stack:** Verilog/SystemVerilog, Vivado, XDC, AX7020 `xc7z020clg400-2`.

---

### Task 1: Scaffold And Build Skeleton

**Files:**
- Create: `fpga_ax7020_pl/rtl/fpga_top.v`
- Create: `fpga_ax7020_pl/rtl/fpga_sram_compat.v`
- Create: `fpga_ax7020_pl/constraints/ax7020_pl.xdc`
- Create: `fpga_ax7020_pl/scripts/create_vivado_project.tcl`
- Test: `fpga_ax7020_pl/scripts/check_scaffold.py`

- [x] Write a static scaffold check.
- [x] Run it and verify it fails because required files are missing.
- [x] Add the minimal FPGA scaffold.
- [x] Run the static scaffold check and verify it passes.
- [x] Compile the top with Icarus where possible.

### Task 2: CPU-Visible LED/KEY MMIO

**Files:**
- Create: `fpga_ax7020_pl/rtl/mmio_regs.v`
- Modify: an FPGA-local CPU integration file, not `../riscv.v`
- Test: a small simulation testbench for LED/KEY MMIO writes and reads.

- [x] Decide to create `riscv_fpga.v` as a local generated derivative.
- [x] Add address decode for LED, KEY, timer, and LFSR.
- [x] Write a short RISC-V assembly LED test.
- [x] Run a focused MMIO simulation.
- [x] Bring up key-to-LED hardware interaction on AX7020.
- [x] Add a timer-paced LFSR LED self-test program.

### Task 3: HDMI Output Bring-Up

**Files:**
- Create: `fpga_ax7020_pl/rtl/video_clock_gen.v`
- Create: `fpga_ax7020_pl/rtl/video_timing.v`
- Create: `fpga_ax7020_pl/rtl/color_bar.v`
- Create: `fpga_ax7020_pl/rtl/tmds_encoder.v`
- Create: `fpga_ax7020_pl/rtl/tmds_serializer.v`
- Test: Verilator/Icarus timing smoke test for sync counters, color bars, and TMDS control symbols.

- [x] Generate a 640x480 timing path from the 50 MHz source clock.
- [x] Output a fixed color-bar grid before connecting CPU writes.
- [x] Confirm HDMI color bars on hardware.
- [x] Add CPU-visible display MMIO for a single movable square.
- [x] Slow key repeat with a software delay loop.
- [x] Latch CPU-written display coordinates at HDMI frame start.
- [x] Confirm key-controlled HDMI square movement on hardware.
- [x] Add a tile RAM with CPU write port and video read port.
- [x] Connect the tile RAM to CPU MMIO.
- [x] Confirm CPU-written tile pattern on hardware.

### Task 4: Snake Program

**Files:**
- Create: `fpga_ax7020_pl/sw/snake.S`
- Create: `fpga_ax7020_pl/sw/build_snake_hex.py`
- Test: run the generated program in the existing retire scoreboard after MMIO modeling is added.

- [x] Implement direction polling from KEY MMIO.
- [x] Implement minimal snake body registers, food position, and collision reset.
- [x] Write tile updates through display MMIO.
- [x] Tune snake to 40x30 tiles, slower movement, and ignored reverse-direction input.
- [x] Add repeated key polling during movement delay, one-tile red food, and 12x16 aspect-compensated tiles.
- [x] Add white border, head-only food eating, snake growth, LFSR-seeded food placement that avoids the active snake, and a yellow tile score bar.
- [ ] Run on hardware and debug with ILA if needed.
