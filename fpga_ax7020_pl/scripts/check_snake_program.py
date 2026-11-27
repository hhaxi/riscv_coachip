#!/usr/bin/env python3
"""Check that the default FPGA program is the CPU-driven snake demo."""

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
    require_file("sw/build_snake_hex.py")
    require_file("mem/program.hex")

    require_text(
        "sw/build_snake_hex.py",
        [
            "SnakeAssembler",
            "TILE_ADDR_OFFSET = 28",
            "TILE_DATA_OFFSET = 32",
            "TILE_STATUS_OFFSET = 36",
            "TILE_COLS = 40",
            "TILE_ROWS = 30",
            "SLOW_TICKS = 192",
            "DELAY_OUTER = 127",
            "DELAY_INNER = 511",
            "FOOD_SIZE = 1",
            "MAX_SNAKE_LEN = 8",
            "SCORE_TILE_START = 41",
            "RNG_MASK = 31",
            "CANDIDATE_TILES",
            "emit_key_poll",
            "emit_draw_border",
            "emit_generate_food",
            "emit_update_score",
            "draw_tile",
            "reset_game",
            "game_loop",
        ],
    )
    require_text("scripts/prepare_sources.tcl", ["build_snake_hex.py", "read_program_words"])
    require_text("rtl/fpga_sram_compat.v", ["snake demo program", "mem[0] = 64'h0000_0000_f000_0093;"])
    require_text("tb/riscv_fpga_mmio_tb.v", ["load_program_hex", "saw_border_top_left", "saw_score_first", "saw_new_food_after_eat", "saw_reverse_key_sample"])

    program_words = [line.strip() for line in (ROOT / "mem" / "program.hex").read_text(encoding="ascii").splitlines()]
    if len(program_words) != 2048:
        raise AssertionError(f"program.hex should contain 2048 words, got {len(program_words)}")
    for word in ["f0000093", "0c000793", "07f00413", "1ff00393", "02a0a023", "0240a583"]:
        if word not in program_words:
            raise AssertionError(f"program.hex missing snake MMIO word {word}")
    if program_words.index("02a0a023") >= 120:
        raise AssertionError("expected early tile data write during snake initialization")

    print("PASS snake program checks")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
