#!/usr/bin/env python3
"""Check that the FPGA default display program uses the expected MMIO path."""

from __future__ import annotations

from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]

def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def require(path: str, needle: str) -> None:
    text = read(path)
    if needle not in text:
        raise AssertionError(f"{path} missing {needle!r}")


def main() -> int:
    program_words = [line.strip() for line in (ROOT / "mem" / "program.hex").read_text(encoding="ascii").splitlines()]
    if len(program_words) != 2048:
        raise AssertionError(f"program.hex should contain 2048 words, got {len(program_words)}")
    for word in ["f0000093", "0000ac23", "02a0a023", "0240a583", "0c000793", "07f00413", "1ff00393"]:
        if word not in program_words:
            raise AssertionError(f"program.hex missing display program word {word}")

    for needle in [
        "MMIO_DISPLAY_X_WORD",
        "MMIO_DISPLAY_Y_WORD",
        "MMIO_DISPLAY_RGB_WORD",
        "MMIO_TILE_ADDR_WORD",
        "MMIO_TILE_DATA_WORD",
        "MMIO_TILE_STATUS_WORD",
        "display_square_x",
        "display_square_y",
        "display_square_rgb",
        "display_tile_we",
        "display_tile_addr",
        "display_tile_value",
    ]:
        require("scripts/prepare_sources.tcl", needle)
        require("scripts/generate_riscv_fpga.py", needle)

    for needle in ["SIM_FAST_DELAY", "load_program_hex", "saw_snake_head_write", "display_square_rgb"]:
        require("tb/riscv_fpga_mmio_tb.v", needle)

    require("sw/build_snake_hex.py", "SnakeAssembler")
    require("rtl/fpga_sram_compat.v", "Embedded snake demo program")

    print("PASS display MMIO program checks")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
