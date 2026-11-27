#!/usr/bin/env python3
"""Static checks for the AX7020 pure-PL FPGA scaffold."""

from __future__ import annotations

from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def require_file(path: str) -> None:
    full = ROOT / path
    if not full.exists():
        raise AssertionError(f"missing required file: {path}")


def require_text(path: str, needles: list[str]) -> None:
    text = read(path)
    for needle in needles:
        if needle not in text:
            raise AssertionError(f"{path} missing text: {needle}")


def main() -> int:
    required = [
        "README.md",
        "docs/implementation_plan.md",
        "rtl/fpga_top.v",
        "rtl/fpga_sram_compat.v",
        "rtl/video_clock_gen.v",
        "rtl/video_timing_640x480.v",
        "rtl/color_bar.v",
        "rtl/square_frame_sync.v",
        "rtl/square_renderer.v",
        "rtl/tile_write_cdc.v",
        "rtl/tile_renderer.v",
        "rtl/tmds_encoder.v",
        "rtl/tmds_serializer.v",
        "rtl/hdmi_colorbar.v",
        "rtl/hdmi_square_demo.v",
        "scripts/generate_riscv_fpga.py",
        "scripts/prepare_sources.tcl",
        "scripts/synth_msg_config.tcl",
        "scripts/copy_to_ascii_workspace.ps1",
        "scripts/check_moving_square_program.py",
        "scripts/check_snake_program.py",
        "scripts/check_hdmi_colorbar.py",
        "sw/build_snake_hex.py",
        "constraints/ax7020_pl.xdc",
        "scripts/create_vivado_project.tcl",
        "mem/README.md",
    ]
    for path in required:
        require_file(path)

    require_text("rtl/fpga_top.v", ["module fpga_top", "riscv_fpga u_cpu", "mmio_led", "display_square_x", "tile_write_cdc", "video_clock_gen", "hdmi_square_demo", "assign hdmi_oen = 1'b0"])
    require_text("rtl/fpga_sram_compat.v", ["module TS1N65LPLL2048X64M8", "ram_style = \"block\"", "INIT_LED_MMIO"])
    require_text("constraints/ax7020_pl.xdc", ["PACKAGE_PIN U18", "PACKAGE_PIN N15", "PACKAGE_PIN V16"])
    require_text("scripts/create_vivado_project.tcl", ["xc7z020clg400-2", "generated", "riscv_fpga.v", "fpga_top", "tile_write_cdc.v", "tile_renderer.v", "AX7020_FPGA_BUILD_ROOT", "stage", "synth_msg_config.tcl", "XILINX_FPGA"])
    require_text("scripts/synth_msg_config.tcl", ["Synth 8-7129", "Synth 8-3917"])
    require_text("scripts/copy_to_ascii_workspace.ps1", ["E:\\fpga_techfiles\\riscv", "riscv.v", "fpga_ax7020_pl"])
    require_text("scripts/prepare_sources.tcl", ["proc generate_riscv_fpga", "proc read_program_words", "proc generate_program_hex", "build_snake_hex.py", "replace_once"])
    require_text("README.md", ["pure PL", "do not modify", "AX7020"])

    print("PASS fpga_ax7020_pl scaffold checks")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
