# RISC-V Control and Pipeline Refactor Design

## Scope

Modify the root `riscv.v`. Use `riscv (2).v` only as a reference.

The refactor will:

- remove only `Dec_NPCOp`, `idex_NPCOp`, `exmem_store_data`, and `ALUOp_BR` from the previously identified redundant control/data signals;
- replace the 9-bit one-hot `ALUCtrl` path with the existing 4-bit `ALUOp` path;
- merge `ALU_result_dm_r` into `ALU_result_r`;
- adopt valid-only reset and valid-gated payload updates from `riscv (2).v` for pipeline registers, MEM/WB, and WBHold;
- inspect other duplicate registers, but merge only registers that are provably equivalent and do not expand the requested cleanup scope.

## Behavioral invariants

- Supported instruction behavior must remain unchanged.
- Pipeline flush and stall priority must remain unchanged.
- Register-file writes, SRAM writes, forwarding, and redirects must remain gated by valid state.
- Store data must continue to use EX-stage forwarding even after `exmem_store_data` is removed.
- Load data and ALU writeback timing must remain unchanged.

## Verification

- A structural regression test will enforce removal of the named signals and one-hot path and presence of valid-gated payload updates.
- Existing core, hazard, stress, and 20-seed retire-scoreboard random differential tests will be rerun.
- The known early-sampling failure in `riscv_core_tb` will be reported separately from functional regressions.

