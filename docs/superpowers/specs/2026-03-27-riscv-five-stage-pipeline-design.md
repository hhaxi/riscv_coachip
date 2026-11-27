# RISC-V Five-Stage Pipeline Refactor Design

**Date:** 2026-03-27

## Goal

Refactor the current CPU implementation in [riscv.v](/E:/riscv_comp/rtl/riscv.v) from its current multi-cycle organization into a five-stage pipeline while preserving:

- all top-level external ports
- existing system-facing naming conventions
- direct access to key internal instances used by tests, especially `U_IM`, `U_DM`, `U_RF`, `U_ALU`, `U_PC`, and `U_ControlUnit`
- functional behavior as observed through final register state, data memory state, and top-level visible behavior

The refactor may change internal cycle-by-cycle timing. Testbenches may be updated to wait for different cycle counts as long as the final architectural results remain unchanged.

## Non-Goals

- Adding new ISA features beyond the currently supported instruction subset
- Changing the top-level module name, port names, or existing memory/register instance names used by tests
- Requiring tools other than `iverilog` and `vvp`

## Current Baseline

The current implementation uses a centralized control FSM in [ControlUnit.v](/E:/riscv_comp/rtl/ControlUnit.v) and staged data holding in [Flopr.v](/E:/riscv_comp/rtl/Flopr.v). Instruction fetch, decode, execute, memory, and write-back behavior are serialized across multiple cycles.

Key observable behaviors that must remain architecturally unchanged:

- register file semantics in [RF.v](/E:/riscv_comp/rtl/RF.v), including `x0 == 0`
- instruction memory direct loading through `dut.U_IM.memory[...]`
- data memory direct observation through `dut.U_DM.memory[...]`
- register observation through `dut.U_RF.register[...]`
- supported behavior for the existing R, I, load/store, branch, and jump instructions already covered by the current tests

## Target Architecture

The refactored core will use a standard five-stage pipeline:

1. **IF**: fetch instruction and compute `PC + 4`
2. **ID**: decode instruction, read register file, generate immediates, create control bundle
3. **EX**: perform ALU operations, evaluate branches, compute jump targets, resolve forwarding
4. **MEM**: access data memory for loads and stores
5. **WB**: write results back to the register file

The design will use a predict-not-taken control flow policy. Branches and jumps are resolved in `EX`. When a branch or jump redirects control flow, younger instructions already in `IF` or `ID` are flushed.

## Stage Responsibilities

### IF Stage

Responsibilities:

- hold and update the program counter
- read [IM.v](/E:/riscv_comp/rtl/IM.v)
- generate `pc_if` and `pc4_if`
- accept `stall` and redirect requests from hazard/control logic

Outputs captured by `IF/ID`:

- `pc_if`
- `pc4_if`
- `instr_if`
- `valid_if`

### ID Stage

Responsibilities:

- decode opcode/funct fields
- read [RF.v](/E:/riscv_comp/rtl/RF.v)
- generate immediate and offset forms
- generate static control signals for downstream stages
- detect register identifiers needed for hazard analysis

Outputs captured by `ID/EX`:

- `pc_id`, `pc4_id`
- `instr_id`
- `rs1_id`, `rs2_id`, `rd_id`
- `rd1_id`, `rd2_id`
- `imm_id`, `offset12_id`, `offset20_id`
- decoded control bundle
- `valid_id`

### EX Stage

Responsibilities:

- select ALU operands, including forwarding paths
- perform ALU operations using [alu.v](/E:/riscv_comp/rtl/alu.v)
- evaluate branch conditions
- compute branch/jump targets
- produce store data after forwarding
- determine redirect and flush decisions

Outputs captured by `EX/MEM`:

- `alu_result_ex`
- `store_data_ex`
- `rd_ex`
- memory control bundle
- write-back control bundle
- `pc4_ex`
- `valid_ex`

### MEM Stage

Responsibilities:

- perform reads and writes using [DM.v](/E:/riscv_comp/rtl/DM.v)
- preserve ALU results for non-memory write-back paths

Outputs captured by `MEM/WB`:

- `mem_data_mem`
- `alu_result_mem`
- `pc4_mem`
- `rd_mem`
- write-back control bundle
- `valid_mem`

### WB Stage

Responsibilities:

- select final write-back source
- write back to [RF.v](/E:/riscv_comp/rtl/RF.v)

Supported write-back sources:

- ALU result
- memory load result
- `PC + 4` for `jal`/`jalr`

## Pipeline Register Strategy

The following internal modules will be added to keep boundaries explicit and testable:

- `IF_ID.v`
- `ID_EX.v`
- `EX_MEM.v`
- `MEM_WB.v`

Each pipeline register will store:

- stage payload
- control bundle
- `valid` bit

Each pipeline register must support reset clearing. `IF/ID` and `ID/EX` must additionally support flush behavior. `IF/ID` and the PC path must support stall behavior.

## Control Strategy

[ControlUnit.v](/E:/riscv_comp/rtl/ControlUnit.v) will be refactored from a multi-cycle FSM into a decode-oriented control generator.

It will no longer be responsible for sequencing states like `FETCH`, `DECODE`, `EXECUTE`, `MEMORY`, `WRITEBACK`, `BRANCH`, and `JUMP`.

Instead, it will generate per-instruction control fields such as:

- `RegWrite`
- `MemRead`
- `MemWrite`
- `Branch`
- `Jump`
- `JumpReg`
- `ALUSrc`
- `ALUOp`
- `WBSel`
- any branch subtype indicators needed for `beq` and `bne`

These control fields move forward with the instruction through the pipeline.

## Hazard Handling

Two dedicated internal modules will be added:

- `HazardUnit.v`
- `ForwardUnit.v`

### Forwarding Rules

Forwarding will be supported from:

- `EX/MEM` to `EX`
- `MEM/WB` to `EX`

Forwarding applies to:

- ALU source operand A
- ALU source operand B
- store data for `sw`

### Stall Rule

The required mandatory stall case is the classic load-use hazard:

- if an instruction in `ID` needs a register that is being loaded by the instruction currently in `EX`, then:
  - hold PC
  - hold `IF/ID`
  - inject a bubble into `ID/EX`

### Flush Rule

When `EX` resolves a taken branch or jump:

- redirect PC to the computed target
- clear `IF/ID`
- clear `ID/EX`

This preserves correct architectural behavior under a predict-not-taken fetch policy.

## Data Flow Rules

The following architectural rules must remain unchanged:

- `x0` always reads as zero and ignores writes
- `lw` writes back memory data
- `sw` writes memory only and does not write the register file
- `jal` and `jalr` write `PC + 4`
- `beq` and `bne` update control flow but do not write general-purpose registers
- R-type and supported I-type instructions write ALU results

Data source selection in `WB`:

- `WBSel_FromALU`
- `WBSel_FromMEM`
- `WBSel_FromPC`

The implementation may reuse or adapt the existing write-back selector in [MUX_3to1_LMD.v](/E:/riscv_comp/rtl/MUX_3to1_LMD.v), but the architectural choices above must remain intact.

## Compatibility Constraints

### External Interface Compatibility

The top-level module [riscv.v](/E:/riscv_comp/rtl/riscv.v) must keep the same external ports:

- `clk`
- `rst`

No top-level port rename is allowed.

### Naming Compatibility

The following internal instance names must remain directly accessible to existing tests:

- `U_IM`
- `U_DM`
- `U_RF`
- `U_ALU`
- `U_PC`
- `U_ControlUnit`

Additionally, it is desirable to preserve or remap the following legacy top-level observability signals where practical:

- `out_ins`
- `RD1`
- `RD2`
- `RD1_r`
- `RD2_r`
- `A`
- `B`
- `ALU_result`
- `ALU_result_r`
- `DR_out`
- `WD`
- `WR`

These names may become compatibility mirrors of pipeline-stage values rather than preserving their former multi-cycle timing meanings.

### Test Compatibility

Existing tests may continue to directly initialize and inspect:

- `dut.U_IM.memory[...]`
- `dut.U_DM.memory[...]`
- `dut.U_RF.register[...]`

Testbenches are allowed to change their cycle budgets and waiting patterns to account for pipeline timing.

## File-Level Refactor Plan

### Files to Modify

- [riscv.v](/E:/riscv_comp/rtl/riscv.v)
- [ControlUnit.v](/E:/riscv_comp/rtl/ControlUnit.v)
- [alu.v](/E:/riscv_comp/rtl/alu.v) if minor pipeline-friendly cleanup is required
- [PC.v](/E:/riscv_comp/rtl/PC.v) only if keeping its current interface while adding stall-friendly behavior is cleaner than handling all gating in the top-level
- testbenches under [tb](/E:/riscv_comp/tb)
- regression driver [run_all_riscv_tests.ps1](/E:/riscv_comp/sim/run_all_riscv_tests.ps1) if new test cases are added

### Files to Add

- `rtl/IF_ID.v`
- `rtl/ID_EX.v`
- `rtl/EX_MEM.v`
- `rtl/MEM_WB.v`
- `rtl/HazardUnit.v`
- `rtl/ForwardUnit.v`

## Verification Strategy

Verification will be done with `iverilog` and `vvp` only.

### Existing Regression Preservation

The following regressions must be kept and updated as needed for pipeline timing:

- [tb/riscv_instr_test.v](/E:/riscv_comp/tb/riscv_instr_test.v)
- [tb/riscv_codehex_test.v](/E:/riscv_comp/tb/riscv_codehex_test.v)
- the current set-based regressions in [tb](/E:/riscv_comp/tb)

### New Pipeline-Focused Tests

Add or adapt coverage for:

- ALU result forwarding
- write-back forwarding
- store-data forwarding
- load-use stall
- branch taken flush
- branch not-taken no-flush behavior
- jump redirect flush

### Performance Check

The refactored pipeline must not perform worse than the current baseline on equivalent instruction streams. The practical success criterion is:

- the same benchmark or regression program completes in no more cycles than the current design, and ideally in fewer cycles once the pipeline fills

The final signoff should include at least one explicit before/after cycle comparison using the same instruction sequence.

## Implementation Order

1. Introduce pipeline register modules and wire a minimal IF/ID/EX/MEM/WB backbone
2. Refactor control generation from FSM-style sequencing to decode bundles
3. Bring up simple ALU instructions without hazard handling
4. Add memory stage support for `lw` and `sw`
5. Add branch and jump redirect handling
6. Add forwarding support
7. Add load-use stall support
8. Update and expand regression tests
9. Run full `iverilog` and `vvp` regression suite
10. Compare cycle counts against the previous implementation

## Acceptance Criteria

The refactor is complete when all of the following are true:

- top-level ports are unchanged
- direct test access to `U_IM`, `U_DM`, and `U_RF` still works
- existing instruction behavior remains architecturally identical
- all updated regressions pass under `iverilog` and `vvp`
- pipeline hazard cases are covered by dedicated tests
- measured completion cycles are not worse than the current implementation
