#!/usr/bin/env python3
"""Build the AX7020 CPU-driven snake demo program."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "mem" / "program.hex"
SRAM = ROOT / "rtl" / "fpga_sram_compat.v"
MEM_DEPTH = 2048
NOP = 0x00000013

TILE_ADDR_OFFSET = 28
TILE_DATA_OFFSET = 32
TILE_STATUS_OFFSET = 36
TILE_COLS = 40
TILE_ROWS = 30
TILE_COUNT = TILE_COLS * TILE_ROWS
START_TAIL = 618
START_BODY = 619
START_HEAD = 620
FOOD_SIZE = 1
MAX_SNAKE_LEN = 8
SCORE_TILE_START = 41
SCORE_TILE_STEP = TILE_COLS
SCORE_MAX = 28
PLAY_LEFT_COL = 2
PLAY_RIGHT_COL = 38
PLAY_TOP_ROW = 1
PLAY_BOTTOM_ROW = 28
RNG_MASK = 31
SLOW_TICKS = 192
DELAY_OUTER = 127
DELAY_INNER = 511
BODY_REGS = [3, 4, 16, 17, 18, 19, 20]
CANDIDATE_TILES = [
    350, 621, 888, 172, 1030, 246, 757, 452,
    1094, 313, 905, 676, 127, 997, 562, 1157,
    205, 1018, 733, 386, 107, 844, 478, 1102,
    297, 649, 934, 151, 790, 1083, 514, 235,
]


def _imm(value: int, bits: int) -> int:
    return value & ((1 << bits) - 1)


@dataclass
class Fixup:
    index: int
    kind: str
    label: str
    rs1: int = 0
    rs2: int = 0
    rd: int = 0


class SnakeAssembler:
    def __init__(self) -> None:
        self.words: list[int] = []
        self.labels: dict[str, int] = {}
        self.fixups: list[Fixup] = []

    def pc(self) -> int:
        return len(self.words) * 4

    def label(self, name: str) -> None:
        if name in self.labels:
            raise ValueError(f"duplicate label {name}")
        self.labels[name] = self.pc()

    def emit(self, word: int) -> None:
        self.words.append(word & 0xFFFFFFFF)

    def rtype(self, rd: int, rs1: int, rs2: int, funct3: int, funct7: int = 0) -> None:
        self.emit((funct7 << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | 0x33)

    def add(self, rd: int, rs1: int, rs2: int) -> None:
        self.rtype(rd, rs1, rs2, 0)

    def sub(self, rd: int, rs1: int, rs2: int) -> None:
        self.rtype(rd, rs1, rs2, 0, 0x20)

    def and_(self, rd: int, rs1: int, rs2: int) -> None:
        self.rtype(rd, rs1, rs2, 7)

    def or_(self, rd: int, rs1: int, rs2: int) -> None:
        self.rtype(rd, rs1, rs2, 6)

    def xor(self, rd: int, rs1: int, rs2: int) -> None:
        self.rtype(rd, rs1, rs2, 4)

    def sll(self, rd: int, rs1: int, rs2: int) -> None:
        self.rtype(rd, rs1, rs2, 1)

    def srl(self, rd: int, rs1: int, rs2: int) -> None:
        self.rtype(rd, rs1, rs2, 5)

    def addi(self, rd: int, rs1: int, imm: int) -> None:
        self.emit((_imm(imm, 12) << 20) | (rs1 << 15) | (0 << 12) | (rd << 7) | 0x13)

    def ori(self, rd: int, rs1: int, imm: int) -> None:
        self.emit((_imm(imm, 12) << 20) | (rs1 << 15) | (6 << 12) | (rd << 7) | 0x13)

    def lw(self, rd: int, imm: int, rs1: int) -> None:
        self.emit((_imm(imm, 12) << 20) | (rs1 << 15) | (2 << 12) | (rd << 7) | 0x03)

    def sw(self, rs2: int, imm: int, rs1: int) -> None:
        value = _imm(imm, 12)
        self.emit(
            (((value >> 5) & 0x7F) << 25)
            | (rs2 << 20)
            | (rs1 << 15)
            | (2 << 12)
            | ((value & 0x1F) << 7)
            | 0x23
        )

    def _branch(self, kind: str, rs1: int, rs2: int, label: str) -> None:
        self.fixups.append(Fixup(len(self.words), kind, label, rs1=rs1, rs2=rs2))
        self.emit(0)

    def beq(self, rs1: int, rs2: int, label: str) -> None:
        self._branch("beq", rs1, rs2, label)

    def bne(self, rs1: int, rs2: int, label: str) -> None:
        self._branch("bne", rs1, rs2, label)

    def jal(self, label: str, rd: int = 0) -> None:
        self.fixups.append(Fixup(len(self.words), "jal", label, rd=rd))
        self.emit(0)

    def draw_tile(self, addr_reg: int, value_reg: int, wait_label: str) -> None:
        self.sw(addr_reg, TILE_ADDR_OFFSET, 1)
        self.sw(value_reg, TILE_DATA_OFFSET, 1)
        self.label(wait_label)
        self.lw(11, TILE_STATUS_OFFSET, 1)
        self.bne(11, 0, wait_label)

    def draw_tile_imm(self, addr: int, value: int, wait_label: str) -> None:
        self.addi(9, 0, addr)
        self.addi(10, 0, value)
        self.draw_tile(9, 10, wait_label)

    def _encode_branch(self, rs1: int, rs2: int, offset: int, funct3: int) -> int:
        value = _imm(offset, 13)
        return (
            (((value >> 12) & 1) << 31)
            | (((value >> 5) & 0x3F) << 25)
            | (rs2 << 20)
            | (rs1 << 15)
            | (funct3 << 12)
            | (((value >> 1) & 0xF) << 8)
            | (((value >> 11) & 1) << 7)
            | 0x63
        )

    def _encode_jal(self, rd: int, offset: int) -> int:
        value = _imm(offset, 21)
        return (
            (((value >> 20) & 1) << 31)
            | (((value >> 1) & 0x3FF) << 21)
            | (((value >> 11) & 1) << 20)
            | (((value >> 12) & 0xFF) << 12)
            | (rd << 7)
            | 0x6F
        )

    def resolve(self) -> list[int]:
        for fixup in self.fixups:
            if fixup.label not in self.labels:
                raise ValueError(f"unknown label {fixup.label}")
            offset = self.labels[fixup.label] - (fixup.index * 4)
            if fixup.kind == "beq":
                self.words[fixup.index] = self._encode_branch(fixup.rs1, fixup.rs2, offset, 0)
            elif fixup.kind == "bne":
                self.words[fixup.index] = self._encode_branch(fixup.rs1, fixup.rs2, offset, 1)
            elif fixup.kind == "jal":
                self.words[fixup.index] = self._encode_jal(fixup.rd, offset)
            else:
                raise ValueError(f"unknown fixup {fixup.kind}")
        return self.words


def emit_wall_edge_checks(asm: SnakeAssembler, direction: int, edges: list[int], next_label: str, prefix: str) -> None:
    asm.addi(14, 0, direction)
    asm.bne(6, 14, next_label)
    for index, tile in enumerate(edges):
        asm.addi(14, 0, tile)
        asm.beq(2, 14, "reset_game")
    asm.jal("wall_checks_done")
    asm.label(next_label)


def emit_key_poll(asm: SnakeAssembler, prefix: str) -> None:
    asm.lw(7, 4, 1)
    asm.addi(14, 0, 1)
    asm.beq(7, 14, f"{prefix}_left")
    asm.addi(14, 0, 2)
    asm.beq(7, 14, f"{prefix}_right")
    asm.addi(14, 0, 4)
    asm.beq(7, 14, f"{prefix}_up")
    asm.addi(14, 0, 8)
    asm.beq(7, 14, f"{prefix}_down")
    asm.jal(f"{prefix}_done")

    asm.label(f"{prefix}_left")
    asm.addi(14, 0, 1)
    asm.beq(6, 14, f"{prefix}_done")
    asm.addi(6, 0, -1)
    asm.jal(f"{prefix}_done")

    asm.label(f"{prefix}_right")
    asm.addi(14, 0, -1)
    asm.beq(6, 14, f"{prefix}_done")
    asm.addi(6, 0, 1)
    asm.jal(f"{prefix}_done")

    asm.label(f"{prefix}_up")
    asm.addi(14, 0, TILE_COLS)
    asm.beq(6, 14, f"{prefix}_done")
    asm.addi(6, 0, -TILE_COLS)
    asm.jal(f"{prefix}_done")

    asm.label(f"{prefix}_down")
    asm.addi(14, 0, -TILE_COLS)
    asm.beq(6, 14, f"{prefix}_done")
    asm.addi(6, 0, TILE_COLS)

    asm.label(f"{prefix}_done")


def emit_draw_border(asm: SnakeAssembler) -> None:
    asm.addi(10, 0, 4)

    asm.addi(9, 0, 0)
    asm.addi(14, 0, TILE_COLS)
    asm.label("border_top")
    asm.draw_tile(9, 10, "border_top_wait")
    asm.addi(9, 9, 1)
    asm.bne(9, 14, "border_top")

    asm.addi(9, 0, TILE_COUNT - TILE_COLS)
    asm.addi(14, 0, TILE_COUNT)
    asm.label("border_bottom")
    asm.draw_tile(9, 10, "border_bottom_wait")
    asm.addi(9, 9, 1)
    asm.bne(9, 14, "border_bottom")

    asm.addi(9, 0, TILE_COLS)
    asm.addi(14, 0, TILE_COUNT - TILE_COLS)
    asm.label("border_sides")
    asm.draw_tile(9, 10, "border_left_wait")
    asm.addi(26, 9, TILE_COLS - 1)
    asm.draw_tile(26, 10, "border_right_wait")
    asm.addi(9, 9, TILE_COLS)
    asm.bne(9, 14, "border_sides")


def emit_clear_tail_by_length(asm: SnakeAssembler, prefix: str) -> None:
    tail_regs = [(3, 4), (4, 16), (5, 17), (6, 18), (7, 19), (8, 20)]
    for length, reg in tail_regs[:-1]:
        asm.addi(14, 0, length)
        asm.beq(21, 14, f"{prefix}_tail_{length}")
    asm.jal(f"{prefix}_tail_8")

    for length, reg in tail_regs:
        asm.label(f"{prefix}_tail_{length}")
        asm.addi(10, 0, 0)
        asm.add(9, reg, 0)
        asm.draw_tile(9, 10, f"{prefix}_tail_{length}_wait")
        asm.jal(f"{prefix}_tail_done")
    asm.label(f"{prefix}_tail_done")


def emit_draw_body_head(asm: SnakeAssembler, prefix: str) -> None:
    asm.addi(10, 0, 1)
    asm.add(9, 2, 0)
    asm.draw_tile(9, 10, f"{prefix}_old_head_body_wait")

    asm.addi(10, 0, 2)
    asm.add(9, 12, 0)
    asm.draw_tile(9, 10, f"{prefix}_new_head_wait")


def emit_shift_snake(asm: SnakeAssembler) -> None:
    for dst, src in [(20, 19), (19, 18), (18, 17), (17, 16), (16, 4), (4, 3), (3, 2), (2, 12)]:
        asm.add(dst, src, 0)


def emit_active_body_compare(
    asm: SnakeAssembler,
    value_reg: int,
    target_label: str,
    done_label: str,
) -> None:
    asm.beq(value_reg, 3, target_label)
    asm.beq(value_reg, 4, target_label)
    for length, reg in [(3, 16), (4, 17), (5, 18), (6, 19), (7, 20)]:
        asm.addi(14, 0, length)
        asm.beq(21, 14, done_label)
        asm.beq(value_reg, reg, target_label)
    asm.label(done_label)


def emit_update_score(asm: SnakeAssembler) -> None:
    asm.addi(14, 0, SCORE_MAX)
    asm.beq(13, 14, "score_done")
    asm.addi(13, 13, 1)
    asm.addi(10, 0, 5)
    asm.add(9, 24, 0)
    asm.draw_tile(9, 10, "score_wait")
    asm.addi(24, 24, SCORE_TILE_STEP)
    asm.label("score_done")
    asm.sw(13, 0, 1)


def emit_generate_food(asm: SnakeAssembler) -> None:
    asm.label("generate_food")
    asm.lw(22, 12, 1)
    asm.and_(22, 22, 23)

    asm.label("candidate_loop")
    for index in range(len(CANDIDATE_TILES) - 1):
        asm.addi(14, 0, index)
        asm.beq(22, 14, f"candidate_{index}")
    asm.jal(f"candidate_{len(CANDIDATE_TILES) - 1}")

    for index, tile in enumerate(CANDIDATE_TILES):
        asm.label(f"candidate_{index}")
        asm.addi(5, 0, tile)
        asm.jal("candidate_check")

    asm.label("candidate_check")
    asm.beq(5, 2, "candidate_next")
    emit_active_body_compare(asm, 5, "candidate_next", "candidate_ok")
    asm.addi(10, 0, 3)
    asm.add(9, 5, 0)
    asm.draw_tile(9, 10, "candidate_draw_wait")
    asm.jal("game_loop")

    asm.label("candidate_next")
    asm.addi(22, 22, 1)
    asm.addi(14, 0, len(CANDIDATE_TILES))
    asm.bne(22, 14, "candidate_loop")
    asm.addi(22, 0, 0)
    asm.jal("candidate_loop")


def build_program() -> list[int]:
    asm = SnakeAssembler()

    asm.label("start")
    asm.addi(1, 0, -256)  # MMIO base, low 12 bits are 0xf00.
    asm.sw(0, 24, 1)      # Hide the old moving-square overlay.
    asm.jal("reset_game")

    asm.label("reset_game")
    asm.addi(9, 0, 0)
    asm.addi(10, 0, 0)
    asm.addi(14, 0, TILE_COUNT)
    asm.label("clear_tiles")
    asm.draw_tile(9, 10, "clear_wait")
    asm.addi(9, 9, 1)
    asm.bne(9, 14, "clear_tiles")
    emit_draw_border(asm)

    asm.addi(2, 0, START_HEAD)  # head
    asm.addi(3, 0, START_BODY)  # body segment 1
    asm.addi(4, 0, START_TAIL)  # body segment 2 / tail
    asm.addi(16, 0, 0)
    asm.addi(17, 0, 0)
    asm.addi(18, 0, 0)
    asm.addi(19, 0, 0)
    asm.addi(20, 0, 0)
    asm.addi(5, 0, 0)    # food
    asm.addi(6, 0, 1)    # direction: +1, moving right
    asm.addi(13, 0, 0)   # score
    asm.addi(21, 0, 3)   # current snake length
    asm.addi(23, 0, RNG_MASK)
    asm.addi(24, 0, SCORE_TILE_START)
    asm.addi(25, 0, MAX_SNAKE_LEN)
    asm.draw_tile_imm(START_TAIL, 1, "init_body0_wait")
    asm.draw_tile_imm(START_BODY, 1, "init_body1_wait")
    asm.draw_tile_imm(START_HEAD, 2, "init_head_wait")
    asm.jal("generate_food")

    asm.label("game_loop")
    asm.addi(15, 0, SLOW_TICKS)
    asm.label("delay_slow")
    asm.addi(8, 0, DELAY_OUTER)
    asm.label("delay_outer")
    asm.addi(7, 0, DELAY_INNER)
    asm.label("delay_inner")
    asm.addi(7, 7, -1)
    asm.bne(7, 0, "delay_inner")
    asm.addi(8, 8, -1)
    asm.bne(8, 0, "delay_outer")
    emit_key_poll(asm, "delay_key")
    asm.addi(15, 15, -1)
    asm.bne(15, 0, "delay_slow")

    asm.label("direction_done")
    emit_wall_edge_checks(
        asm,
        -1,
        [row * TILE_COLS + PLAY_LEFT_COL for row in range(PLAY_TOP_ROW, PLAY_BOTTOM_ROW + 1)],
        "check_right_wall",
        "left",
    )
    emit_wall_edge_checks(
        asm,
        1,
        [row * TILE_COLS + PLAY_RIGHT_COL for row in range(PLAY_TOP_ROW, PLAY_BOTTOM_ROW + 1)],
        "check_up_wall",
        "right",
    )
    emit_wall_edge_checks(
        asm,
        -TILE_COLS,
        [PLAY_TOP_ROW * TILE_COLS + col for col in range(PLAY_LEFT_COL, PLAY_RIGHT_COL + 1)],
        "check_down_wall",
        "up",
    )
    emit_wall_edge_checks(
        asm,
        TILE_COLS,
        [PLAY_BOTTOM_ROW * TILE_COLS + col for col in range(PLAY_LEFT_COL, PLAY_RIGHT_COL + 1)],
        "after_down_wall",
        "down",
    )

    asm.label("wall_checks_done")
    asm.add(12, 2, 6)  # new head = head + direction
    emit_active_body_compare(asm, 12, "reset_game", "body_collision_done")

    asm.beq(12, 5, "ate_food")
    asm.jal("move_snake")

    asm.label("move_snake")
    emit_clear_tail_by_length(asm, "move")
    emit_draw_body_head(asm, "move")
    emit_shift_snake(asm)
    asm.sw(13, 0, 1)  # LEDs mirror the low score bits.
    asm.jal("game_loop")

    asm.label("ate_food")
    asm.bne(21, 25, "grow_snake")
    emit_clear_tail_by_length(asm, "max_eat")
    asm.jal("eat_move")
    asm.label("grow_snake")
    asm.addi(21, 21, 1)

    asm.label("eat_move")
    emit_draw_body_head(asm, "eat")
    emit_shift_snake(asm)
    emit_update_score(asm)
    asm.jal("generate_food")

    emit_generate_food(asm)

    return asm.resolve()


def write_hex(words: list[int]) -> None:
    if len(words) > MEM_DEPTH:
        raise RuntimeError(f"program too large: {len(words)} words")
    image = words + [NOP] * (MEM_DEPTH - len(words))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(f"{word:08x}" for word in image) + "\n", encoding="ascii")


def update_sram_init(words: list[int]) -> None:
    text = SRAM.read_text(encoding="utf-8")
    start = text.index("        if (INIT_LED_MMIO) begin")
    end = text.index("        end\n        else if (INIT_FILE != \"\") begin", start)
    lines = [
        "        if (INIT_LED_MMIO) begin",
        "            // Embedded snake demo program; keep in sync with mem/program.hex via sw/build_snake_hex.py.",
    ]
    for index, word in enumerate(words):
        word_hex = f"{word:08x}"
        lines.append(f"            mem[{index}] = 64'h0000_0000_{word_hex[:4]}_{word_hex[4:]};")
    block = "\n".join(lines)
    SRAM.write_text(text[:start] + block + "\n" + text[end:], encoding="utf-8")


def main() -> int:
    words = build_program()
    write_hex(words)
    update_sram_init(words)
    print(f"Wrote {OUT}")
    print(f"Embedded {len(words)} snake demo words in {SRAM}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
