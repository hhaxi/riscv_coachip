#!/usr/bin/env python3
from dataclasses import dataclass

U32_MASK = 0xFFFFFFFF
MEM_DEPTH_WORDS = 2048
BASE_ADDR = 512
SIG_BASE_ADDR = 768
DONE_ADDR = SIG_BASE_ADDR + 22 * 4
DONE_VALUE = 0x000005A5


@dataclass(frozen=True)
class LabelRef:
    name: str
    addend: int = 0


@dataclass
class Inst:
    op: str
    args: tuple
    comment: str = ""
    pc: int = 0


class Program:
    def __init__(self):
        self.items = []
        self.labels = {}

    def label(self, name):
        self.items.append(("label", name))

    def emit(self, op, *args, comment=""):
        self.items.append(("inst", Inst(op, args, comment)))

    def assign_pcs(self):
        pc = 0
        for kind, obj in self.items:
            if kind == "label":
                self.labels[obj] = pc
            else:
                obj.pc = pc
                pc += 4
        return pc // 4

    def instructions(self):
        return [obj for kind, obj in self.items if kind == "inst"]


def ref(name, addend=0):
    return LabelRef(name, addend)


def x(num):
    return f"x{num}"


def reg_num(r):
    if isinstance(r, int):
        n = r
    else:
        assert r.startswith("x")
        n = int(r[1:])
    if not 0 <= n <= 31:
        raise ValueError(f"bad register {r}")
    return n


def u32(v):
    return v & U32_MASK


def s32(v):
    v &= U32_MASK
    return v - (1 << 32) if v & 0x80000000 else v


def imm_value(imm, labels):
    if isinstance(imm, LabelRef):
        return labels[imm.name] + imm.addend
    return int(imm)


def check_signed(value, bits, what):
    lo = -(1 << (bits - 1))
    hi = (1 << (bits - 1)) - 1
    if not lo <= value <= hi:
        raise ValueError(f"{what}={value} outside signed {bits}-bit range")


def encode_r(funct7, rs2, rs1, funct3, rd):
    return ((funct7 & 0x7F) << 25) | (reg_num(rs2) << 20) | (reg_num(rs1) << 15) | \
           ((funct3 & 0x7) << 12) | (reg_num(rd) << 7) | 0x33


def encode_i(imm, rs1, funct3, rd, opcode):
    check_signed(imm, 12, "i-imm")
    return ((imm & 0xFFF) << 20) | (reg_num(rs1) << 15) | ((funct3 & 0x7) << 12) | \
           (reg_num(rd) << 7) | opcode


def encode_s(imm, rs2, rs1, funct3=0x2):
    check_signed(imm, 12, "s-imm")
    imm12 = imm & 0xFFF
    return ((imm12 >> 5) << 25) | (reg_num(rs2) << 20) | (reg_num(rs1) << 15) | \
           ((funct3 & 0x7) << 12) | ((imm12 & 0x1F) << 7) | 0x23


def encode_b(offset, rs2, rs1, funct3):
    if offset % 2:
        raise ValueError(f"branch offset {offset} is not 2-byte aligned")
    check_signed(offset, 13, "b-offset")
    imm = offset & 0x1FFF
    return (((imm >> 12) & 1) << 31) | (((imm >> 5) & 0x3F) << 25) | \
           (reg_num(rs2) << 20) | (reg_num(rs1) << 15) | ((funct3 & 0x7) << 12) | \
           (((imm >> 1) & 0xF) << 8) | (((imm >> 11) & 1) << 7) | 0x63


def encode_j(offset, rd):
    if offset % 2:
        raise ValueError(f"jal offset {offset} is not 2-byte aligned")
    check_signed(offset, 21, "j-offset")
    imm = offset & 0x1FFFFF
    return (((imm >> 20) & 1) << 31) | (((imm >> 1) & 0x3FF) << 21) | \
           (((imm >> 11) & 1) << 20) | (((imm >> 12) & 0xFF) << 12) | \
           (reg_num(rd) << 7) | 0x6F


def encode(inst, labels):
    op = inst.op
    a = inst.args
    if op == "add":
        return encode_r(0x00, a[2], a[1], 0x0, a[0])
    if op == "sub":
        return encode_r(0x20, a[2], a[1], 0x0, a[0])
    if op == "and":
        return encode_r(0x00, a[2], a[1], 0x7, a[0])
    if op == "or":
        return encode_r(0x00, a[2], a[1], 0x6, a[0])
    if op == "sll":
        return encode_r(0x00, a[2], a[1], 0x1, a[0])
    if op == "srl":
        return encode_r(0x00, a[2], a[1], 0x5, a[0])
    if op == "sra":
        return encode_r(0x20, a[2], a[1], 0x5, a[0])
    if op == "xor":
        return encode_r(0x00, a[2], a[1], 0x4, a[0])
    if op == "addi":
        return encode_i(imm_value(a[2], labels), a[1], 0x0, a[0], 0x13)
    if op == "ori":
        return encode_i(imm_value(a[2], labels), a[1], 0x6, a[0], 0x13)
    if op == "lw":
        return encode_i(imm_value(a[2], labels), a[1], 0x2, a[0], 0x03)
    if op == "jalr":
        return encode_i(imm_value(a[2], labels), a[1], 0x0, a[0], 0x67)
    if op == "sw":
        return encode_s(imm_value(a[2], labels), a[0], a[1])
    if op == "beq":
        return encode_b(labels[a[2]] - inst.pc, a[1], a[0], 0x0)
    if op == "bne":
        return encode_b(labels[a[2]] - inst.pc, a[1], a[0], 0x1)
    if op == "jal":
        return encode_j(labels[a[1]] - inst.pc, a[0])
    raise ValueError(f"unsupported op {op}")


def asm_line(inst, labels):
    op = inst.op
    a = inst.args
    if op in ("add", "sub", "and", "or", "sll", "srl", "sra", "xor"):
        text = f"{op}   {a[0]}, {a[1]}, {a[2]}"
    elif op in ("addi", "ori"):
        imm = imm_value(a[2], labels)
        text = f"{op}  {a[0]}, {a[1]}, {imm}"
    elif op == "lw":
        text = f"lw    {a[0]}, {imm_value(a[2], labels)}({a[1]})"
    elif op == "sw":
        text = f"sw    {a[0]}, {imm_value(a[2], labels)}({a[1]})"
    elif op in ("beq", "bne"):
        text = f"{op}   {a[0]}, {a[1]}, {a[2]}"
    elif op == "jal":
        text = f"jal   {a[0]}, {a[1]}"
    elif op == "jalr":
        text = f"jalr  {a[0]}, {imm_value(a[2], labels)}({a[1]})"
    else:
        raise ValueError(op)
    return f"{text:<34} # {inst.comment}" if inst.comment else text


def hex_comment(inst, labels):
    return asm_line(inst, labels).replace("#", "//")


def simulate(program):
    regs = [0] * 32
    mem = {}
    pc = 0
    inst_by_pc = {inst.pc: inst for inst in program.instructions()}
    dynamic_count = 0

    while dynamic_count < 20000:
        if pc not in inst_by_pc:
            raise RuntimeError(f"PC 0x{pc:08x} left program")
        inst = inst_by_pc[pc]
        op = inst.op
        a = inst.args
        next_pc = pc + 4
        dynamic_count += 1

        if op == "add":
            regs[reg_num(a[0])] = u32(regs[reg_num(a[1])] + regs[reg_num(a[2])])
        elif op == "sub":
            regs[reg_num(a[0])] = u32(regs[reg_num(a[1])] - regs[reg_num(a[2])])
        elif op == "and":
            regs[reg_num(a[0])] = u32(regs[reg_num(a[1])] & regs[reg_num(a[2])])
        elif op == "or":
            regs[reg_num(a[0])] = u32(regs[reg_num(a[1])] | regs[reg_num(a[2])])
        elif op == "xor":
            regs[reg_num(a[0])] = u32(regs[reg_num(a[1])] ^ regs[reg_num(a[2])])
        elif op == "sll":
            regs[reg_num(a[0])] = u32(regs[reg_num(a[1])] << (regs[reg_num(a[2])] & 0x1F))
        elif op == "srl":
            regs[reg_num(a[0])] = u32(regs[reg_num(a[1])] >> (regs[reg_num(a[2])] & 0x1F))
        elif op == "sra":
            regs[reg_num(a[0])] = u32(s32(regs[reg_num(a[1])]) >> (regs[reg_num(a[2])] & 0x1F))
        elif op == "addi":
            regs[reg_num(a[0])] = u32(regs[reg_num(a[1])] + imm_value(a[2], program.labels))
        elif op == "ori":
            imm = imm_value(a[2], program.labels)
            regs[reg_num(a[0])] = u32(regs[reg_num(a[1])] | u32(imm))
        elif op == "lw":
            addr = u32(regs[reg_num(a[1])] + imm_value(a[2], program.labels))
            if addr & 0x3:
                raise RuntimeError(f"unaligned lw at 0x{pc:08x}: 0x{addr:08x}")
            regs[reg_num(a[0])] = mem.get((addr & 0xFFF) >> 2, 0)
        elif op == "sw":
            addr = u32(regs[reg_num(a[1])] + imm_value(a[2], program.labels))
            if addr & 0x3:
                raise RuntimeError(f"unaligned sw at 0x{pc:08x}: 0x{addr:08x}")
            mem[(addr & 0xFFF) >> 2] = regs[reg_num(a[0])]
        elif op == "beq":
            if regs[reg_num(a[0])] == regs[reg_num(a[1])]:
                next_pc = program.labels[a[2]]
        elif op == "bne":
            if regs[reg_num(a[0])] != regs[reg_num(a[1])]:
                next_pc = program.labels[a[2]]
        elif op == "jal":
            regs[reg_num(a[0])] = u32(pc + 4)
            next_pc = program.labels[a[1]]
        elif op == "jalr":
            regs[reg_num(a[0])] = u32(pc + 4)
            next_pc = u32(regs[reg_num(a[1])] + imm_value(a[2], program.labels)) & ~1
        else:
            raise RuntimeError(op)

        regs[0] = 0
        pc = next_pc
        if mem.get(DONE_ADDR >> 2) == DONE_VALUE:
            return regs, mem, dynamic_count

    raise RuntimeError("reference simulation did not reach done sentinel")


def build_program():
    p = Program()
    p.label("_start")

    p.emit("addi", x(1), x(0), BASE_ADDR, comment="data base")
    p.emit("addi", x(0), x(0), 123, comment="x0 write must be ignored")
    p.emit("ori", x(0), x(0), -1, comment="x0 write must still be ignored")
    p.emit("add", x(10), x(0), x(0), comment="x10 = 0 if x0 is hardwired")

    p.emit("addi", x(2), x(0), 1, comment="constant 1")
    p.emit("addi", x(3), x(0), 31, comment="shift amount 31")
    p.emit("sll", x(4), x(2), x(3), comment="0x80000000")
    p.emit("addi", x(5), x(4), -1, comment="0x7fffffff")
    p.emit("add", x(11), x(5), x(2), comment="overflow wrap to 0x80000000")
    p.emit("sub", x(12), x(4), x(2), comment="overflow wrap to 0x7fffffff")
    p.emit("sra", x(13), x(4), x(3), comment="signed shift right negative")
    p.emit("srl", x(14), x(4), x(3), comment="logical shift right negative")
    p.emit("addi", x(6), x(0), 32, comment="shift amount masks to zero")
    p.emit("ori", x(7), x(0), 0x123, comment="positive ORI immediate")
    p.emit("sll", x(15), x(7), x(6), comment="left shift by 32 -> shift by 0")
    p.emit("srl", x(16), x(4), x(6), comment="right shift by 32 -> shift by 0")
    p.emit("addi", x(8), x(0), -1, comment="all ones")
    p.emit("and", x(17), x(8), x(5), comment="and result")
    p.emit("or", x(18), x(5), x(4), comment="or result")
    p.emit("xor", x(19), x(5), x(8), comment="xor result")

    p.emit("addi", x(20), x(0), 5, comment="RAW chain seed")
    p.emit("add", x(20), x(20), x(20), comment="EX/MEM forward")
    p.emit("add", x(20), x(20), x(20), comment="continuous RAW forward")
    p.emit("addi", x(21), x(20), 7, comment="forward into addi")
    p.emit("add", x(22), x(21), x(20), comment="dependent add")
    p.emit("sub", x(23), x(22), x(21), comment="dependent sub")

    p.emit("sw", x(20), x(1), 0, comment="store RAW-chain value")
    p.emit("addi", x(2), x(0), 85, comment="store-data forward source")
    p.emit("sw", x(2), x(1), 4, comment="store data from previous addi")
    p.emit("addi", x(3), x(1), 8, comment="store-address forward source")
    p.emit("sw", x(2), x(3), 0, comment="store address from previous addi")
    p.emit("lw", x(4), x(1), 0, comment="load stored word")
    p.emit("add", x(24), x(4), x(2), comment="load-use hazard into ALU")
    p.emit("lw", x(5), x(1), 4, comment="load for immediate use")
    p.emit("addi", x(25), x(5), 1, comment="load-use hazard into addi")
    p.emit("lw", x(6), x(1), 8, comment="load for store data")
    p.emit("sw", x(6), x(1), 12, comment="load-use hazard into sw data")
    p.emit("lw", x(26), x(1), 12, comment="sw then lw readback")

    p.emit("addi", x(30), x(0), 0, comment="control-flow signature flags")
    p.emit("addi", x(2), x(0), 10, comment="branch operand")
    p.emit("addi", x(3), x(0), 10, comment="branch operand")
    p.emit("beq", x(2), x(3), "beq_taken_ok", comment="beq taken")
    p.emit("ori", x(30), x(30), 1, comment="wrong path after taken beq")
    p.label("beq_taken_ok")
    p.emit("ori", x(30), x(30), 2, comment="taken beq reached")

    p.emit("bne", x(2), x(3), "bne_bad_taken", comment="bne not taken")
    p.emit("ori", x(30), x(30), 4, comment="not-taken bne path")
    p.emit("jal", x(0), "bne_not_taken_ok", comment="skip bne bad block")
    p.label("bne_bad_taken")
    p.emit("ori", x(30), x(30), 8, comment="wrong path for bne not taken")
    p.label("bne_not_taken_ok")

    p.emit("addi", x(4), x(0), 11, comment="unequal branch operand")
    p.emit("bne", x(2), x(4), "bne_taken_ok", comment="bne taken")
    p.emit("ori", x(30), x(30), 16, comment="wrong path after taken bne")
    p.label("bne_taken_ok")
    p.emit("ori", x(30), x(30), 32, comment="taken bne reached")

    p.emit("beq", x(2), x(4), "beq_bad_taken", comment="beq not taken")
    p.emit("ori", x(30), x(30), 64, comment="not-taken beq path")
    p.emit("jal", x(0), "beq_not_taken_ok", comment="skip beq bad block")
    p.label("beq_bad_taken")
    p.emit("ori", x(30), x(30), 128, comment="wrong path for beq not taken")
    p.label("beq_not_taken_ok")

    p.emit("addi", x(2), x(0), 7, comment="branch RAW operand")
    p.emit("addi", x(3), x(0), 7, comment="branch RAW operand from previous inst")
    p.emit("beq", x(2), x(3), "branch_raw_ok", comment="branch depends on fresh addi")
    p.emit("addi", x(30), x(30), 17, comment="wrong path for branch RAW")
    p.label("branch_raw_ok")
    p.emit("ori", x(30), x(30), 512, comment="branch RAW reached")

    p.emit("addi", x(5), x(0), 85, comment="expected loaded value")
    p.emit("lw", x(4), x(1), 4, comment="load before branch")
    p.emit("beq", x(4), x(5), "load_branch_ok", comment="load-use hazard into branch")
    p.emit("addi", x(30), x(30), 19, comment="wrong path for load branch")
    p.label("load_branch_ok")
    p.emit("ori", x(30), x(30), 1024, comment="load branch reached")

    p.emit("addi", x(27), x(0), 0, comment="loop counter")
    p.emit("addi", x(2), x(0), 7, comment="loop limit")
    p.label("loop_bne")
    p.emit("addi", x(27), x(27), 1, comment="loop increment")
    p.emit("bne", x(27), x(2), "loop_bne", comment="taken repeatedly, then not taken")

    p.emit("jal", x(28), "jal_target", comment="jal link and redirect")
    p.label("after_jal")
    p.emit("addi", x(30), x(30), 31, comment="wrong path after jal")
    p.emit("addi", x(30), x(30), 31, comment="wrong path after jal")
    p.label("jal_target")
    p.emit("addi", x(5), x(28), 0, comment="use jal link immediately at target")
    p.emit("addi", x(6), x(0), ref("after_jal"), comment="expected jal link")
    p.emit("beq", x(5), x(6), "jal_link_ok", comment="verify jal PC+4 link")
    p.emit("addi", x(30), x(30), 21, comment="jal link mismatch flag")
    p.label("jal_link_ok")
    p.emit("ori", x(30), x(30), 128, comment="jal target reached")

    p.emit("addi", x(4), x(0), ref("jalr_target", 1), comment="odd jalr target address")
    p.emit("jalr", x(29), x(4), 0, comment="jalr clears bit 0 and writes link")
    p.label("after_jalr")
    p.emit("addi", x(30), x(30), 29, comment="wrong path after jalr")
    p.label("jalr_target")
    p.emit("addi", x(5), x(29), 0, comment="use jalr link immediately")
    p.emit("addi", x(6), x(0), ref("after_jalr"), comment="expected jalr link")
    p.emit("beq", x(5), x(6), "jalr_link_ok", comment="verify jalr PC+4 link")
    p.emit("addi", x(30), x(30), 23, comment="jalr link mismatch flag")
    p.label("jalr_link_ok")
    p.emit("ori", x(30), x(30), 256, comment="jalr target reached")

    p.emit("jal", x(0), "jump_a", comment="first consecutive jump")
    p.emit("addi", x(30), x(30), 3, comment="wrong path after jump")
    p.label("jump_a")
    p.emit("jal", x(0), "jump_b", comment="second consecutive jump")
    p.emit("addi", x(30), x(30), 5, comment="wrong path after jump")
    p.label("jump_b")
    p.emit("addi", x(30), x(30), 9, comment="consecutive jumps reached")

    p.emit("addi", x(31), x(0), 1967, comment="final checked register")
    sig_offset = SIG_BASE_ADDR - BASE_ADDR
    for reg in range(10, 32):
        p.emit("sw", x(reg), x(1), sig_offset + (reg - 10) * 4,
               comment=f"signature store x{reg}")
    p.emit("addi", x(9), x(0), DONE_VALUE, comment="done sentinel value")
    p.emit("sw", x(9), x(1), DONE_ADDR - BASE_ADDR, comment="done sentinel store")

    p.assign_pcs()
    return p


def main():
    program = build_program()
    inst_count = program.assign_pcs()
    words = [encode(inst, program.labels) for inst in program.instructions()]
    regs, mem, dynamic_count = simulate(program)

    with open("stress_code.S", "w", encoding="ascii") as f:
        f.write("# Auto-generated by gen_stress_hex.py\n")
        f.write("# Uses only: add, sub, and, or, sll, srl, sra, xor, ori, addi, lw, sw, beq, bne, jal, jalr\n")
        f.write(".text\n")
        f.write(".global _start\n")
        for kind, obj in program.items:
            if kind == "label":
                f.write(f"{obj}:\n")
            else:
                f.write(f"    {asm_line(obj, program.labels)}\n")

    with open("stress_code.hex", "w", encoding="ascii") as f:
        for inst, word in zip(program.instructions(), words):
            f.write(f"{word:08x}  // {hex_comment(inst, program.labels)}\n")

    with open("stress_expected.vh", "w", encoding="ascii") as f:
        f.write("// Auto-generated by gen_stress_hex.py\n")
        f.write(f"localparam integer STRESS_INSTR_COUNT = {inst_count};\n")
        f.write(f"localparam integer STRESS_REF_DYNAMIC_INSTR = {dynamic_count};\n")
        f.write(f"localparam integer STRESS_SIG_BASE_WORD = {SIG_BASE_ADDR // 4};\n")
        f.write(f"localparam integer STRESS_DONE_WORD = {DONE_ADDR // 4};\n")
        f.write(f"localparam [31:0] STRESS_DONE_VALUE = 32'h{DONE_VALUE:08x};\n")
        f.write("task init_expected_values;\n")
        f.write("    begin\n")
        for reg in range(10, 32):
            f.write(f"        expected_reg[{reg}] = 32'h{regs[reg]:08x};\n")
        f.write("    end\n")
        f.write("endtask\n")

    with open("stress_manifest.txt", "w", encoding="ascii") as f:
        f.write(f"static_instruction_count={inst_count}\n")
        f.write(f"reference_dynamic_instruction_count={dynamic_count}\n")
        f.write(f"signature_base_word={SIG_BASE_ADDR // 4}\n")
        f.write(f"done_word={DONE_ADDR // 4}\n")
        f.write(f"done_value=0x{DONE_VALUE:08x}\n")
        for reg in range(10, 32):
            f.write(f"x{reg}=0x{regs[reg]:08x}\n")
        for reg in range(10, 32):
            word_addr = SIG_BASE_ADDR // 4 + (reg - 10)
            f.write(f"mem[{word_addr}]=0x{mem.get(word_addr, 0):08x}\n")

    print(f"Generated stress_code.hex with {inst_count} instructions")
    print(f"Reference dynamic instruction count: {dynamic_count}")
    print(f"Done sentinel: mem[{DONE_ADDR // 4}] = 0x{DONE_VALUE:08x}")


if __name__ == "__main__":
    main()
