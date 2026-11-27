# RISC-V Five-Stage Pipeline Design

## Goal

Convert the existing single-top RISC-V RTL into a five-stage pipeline with static branch prediction while preserving existing top-level connections and avoiding new RTL files or modules.

## Constraints

- Do not add RTL modules or `.v` files.
- Keep existing top-level connections intact, such as `.rs(RD1)` and `.Addr(ALU_result_r[11:2])`.
- Top-level edits are limited to wire declarations and added port connections.
- Put pipeline state, hazard handling, forwarding, and semantic changes inside existing submodules.
- IM and DM are synchronous SRAM-backed paths with about 3.3 ns delay, so SRAM output paths must stay short for 200 MHz.

## Architecture

The pipeline stages are IF, ID, EX, MEM, and WB. IF issues the synchronous IM request. ID receives the previous cycle's instruction, decodes it, reads RF, and performs static branch prediction. EX runs ALU work and branch/JALR resolution. MEM accesses DM. WB writes the register file.

Static conditional branch prediction is backward-taken and forward-not-taken. Because IM is synchronous, prediction happens in ID after the instruction is available. A predicted-taken branch or JAL redirects PC and flushes the in-flight sequential fetch. EX resolves real branch direction and JALR targets; wrong-path ID/IF work is flushed.

## Timing

The design avoids long paths after IM/DM SRAM outputs:

- IM output feeds only ID decode, light immediate handling, and prediction selection.
- DM output feeds WB selection/RF writeback and WB forwarding only.
- Load-use hazards stall one cycle. The dependent instruction then forwards from WB.
- Store data is forwarded in EX, captured for MEM, and written by DM during the MEM cycle.

## Module Responsibilities

- `riscv.v`: add wires and new port connections only.
- `ControlUnit.v`: replace multicycle FSM behavior with pipeline control, hazard detection, stage metadata, forwarding select, load-use stall, and flush control.
- `PC.v`: keep `PC` as IF request PC, add aligned PC stage outputs, and update PC with reset, hold, redirect, or sequential behavior.
- `IM.v`: keep synchronous read, add hold/flush handling through existing sequential logic.
- `RF.v`: add same-cycle WB read bypass.
- `MUX_2to1_A.v` and `MUX_3to1_B.v`: add EX forwarding selection.
- `Flopr.v`: add enable/flush behavior and optional second-stage output for ALU MEM/WB data.
- `DM.v`: capture store data and ALU result across MEM/WB, preserving standalone SRAM-hook behavior when new ports are unused.
- `NPC.v`: compute predicted and resolved next PC using stage-aligned metadata.
- `MUX_3to1.v` and `MUX_3to1_LMD.v`: use pipelined writeback destination/data while keeping existing top-level inputs.

## Verification

Update an existing regression to expose pipeline throughput, load-use, store-data forwarding, and backward branch behavior without adding new testbench modules. Run the full PowerShell regression script after implementation.
