# NEMU Verilator Lockstep Difftest

This directory contains a real-time lockstep difftest flow:

1. Verilator builds the RTL top module `riscv`.
2. The C++ harness loads the same hex program into RTL IM and NEMU memory.
3. Every time RTL reaches a commit point, the harness calls `difftest_exec(1)`.
4. The harness compares normalized PC and writeback data immediately.

This flow is independent from the offline Spike trace flow.

## Requirements

- Linux or WSL
- Verilator
- A NEMU RISC-V32 shared object that exports:
  - `difftest_memcpy`
  - `difftest_regcpy`
  - `difftest_exec`
  - optional `difftest_init`

Typical NEMU build command:

```sh
make ISA=riscv32 SHARE=1
```

The resulting shared object is often named something like:

```text
build/riscv32-nemu-interpreter-so
```

## Run

From the repository root:

```sh
NEMU_SO=/path/to/riscv32-nemu-interpreter-so \
  bash tools/difftest_nemu/run_nemu_difftest.sh
```

## Run the organized test suite

The report-oriented test programs are under:

```text
tools/difftest_nemu/programs/
```

Run all NEMU-compatible tests from WSL/Linux:

```sh
cd /mnt/e/riscv_comp_ini/riscv_comp
NEMU_SO=/home/hhx/riscv_tools/nemu/build/riscv32-nemu-interpreter-so \
  bash tools/difftest_nemu/run_suite.sh
```

Or pass the NEMU shared object as the first argument:

```sh
bash tools/difftest_nemu/run_suite.sh /home/hhx/riscv_tools/nemu/build/riscv32-nemu-interpreter-so
```

The suite writes logs and a CSV summary to:

```text
tools/difftest_nemu/results/<timestamp>/
```

Use `summary.csv` and the per-test `.log` files as the raw results for the
simulation report.

Run a single test:

```sh
bash tools/difftest_nemu/run_nemu_difftest.sh \
  /home/hhx/riscv_tools/nemu/build/riscv32-nemu-interpreter-so \
  tools/difftest_nemu/programs/n04_load_branch.hex \
  320 \
  0
```

## Install NEMU in WSL

If NEMU is not installed yet, run this from WSL:

```sh
cd /mnt/e/riscv_comp_ini/riscv_comp
bash tools/difftest_nemu/install_nemu_wsl.sh
```

The script installs Ubuntu build dependencies, clones
`https://github.com/NJU-ProjectN/nemu.git`, configures a riscv32 interpreter
build, and builds the shared object with `make SHARE=1`.

The public NJU NEMU tree is often a teaching skeleton, so its RISC-V decoder may
not contain every instruction used by this CPU. The install script therefore
also patches `src/isa/riscv32/inst.c` with the 16-instruction RTL subset:
`add`, `sub`, `and`, `or`, `xor`, `sll`, `srl`, `sra`, `addi`, `ori`, `lw`,
`sw`, `beq`, `bne`, `jal`, and `jalr`.

When this repository is under `/mnt/e` or another Windows-mounted drive, the
script clones NEMU into `${HOME}/riscv_tools/nemu` by default. This avoids Git
`chmod`/`core.filemode` failures on Windows drives. Override with `NEMU_DIR=...`
if needed.

If the cloned NEMU has no ready-made `riscv32*_defconfig`, the script creates a
small fallback `configs/riscv32-nemu-interpreter-so_defconfig` for a riscv32
interpreter shared-object build.

At the end it prints the exact `NEMU_SO=... bash tools/difftest_nemu/run_nemu_difftest.sh`
command to run.

Or through the Makefile:

```sh
make -f tools/difftest_nemu/Makefile run NEMU_SO=/path/to/riscv32-nemu-interpreter-so
```

Default program:

```text
hex/spike_compatible.hex
```

This program is also NEMU-compatible. It avoids low-address data accesses by
using a `jal` link value as the load/store base. In RTL that base is a low PC
value; in NEMU it is `0x80000000 + pc`, so unified-memory accesses are legal.

## Why `--public-flat-rw`

This is scheme A: the RTL is not modified. The harness asks Verilator to expose
internal state and directly accesses signals such as:

- `memwb_valid`
- `memwb_PCA4`
- `RFWrite`
- `WR`
- `WD`
- `U_IM.memory`
- `U_DM.memory`
- `U_RF.register`

If Verilator changes an internal C++ name, inspect `sim/nemu_obj/Vriscv___024root.h`
and adjust `sim_main.cpp`.

## Address Normalization

RTL PC starts at `0x0`. NEMU memory and PC start at `0x80000000`.

The harness subtracts `REF_PC_BASE` from NEMU PC before comparison. For
writeback values that look like mapped program addresses, it also subtracts the
corresponding base. This covers `jal`/`jalr` link values and load-dependent
indirect jump targets stored in memory. Plain data values are left unchanged.

## Arguments

```sh
bash tools/difftest_nemu/run_nemu_difftest.sh <nemu-so> <program-hex> <cycles> <max-commits>
```

Environment overrides:

- `NEMU_SO`: path to the NEMU shared object
- `PAD_WORDS`: NOP padding words loaded into both models, default `4096`
- `RTL_PC_BASE`: default `0x0`
- `REF_PC_BASE`: default `0x80000000`
- `OBJ_DIR`: default `sim/nemu_obj`
