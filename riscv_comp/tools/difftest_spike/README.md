# Spike difftest

This is a second difftest flow that compares RTL commit trace against a mature
RISC-V simulator, normally Spike.

The current flow is offline:

1. Run RTL simulation and dump `cycle pc inst rf_wen rf_waddr rf_wdata`.
2. Run Spike with instruction and commit logging enabled.
3. Compare both traces instruction by instruction.

This keeps the RTL simulator independent from Spike and does not require
Verilator.

## Requirements

- `iverilog`
- `vvp`
- `python3`
- `spike`
- a RISC-V ELF whose entry address and PC space match the RTL program, or a
  readmemh-style hex file that can be converted to a minimal ELF

The RTL PC starts at `0x0`, but this Spike build reserves low addresses for
internal devices, so the script loads the ELF at `0x80000000` by default and
normalizes Spike PCs back to the RTL PC space during comparison. Do not set
`SPIKE_MEM=0:...`; it can fail with an overlapping-device error before any
commit log is produced. Some Spike builds still emit reset ROM commits starting
at `0x1000`; the script skips Spike commits below `SPIKE_PC_BASE` before
comparing against the RTL trace.

## Run

Linux or WSL:

```sh
bash tools/difftest_spike/run_spike_difftest.sh program.elf hex/code.hex 300 auto
```

If no ELF is supplied, the script converts `hex/spike_compatible.hex` to
`tools/difftest_spike/program.elf` first:

```sh
bash tools/difftest_spike/run_spike_difftest.sh
```

You can also pass the Spike-compatible test program explicitly:

```sh
bash tools/difftest_spike/run_spike_difftest.sh '' hex/spike_compatible.hex 300 auto
```

It avoids low-address DM accesses such as `sw ..., 0(x0)`, which are legal in
the RTL's separate DM but illegal in Spike's unified memory map.

The fourth argument can be a commit limit. `auto` means: count committed RTL
instructions first, run Spike long enough to get a log, then compare exactly
that many commits. The generated ELF is NOP-padded so Spike can keep fetching
after the finite hex program.

Useful environment overrides:

```sh
SPIKE_TIMEOUT=20s PAD_WORDS=8192 bash tools/difftest_spike/run_spike_difftest.sh '' hex/code.hex 500 auto
```

If you need a different Spike memory base:

```sh
SPIKE_PC_BASE=0x80000000 SPIKE_MEM=0x80000000:0x10000000 \
  bash tools/difftest_spike/run_spike_difftest.sh '' hex/code.hex 300 auto
```

Windows PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File tools\difftest_spike\run_spike_difftest.ps1 -Elf program.elf -Program hex/code.hex -Cycles 300 -MaxCommits 0
```

Or auto-convert the hex file:

```powershell
powershell -ExecutionPolicy Bypass -File tools\difftest_spike\run_spike_difftest.ps1 -Program hex/code.hex -Cycles 300 -MaxCommits 0
```

If Spike is not installed on the local machine, the parser and comparator can
still be tested:

```sh
python -m unittest discover -s tools/difftest_spike/tests
```

## Spike startup diagnostics

If `spike` cannot start inside WSL, run:

```sh
cd /mnt/e/riscv_comp_ini/riscv_comp
bash tools/difftest_spike/check_spike_wsl.sh
```

Most source-install failures are dynamic-loader issues after installing
`riscv-isa-sim`. The diagnostic script checks `PATH`, runs `ldd`, and repairs
the loader cache with `sudo ldconfig` when libraries such as `libfesvr.so` or
`libriscv.so` are present under `/usr/local/lib` but not visible to the loader.

## Compared fields

- committed PC
- committed instruction
- register write enable
- destination register
- writeback data

Store-event comparison is not included yet. For a stricter flow, extend both
the RTL trace and Spike parser with memory write events.

## Memory-model note

The RTL is Harvard-style: IM and DM are separate arrays, both starting at
address zero. Spike is a normal unified-memory ISA simulator. Therefore, a
Spike-compatible test should avoid reading uninitialized DM locations that
overlap the instruction image, or should store before loading those locations.
For full load/store difftest, the cleaner long-term route is to generate
programs whose data region is intentionally placed away from the code region
inside the CPU's 4 KiB DM address space.
