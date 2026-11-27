#!/usr/bin/env python3
"""Build the AX7020 key-controlled HDMI square MMIO smoke program."""

from __future__ import annotations

from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "mem" / "program.hex"


PROGRAM = [
    0xF0000093,  # addi x1, x0, -256 ; low 12 bits = 0xf00 MMIO base
    0x13000113,  # addi x2, x0, 304  ; square x
    0x0E000193,  # addi x3, x0, 224  ; square y
    0x0F000213,  # addi x4, x0, 240  ; RGB444 green
    0x0020A823,  # sw   x2, 16(x1)   ; display x
    0x0030AA23,  # sw   x3, 20(x1)   ; display y
    0x0040AC23,  # sw   x4, 24(x1)   ; display color
    0x09300493,  # addi x9, x0, 147  ; tile body
    0x0090AE23,  # sw   x9, 28(x1)   ; tile address
    0x00100513,  # addi x10, x0, 1
    0x02A0A023,  # sw   x10, 32(x1)  ; tile data, triggers write
    0x0240A583,  # lw   x11, 36(x1)  ; tile busy
    0xFE059EE3,  # bne  x11, x0, -4
    0x09400493,  # addi x9, x0, 148  ; tile body
    0x0090AE23,  # sw   x9, 28(x1)
    0x00100513,  # addi x10, x0, 1
    0x02A0A023,  # sw   x10, 32(x1)
    0x0240A583,  # lw   x11, 36(x1)
    0xFE059EE3,  # bne  x11, x0, -4
    0x09500493,  # addi x9, x0, 149  ; tile head
    0x0090AE23,  # sw   x9, 28(x1)
    0x00200513,  # addi x10, x0, 2
    0x02A0A023,  # sw   x10, 32(x1)
    0x0240A583,  # lw   x11, 36(x1)
    0xFE059EE3,  # bne  x11, x0, -4
    0x09800493,  # addi x9, x0, 152  ; food tile
    0x0090AE23,  # sw   x9, 28(x1)
    0x00300513,  # addi x10, x0, 3
    0x02A0A023,  # sw   x10, 32(x1)
    0x0240A583,  # lw   x11, 36(x1)
    0xFE059EE3,  # bne  x11, x0, -4
    0x3FF00413,  # addi x8, x0, 1023 ; outer delay counter
    0x7FF00393,  # addi x7, x0, 2047 ; inner delay counter
    0xFFF38393,  # addi x7, x7, -1
    0xFE039EE3,  # bne  x7, x0, -4
    0xFFF40413,  # addi x8, x8, -1
    0xFE0418E3,  # bne  x8, x0, inner delay reload
    0x0040A283,  # lw   x5, 4(x1)    ; KEY MMIO
    0x00100313,  # addi x6, x0, 1
    0x02628063,  # beq  x5, x6, left
    0x00200313,  # addi x6, x0, 2
    0x02628063,  # beq  x5, x6, right
    0x00400313,  # addi x6, x0, 4
    0x02628063,  # beq  x5, x6, up
    0x00800313,  # addi x6, x0, 8
    0x02628063,  # beq  x5, x6, down
    0x0200006F,  # jal  x0, write
    0xFFC10113,  # left:  addi x2, x2, -4
    0x0180006F,  # jal  x0, write
    0x00410113,  # right: addi x2, x2, 4
    0x0100006F,  # jal  x0, write
    0xFFC18193,  # up:    addi x3, x3, -4
    0x0080006F,  # jal  x0, write
    0x00418193,  # down:  addi x3, x3, 4
    0x0020A823,  # write: sw x2, 16(x1)
    0x0030AA23,  # sw   x3, 20(x1)
    0x0040AC23,  # sw   x4, 24(x1)
    0x0050A023,  # sw   x5, 0(x1)    ; LEDs show key bits
    0xF95FF06F,  # jal  x0, loop
]
MEM_DEPTH = 2048
NOP = 0x00000013


def main() -> int:
    OUT.parent.mkdir(parents=True, exist_ok=True)
    image = PROGRAM + [NOP] * (MEM_DEPTH - len(PROGRAM))
    OUT.write_text("\n".join(f"{word:08x}" for word in image) + "\n", encoding="ascii")
    print(f"Wrote {OUT}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
