# AX7020 RISC-V Pure PL FPGA Bring-Up

This directory is a new, isolated pure PL FPGA project scaffold for the AX7020 board. It is intentionally kept separate from the existing CPU RTL and verification files: do not modify `../riscv.v` from this scaffold unless a later step explicitly creates an FPGA-specific copy.

## Board

- Board silk screen: AX7020
- FPGA: XC7Z020-2CLG400
- Flow: Vivado, pure PL project
- Reference clock: `sys_clk` on U18, 50 MHz
- Reference XDC source: `E:/fpga_codes/18_ad9238_hdmi_test/ad9238_hdmi_test.srcs/constrs_1/new/ad9238_hdmi.xdc`

## Current Scope

The scaffold generates a local FPGA derivative from the existing `../riscv.v` and supplies an FPGA-compatible implementation of the ASIC SRAM macro name `TS1N65LPLL2048X64M8`. The original CPU file is not modified. The current generated program is a CPU-driven snake demo: it writes a 40x30 tile grid through MMIO, draws a white border, polls the PL keys repeatedly during each movement delay so short presses are captured, advances the snake automatically at a slower human-visible rate, ignores direct reverse-direction input, grows the snake when the head eats a one-tile red food item, redraws the next food from an LFSR-seeded candidate table while avoiding the current snake head/body, and shows score as a yellow vertical tile bar. The old moving-square overlay is disabled by writing RGB zero, and the LED MMIO register mirrors the low score bits for quick board-level debug.

For the initial LED bring-up, the instruction memory contents are embedded through the `INIT_LED_MMIO` parameter in `rtl/fpga_sram_compat.v`. This avoids Vivado synthesis path issues with `$readmemh` when the repository path contains non-ASCII characters.

The Vivado project script stages source files into an ASCII build directory before creating the project. This avoids Vivado 2022.2 failures seen with non-ASCII Windows paths.

## Files

- `rtl/fpga_top.v`: Pure PL top level for AX7020.
- `rtl/generated/riscv_fpga.v`: Generated FPGA-local CPU derivative with MMIO.
- `rtl/fpga_sram_compat.v`: Vivado-synthesizable SRAM macro compatibility module.
- `rtl/hdmi_square_demo.v`: Pure PL HDMI/DVI 640x480 moving-square display path.
- `rtl/square_frame_sync.v`: Pixel-clock-domain frame-start latch for CPU-written square state.
- `rtl/tile_write_cdc.v`: CPU-clock to pixel-clock handshake for tile writes.
- `rtl/tile_renderer.v`: 40x30 tile display RAM and RGB renderer for snake-style graphics, using 12x16 pixel tiles centered in the 640x480 frame to compensate common widescreen stretching.
- `constraints/ax7020_pl.xdc`: AX7020 clock, keys, LEDs, and HDMI placeholder constraints.
- `scripts/create_vivado_project.tcl`: Vivado project creation script.
- `scripts/prepare_sources.tcl`: Pure Tcl source generator used inside Vivado.
- `sw/build_snake_hex.py`: Python generator for the default snake program and embedded ROM contents.
- `scripts/synth_msg_config.tcl`: Synthesis message limit configuration.
- `scripts/check_scaffold.py`: Static scaffold check.
- `docs/implementation_plan.md`: Bring-up implementation plan.

## Recommended Location

Use this ASCII-only working copy:

```text
E:/fpga_techfiles/riscv
```

From PowerShell in the current repository, copy the minimal FPGA workspace there:

```powershell
powershell -ExecutionPolicy Bypass -File .\fpga_ax7020_pl\scripts\copy_to_ascii_workspace.ps1
```

Place `riscv.v` directly under that directory and keep this FPGA scaffold as:

```text
E:/fpga_techfiles/riscv/fpga_ax7020_pl
```

## Create Project

From the Vivado Tcl shell:

```tcl
cd E:/fpga_techfiles/riscv
source fpga_ax7020_pl/scripts/create_vivado_project.tcl
launch_runs synth_1 -jobs 4
wait_on_run synth_1
```

The generator reads `../riscv.v` relative to `fpga_ax7020_pl`, so the CPU source must exist as:

```text
E:/fpga_techfiles/riscv/riscv.v
```

If you need to override the staged build directory, set this before sourcing the project script:

```tcl
set ::env(AX7020_FPGA_BUILD_ROOT) E:/fpga_techfiles/riscv/fpga_ax7020_pl/build
```

Outside Vivado, run the Python generators before copying or building if you change the default program:

```powershell
python E:\fpga_techfiles\riscv\fpga_ax7020_pl\scripts\generate_riscv_fpga.py
python E:\fpga_techfiles\riscv\fpga_ax7020_pl\sw\build_snake_hex.py
```
