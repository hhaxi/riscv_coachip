#!/usr/bin/env python3
"""Static checks for the AX7020 FPGA-local MMIO CPU derivative."""

from __future__ import annotations

from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def require_file(path: str) -> None:
    if not (ROOT / path).exists():
        raise AssertionError(f"missing required file: {path}")


def require_text(path: str, needles: list[str]) -> None:
    text = read(path)
    for needle in needles:
        if needle not in text:
            raise AssertionError(f"{path} missing text: {needle}")


def main() -> int:
    require_file("rtl/generated/riscv_fpga.v")
    require_file("sw/build_led_mmio_hex.py")
    require_file("mem/program.hex")
    require_file("tb/riscv_fpga_mmio_tb.v")

    require_text(
        "rtl/generated/riscv_fpga.v",
        [
            "module riscv_fpga",
            "input [3:0] mmio_key_n",
            "output [3:0] mmio_led",
            "output [9:0] display_square_x",
            "output [9:0] display_square_y",
            "output [11:0] display_square_rgb",
            "input display_tile_busy",
            "output display_tile_we",
            "output [10:0] display_tile_addr",
            "output [3:0] display_tile_value",
            "MMIO_LED_WORD",
            "MMIO_KEY_WORD",
            "MMIO_TIMER_WORD",
            "MMIO_LFSR_WORD",
            "MMIO_DISPLAY_X_WORD",
            "MMIO_DISPLAY_Y_WORD",
            "MMIO_DISPLAY_RGB_WORD",
            "MMIO_TILE_ADDR_WORD",
            "MMIO_TILE_DATA_WORD",
            "MMIO_TILE_STATUS_WORD",
            "mmio_read_en",
            "mmio_write_en",
        ],
    )
    require_text("rtl/fpga_top.v", ["riscv_fpga u_cpu", ".mmio_key_n(key_sync)", ".mmio_led(cpu_led)", ".display_square_x(display_square_x)", ".display_tile_we(display_tile_we)", "tile_write_cdc"])
    require_text("scripts/create_vivado_project.tcl", ["generated", "riscv_fpga.v", "mem", "program.hex"])

    print("PASS fpga_ax7020_pl MMIO checks")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
