#!/usr/bin/env python3
"""Generate constrained random programs for riscv_retire_scoreboard_tb.

The generated programs use only the CPU's supported subset:
add/sub/and/or/xor/sll/srl/sra/addi/ori/lw/sw/beq/bne/jal/jalr.
"""

from __future__ import annotations

import argparse
import random
from dataclasses import dataclass
from pathlib import Path


BASE_ADDR = 512
DONE_OFFSET = 1024
DONE_ADDR = BASE_ADDR + DONE_OFFSET
DONE_WORD = DONE_ADDR // 4
DONE_VALUE_BASE = 0x700


@dataclass(frozen=True)
class LabelRef:
    name: str
    addend: int = 0


@dataclass
class Inst:
    op: str
    args: tuple
    comment: str = ""


class Program:
    def __init__(self) -> None:
        self.items: list[str | Inst] = []
        self.labels: dict[str, int] = {}

    def label(self, name: str) -> None:
        self.labels[name] = 4 * len(self.instructions())
        self.items.append(name)

    def emit(self, op: str, *args, comment: str = "") -> None:
        self.items.append(Inst(op, args, comment))

    def instructions(self) -> list[Inst]:
        return [item for item in self.items if isinstance(item, Inst)]


def x(reg: int) -> str:
    return f"x{reg}"


def ref(name: str, addend: int = 0) -> LabelRef:
    return LabelRef(name, addend)


def reg_num(reg) -> int:
    if isinstance(reg, int):
        return reg
    if isinstance(reg, str) and reg.startswith("x"):
        return int(reg[1:])
    raise ValueError(f"bad register {reg!r}")


def imm_value(imm, labels: dict[str, int]) -> int:
    if isinstance(imm, LabelRef):
        return labels[imm.name] + imm.addend
    return int(imm)


def mask(value: int, bits: int) -> int:
    return value & ((1 << bits) - 1)


def enc_r(funct7: int, rs2, rs1, funct3: int, rd, opcode: int = 0x33) -> int:
    return (
        (funct7 << 25)
        | (reg_num(rs2) << 20)
        | (reg_num(rs1) << 15)
        | (funct3 << 12)
        | (reg_num(rd) << 7)
        | opcode
    )


def enc_i(imm: int, rs1, funct3: int, rd, opcode: int) -> int:
    return (mask(imm, 12) << 20) | (reg_num(rs1) << 15) | (funct3 << 12) | (reg_num(rd) << 7) | opcode


def enc_s(imm: int, rs2, rs1, funct3: int = 0b010, opcode: int = 0x23) -> int:
    imm12 = mask(imm, 12)
    return (
        ((imm12 >> 5) << 25)
        | (reg_num(rs2) << 20)
        | (reg_num(rs1) << 15)
        | (funct3 << 12)
        | ((imm12 & 0x1F) << 7)
        | opcode
    )


def enc_b(offset: int, rs2, rs1, funct3: int, opcode: int = 0x63) -> int:
    imm = mask(offset, 13)
    return (
        (((imm >> 12) & 1) << 31)
        | (((imm >> 5) & 0x3F) << 25)
        | (reg_num(rs2) << 20)
        | (reg_num(rs1) << 15)
        | (funct3 << 12)
        | (((imm >> 1) & 0xF) << 8)
        | (((imm >> 11) & 1) << 7)
        | opcode
    )


def enc_j(offset: int, rd, opcode: int = 0x6F) -> int:
    imm = mask(offset, 21)
    return (
        (((imm >> 20) & 1) << 31)
        | (((imm >> 1) & 0x3FF) << 21)
        | (((imm >> 11) & 1) << 20)
        | (((imm >> 12) & 0xFF) << 12)
        | (reg_num(rd) << 7)
        | opcode
    )


def assemble(inst: Inst, pc: int, labels: dict[str, int]) -> int:
    op = inst.op
    a = inst.args
    if op == "add":
        return enc_r(0b0000000, a[2], a[1], 0b000, a[0])
    if op == "sub":
        return enc_r(0b0100000, a[2], a[1], 0b000, a[0])
    if op == "and":
        return enc_r(0b0000000, a[2], a[1], 0b111, a[0])
    if op == "or":
        return enc_r(0b0000000, a[2], a[1], 0b110, a[0])
    if op == "xor":
        return enc_r(0b0000000, a[2], a[1], 0b100, a[0])
    if op == "sll":
        return enc_r(0b0000000, a[2], a[1], 0b001, a[0])
    if op == "srl":
        return enc_r(0b0000000, a[2], a[1], 0b101, a[0])
    if op == "sra":
        return enc_r(0b0100000, a[2], a[1], 0b101, a[0])
    if op == "addi":
        return enc_i(imm_value(a[2], labels), a[1], 0b000, a[0], 0x13)
    if op == "ori":
        return enc_i(imm_value(a[2], labels), a[1], 0b110, a[0], 0x13)
    if op == "lw":
        return enc_i(imm_value(a[2], labels), a[1], 0b010, a[0], 0x03)
    if op == "sw":
        return enc_s(imm_value(a[2], labels), a[0], a[1])
    if op == "beq":
        return enc_b(labels[a[2]] - pc, a[1], a[0], 0b000)
    if op == "bne":
        return enc_b(labels[a[2]] - pc, a[1], a[0], 0b001)
    if op == "jal":
        return enc_j(labels[a[1]] - pc, a[0])
    if op == "jalr":
        return enc_i(imm_value(a[2], labels), a[1], 0b000, a[0], 0x67)
    raise ValueError(f"unsupported op {op}")


def asm(inst: Inst, labels: dict[str, int]) -> str:
    a = inst.args
    if inst.op in {"add", "sub", "and", "or", "xor", "sll", "srl", "sra"}:
        text = f"{inst.op:<5} {a[0]}, {a[1]}, {a[2]}"
    elif inst.op in {"addi", "ori"}:
        text = f"{inst.op:<5} {a[0]}, {a[1]}, {imm_value(a[2], labels)}"
    elif inst.op == "lw":
        text = f"lw    {a[0]}, {imm_value(a[2], labels)}({a[1]})"
    elif inst.op == "sw":
        text = f"sw    {a[0]}, {imm_value(a[2], labels)}({a[1]})"
    elif inst.op in {"beq", "bne"}:
        text = f"{inst.op:<5} {a[0]}, {a[1]}, {a[2]}"
    elif inst.op == "jal":
        text = f"jal   {a[0]}, {a[1]}"
    elif inst.op == "jalr":
        text = f"jalr  {a[0]}, {imm_value(a[2], labels)}({a[1]})"
    else:
        text = inst.op
    return f"{text:<42} # {inst.comment}" if inst.comment else text


def emit_random_alu(p: Program, rng: random.Random) -> None:
    rd = rng.choice([10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21])
    rs1 = rng.choice([2, 3, 4, 5, 6, 7, 8, 10, 11, 12])
    rs2 = rng.choice([2, 3, 4, 5, 6, 7, 8, 13, 14, 15])
    op = rng.choice(["add", "sub", "and", "or", "xor", "sll", "srl", "sra"])
    p.emit(op, x(rd), x(rs1), x(rs2), comment="random alu")


def emit_random_load_store(p: Program, rng: random.Random) -> None:
    offset = 4 * rng.randrange(0, 48)
    producer = rng.choice([2, 3, 4, 5, 6, 7, 8, 10, 11, 12, 13])
    rd = rng.choice([22, 23, 24, 25, 26, 27])
    p.emit("sw", x(producer), x(1), offset, comment="random store")
    if rng.random() < 0.75:
        p.emit("lw", x(rd), x(1), offset, comment="random load")
        consumer = rng.choice([10, 11, 12, 13, 14])
        if rng.random() < 0.5:
            p.emit("add", x(consumer), x(rd), x(producer), comment="load-use alu")
        else:
            p.emit("addi", x(consumer), x(rd), rng.randrange(-16, 16), comment="load-use addi")


def emit_random_branch(p: Program, rng: random.Random, idx: int) -> None:
    taken = rng.choice([True, False])
    op = rng.choice(["beq", "bne"])
    label = f"br_{idx}_target"
    r1, r2 = 2, 3
    value = rng.randrange(1, 31)
    p.emit("addi", x(r1), x(0), value, comment="branch operand a")
    if (op == "beq" and taken) or (op == "bne" and not taken):
        p.emit("addi", x(r2), x(0), value, comment="branch operand b equal")
    else:
        p.emit("addi", x(r2), x(0), value + 1, comment="branch operand b different")
    p.emit(op, x(r1), x(r2), label, comment=f"random branch {'taken' if taken else 'not taken'}")
    p.emit("ori", x(30), x(30), 1 << (idx % 10), comment="possible fallthrough flag")
    p.label(label)
    p.emit("xor", x(16), x(16), x(0), comment="branch target/fallthrough join")


def emit_random_jump(p: Program, rng: random.Random, idx: int) -> None:
    if rng.random() < 0.5:
        target = f"jal_{idx}_target"
        p.emit("jal", x(rng.choice([0, 28, 29])), target, comment="random jal")
        p.emit("addi", x(30), x(30), 3, comment="wrong path after jal")
        p.label(target)
        p.emit("addi", x(18), x(18), 1, comment="jal target")
    else:
        target = f"jalr_{idx}_target"
        p.emit("addi", x(5), x(0), ref(target, 1), comment="odd jalr target")
        p.emit("jalr", x(rng.choice([0, 28, 29])), x(5), 0, comment="random jalr")
        p.emit("sw", x(2), x(1), 252, comment="wrong-path store after jalr")
        p.label(target)
        p.emit("addi", x(19), x(19), 1, comment="jalr target")


def emit_load_to_control(p: Program, rng: random.Random, idx: int) -> None:
    if rng.random() < 0.5:
        target = f"load_branch_{idx}_target"
        value = rng.randrange(33, 120)
        offset = 4 * rng.randrange(48, 64)
        p.emit("addi", x(2), x(0), value, comment="load-to-branch data")
        p.emit("sw", x(2), x(1), offset, comment="prepare load-to-branch")
        p.emit("addi", x(3), x(0), value, comment="branch compare")
        p.emit("lw", x(4), x(1), offset, comment="load feeding branch")
        p.emit("beq", x(4), x(3), target, comment="load-to-branch")
        p.emit("sw", x(3), x(1), 248, comment="wrong-path store after load branch")
        p.label(target)
        p.emit("ori", x(30), x(30), 64, comment="load branch reached")
    else:
        target = f"load_jalr_{idx}_target"
        offset = 4 * rng.randrange(64, 80)
        p.emit("addi", x(5), x(0), ref(target, 1), comment="target value")
        p.emit("sw", x(5), x(1), offset, comment="prepare load-to-jalr")
        p.emit("lw", x(5), x(1), offset, comment="load feeding jalr")
        p.emit("jalr", x(0), x(5), 0, comment="load-to-jalr")
        p.emit("sw", x(2), x(1), 244, comment="wrong-path store after load jalr")
        p.label(target)
        p.emit("ori", x(30), x(30), 128, comment="load jalr reached")


def build_program(seed: int, blocks: int) -> Program:
    rng = random.Random(seed)
    p = Program()
    p.emit("addi", x(1), x(0), BASE_ADDR, comment="data base")
    p.emit("addi", x(30), x(0), 0, comment="control signature")
    for reg in range(2, 9):
        p.emit("addi", x(reg), x(0), rng.randrange(-32, 64), comment="random seed reg")
    p.emit("addi", x(8), x(0), 31, comment="shift amount")

    for idx in range(blocks):
        choice = rng.randrange(100)
        if choice < 35:
            emit_random_alu(p, rng)
        elif choice < 55:
            emit_random_load_store(p, rng)
        elif choice < 75:
            emit_random_branch(p, rng, idx)
        elif choice < 90:
            emit_random_jump(p, rng, idx)
        else:
            emit_load_to_control(p, rng, idx)

    done_value = DONE_VALUE_BASE + (seed & 0xFF)
    p.emit("addi", x(9), x(0), done_value, comment="done sentinel value")
    p.emit("sw", x(9), x(1), DONE_OFFSET, comment="done sentinel store")
    return p


def write_program(program: Program, out_dir: Path, seed: int) -> Path:
    out_dir.mkdir(parents=True, exist_ok=True)
    insts = program.instructions()
    words = [assemble(inst, 4 * idx, program.labels) for idx, inst in enumerate(insts)]
    hex_path = out_dir / f"rand_seed_{seed}.hex"
    asm_path = out_dir / f"rand_seed_{seed}.S"
    manifest_path = out_dir / f"rand_seed_{seed}.manifest"

    with hex_path.open("w", encoding="ascii") as f:
        for idx, (word, inst) in enumerate(zip(words, insts)):
            f.write(f"{word:08x}  // {idx:04d} {asm(inst, program.labels)}\n")

    with asm_path.open("w", encoding="ascii") as f:
        f.write("# Auto-generated by tb/gen_randdiff.py\n")
        f.write(".text\n.global _start\n_start:\n")
        for item in program.items:
            if isinstance(item, str):
                f.write(f"{item}:\n")
            else:
                f.write(f"    {asm(item, program.labels)}\n")

    with manifest_path.open("w", encoding="ascii") as f:
        f.write(f"seed={seed}\n")
        f.write(f"instruction_count={len(insts)}\n")
        f.write(f"done_word={DONE_WORD}\n")
        f.write(f"done_value=0x{DONE_VALUE_BASE + (seed & 0xFF):08x}\n")
        f.write(f"hex={hex_path.name}\n")
    return hex_path


def self_test() -> None:
    labels = {"target": 0xAC}
    checks = [
        (enc_i(512, "x0", 0b000, "x1", 0x13), 0x20000093, "addi x1,x0,512"),
        (enc_s(0, "x20", "x1"), 0x0140A023, "sw x20,0(x1)"),
        (enc_b(8, "x3", "x2", 0b000), 0x00310463, "beq x2,x3,+8"),
        (enc_j(8, "x0"), 0x0080006F, "jal x0,+8"),
        (assemble(Inst("jal", ("x0", "target")), 0xA4, labels), 0x0080006F, "jal label"),
    ]
    for actual, expected, name in checks:
        if actual != expected:
            raise SystemExit(f"self-test failed for {name}: got 0x{actual:08x}, expected 0x{expected:08x}")
    print("PASS gen_randdiff self-test")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--count", type=int, default=1)
    parser.add_argument("--blocks", type=int, default=80)
    parser.add_argument("--out-dir", default="verify_randdiff")
    args = parser.parse_args()

    if args.self_test:
        self_test()
        return

    if args.count < 1:
        raise SystemExit("--count must be >= 1")

    out_dir = Path(args.out_dir)
    for seed in range(args.seed, args.seed + args.count):
        program = build_program(seed, args.blocks)
        hex_path = write_program(program, out_dir, seed)
        done_value = DONE_VALUE_BASE + (seed & 0xFF)
        print(f"Generated seed={seed} blocks={args.blocks} hex={hex_path} DONE_WORD={DONE_WORD} DONE_VALUE=0x{done_value:08x}")


if __name__ == "__main__":
    main()
