#!/usr/bin/env python3
from dataclasses import dataclass

U32_MASK = 0xFFFFFFFF
MEM_DEPTH_WORDS = 2048
BASE_ADDR = 512
SIG_BASE_ADDR = 896
DONE_ADDR = SIG_BASE_ADDR + 22 * 4
DONE_VALUE = 0x000006CE
WRONG_PATH_WORDS = [
    (BASE_ADDR + 20) // 4,
    (BASE_ADDR + 24) // 4,
    (BASE_ADDR + 28) // 4,
    (BASE_ADDR + 32) // 4,
    (BASE_ADDR + 40) // 4,
    (BASE_ADDR + 44) // 4,
    (BASE_ADDR + 60) // 4,
]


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


def encode_s(imm, rs2, rs1):
    check_signed(imm, 12, "s-imm")
    imm12 = imm & 0xFFF
    return ((imm12 >> 5) << 25) | (reg_num(rs2) << 20) | (reg_num(rs1) << 15) | \
           (0x2 << 12) | ((imm12 & 0x1F) << 7) | 0x23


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
    if op in ("add", "sub", "and", "or", "xor"):
        text = f"{op}   {a[0]}, {a[1]}, {a[2]}"
    elif op in ("addi", "ori"):
        text = f"{op}  {a[0]}, {a[1]}, {imm_value(a[2], labels)}"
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
        elif op == "addi":
            regs[reg_num(a[0])] = u32(regs[reg_num(a[1])] + imm_value(a[2], program.labels))
        elif op == "ori":
            regs[reg_num(a[0])] = u32(regs[reg_num(a[1])] | u32(imm_value(a[2], program.labels)))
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
    p.emit("addi", x(30), x(0), 0, comment="control hazard signature")

    p.emit("addi", x(2), x(0), 10, comment="EX/MEM forwarding producer")
    p.emit("add", x(10), x(2), x(2), comment="EX/MEM RAW consumer: expect 20")

    p.emit("addi", x(3), x(0), 11, comment="MEM/WB forwarding producer")
    p.emit("addi", x(4), x(0), 1, comment="one independent gap")
    p.emit("add", x(11), x(3), x(4), comment="MEM/WB RAW consumer: expect 12")

    p.emit("addi", x(12), x(0), 1, comment="forwarding priority old value")
    p.emit("addi", x(12), x(0), 2, comment="forwarding priority middle value")
    p.emit("addi", x(12), x(0), 3, comment="forwarding priority newest value")
    p.emit("add", x(13), x(12), x(12), comment="must use newest EX/MEM value: expect 6")

    p.emit("addi", x(14), x(0), 5, comment="x0 forwarding filter baseline")
    p.emit("addi", x(0), x(14), 10, comment="attempt to write x0 with non-zero")
    p.emit("add", x(15), x(0), x(14), comment="must not forward x0 garbage: expect 5")
    p.emit("ori", x(0), x(0), -1, comment="attempt to OR x0 to all ones")
    p.emit("add", x(16), x(0), x(0), comment="x0 must still read as zero")

    p.emit("addi", x(5), x(0), 64, comment="load-use memory value")
    p.emit("sw", x(5), x(1), 0, comment="prepare load data")
    p.emit("lw", x(6), x(1), 0, comment="load-use producer")
    p.emit("add", x(17), x(6), x(5), comment="load-use ALU consumer: expect 128")

    p.emit("addi", x(7), x(0), 9, comment="second load-use value")
    p.emit("sw", x(7), x(1), 4, comment="prepare second load")
    p.emit("lw", x(8), x(1), 4, comment="load-use addi producer")
    p.emit("addi", x(18), x(8), 1, comment="load-use addi consumer: expect 10")

    p.emit("lw", x(9), x(1), 0, comment="load for immediate store data")
    p.emit("sw", x(9), x(1), 8, comment="load-use into sw data")
    p.emit("lw", x(19), x(1), 8, comment="read back store data: expect 64")

    p.emit("addi", x(20), x(0), 7, comment="interleaved load-use value A")
    p.emit("sw", x(20), x(1), 12, comment="prepare value A")
    p.emit("addi", x(21), x(0), 3, comment="interleaved load-use value B")
    p.emit("sw", x(21), x(1), 16, comment="prepare value B")
    p.emit("lw", x(22), x(1), 12, comment="interleaved load-use producer A")
    p.emit("add", x(22), x(22), x(20), comment="consumer A plus normal forward: expect 14")
    p.emit("lw", x(23), x(1), 16, comment="interleaved load-use producer B")
    p.emit("add", x(24), x(23), x(22), comment="consumer B plus forwarded x22: expect 17")

    p.emit("addi", x(25), x(0), 33, comment="WB/read alignment producer")
    p.emit("addi", x(4), x(0), 0, comment="gap for RF write/read alignment")
    p.emit("addi", x(4), x(0), 0, comment="gap for RF write/read alignment")
    p.emit("add", x(26), x(25), x(0), comment="same-cycle WB/read or WB bypass: expect 33")

    p.emit("addi", x(2), x(0), 1, comment="beq taken operand")
    p.emit("addi", x(3), x(0), 1, comment="beq taken operand")
    p.emit("beq", x(2), x(3), "beq_flush_ok", comment="taken branch must flush following store")
    p.emit("sw", x(2), x(1), 20, comment="wrong-path store after beq")
    p.label("beq_flush_ok")
    p.emit("ori", x(30), x(30), 1, comment="beq taken reached")

    p.emit("addi", x(3), x(0), 2, comment="bne taken operand")
    p.emit("bne", x(2), x(3), "bne_flush_ok", comment="taken bne must flush following store")
    p.emit("sw", x(3), x(1), 24, comment="wrong-path store after bne")
    p.label("bne_flush_ok")
    p.emit("ori", x(30), x(30), 2, comment="bne taken reached")

    p.emit("jal", x(27), "jal_target", comment="jal link and flush")
    p.label("after_jal")
    p.emit("sw", x(2), x(1), 28, comment="wrong-path store after jal")
    p.label("jal_target")
    p.emit("addi", x(5), x(27), 0, comment="use jal link immediately")
    p.emit("addi", x(6), x(0), ref("after_jal"), comment="expected jal link")
    p.emit("beq", x(5), x(6), "jal_link_ok", comment="jal link check")
    p.emit("ori", x(30), x(30), 256, comment="jal link mismatch flag")
    p.label("jal_link_ok")
    p.emit("ori", x(30), x(30), 4, comment="jal reached")

    p.emit("addi", x(5), x(0), ref("jalr_target", 1), comment="odd jalr target address")
    p.emit("jalr", x(28), x(5), 0, comment="jalr clears bit 0 and writes link")
    p.label("after_jalr")
    p.emit("sw", x(2), x(1), 32, comment="wrong-path store after jalr")
    p.label("jalr_target")
    p.emit("addi", x(6), x(28), 0, comment="use jalr link immediately")
    p.emit("addi", x(7), x(0), ref("after_jalr"), comment="expected jalr link")
    p.emit("beq", x(6), x(7), "jalr_link_ok", comment="jalr link check")
    p.emit("ori", x(30), x(30), 512, comment="jalr link mismatch flag")
    p.label("jalr_link_ok")
    p.emit("ori", x(30), x(30), 8, comment="jalr reached")

    p.emit("addi", x(2), x(0), 77, comment="load-branch nested data")
    p.emit("sw", x(2), x(1), 36, comment="prepare nested load")
    p.emit("addi", x(3), x(0), 77, comment="nested branch comparator")
    p.emit("lw", x(4), x(1), 36, comment="load feeding branch compare")
    p.emit("beq", x(4), x(3), "load_branch_flush_ok", comment="stall then flush wrong-path store")
    p.emit("sw", x(3), x(1), 40, comment="wrong-path store after load-branch")
    p.label("load_branch_flush_ok")
    p.emit("ori", x(30), x(30), 16, comment="load-branch stall/flush reached")

    p.emit("addi", x(29), x(0), 123, comment="combined address/data forwarding seed")
    p.emit("addi", x(5), x(1), 56, comment="store address producer for negative offset")
    p.emit("sw", x(29), x(5), -4, comment="store data MEM/WB and address EX/MEM with negative offset")
    p.emit("lw", x(29), x(1), 52, comment="negative-offset store readback: expect 123")

    p.emit("lw", x(0), x(1), 52, comment="load into x0 must not create forwarded garbage")
    p.emit("add", x(29), x(29), x(0), comment="x0 after load still contributes zero")

    p.emit("addi", x(0), x(0), 1, comment="x0 write before branch must be filtered")
    p.emit("bne", x(0), x(0), "x0_branch_bad", comment="branch must not see a non-zero forwarded x0")
    p.emit("ori", x(30), x(30), 32, comment="x0 branch filter reached")
    p.emit("jal", x(0), "x0_branch_done", comment="skip x0 branch bad block")
    p.label("x0_branch_bad")
    p.emit("ori", x(30), x(30), 1024, comment="x0 branch filter failed flag")
    p.label("x0_branch_done")

    p.emit("beq", x(0), x(0), "flush_load_ok", comment="taken branch must flush following load")
    p.emit("lw", x(29), x(1), 0, comment="wrong-path load after branch")
    p.label("flush_load_ok")
    p.emit("add", x(29), x(29), x(0), comment="flushed load must not alter x29")

    p.emit("jal", x(0), "x0_jal_target", comment="jal x0 must redirect without writing link")
    p.emit("sw", x(2), x(1), 44, comment="wrong-path store after jal x0")
    p.label("x0_jal_target")
    p.emit("add", x(29), x(29), x(0), comment="jal x0 must not make x0 look like link value")

    p.emit("addi", x(5), x(0), ref("loaded_jalr_target", 1), comment="odd jalr target loaded from memory")
    p.emit("sw", x(5), x(1), 48, comment="prepare jalr target value")
    p.emit("lw", x(5), x(1), 48, comment="load-use producer for jalr target")
    p.emit("jalr", x(0), x(5), 0, comment="load-use into jalr target with rd x0")
    p.emit("sw", x(2), x(1), 60, comment="wrong-path store after loaded jalr")
    p.label("loaded_jalr_target")
    p.emit("ori", x(30), x(30), 64, comment="load-use jalr reached")
    p.emit("add", x(29), x(29), x(0), comment="final x29 remains 123")

    p.emit("addi", x(31), x(0), 1997, comment="final checked register")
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

    with open("hazard_code.S", "w", encoding="ascii") as f:
        f.write("# Auto-generated by gen_hazard_hex.py\n")
        f.write("# Targeted pipeline hazard suite: forwarding, x0 filter, load-use, RF WB/read, branch/jump flush.\n")
        f.write(".text\n")
        f.write(".global _start\n")
        for kind, obj in program.items:
            if kind == "label":
                f.write(f"{obj}:\n")
            else:
                f.write(f"    {asm_line(obj, program.labels)}\n")

    with open("hazard_code.hex", "w", encoding="ascii") as f:
        for inst, word in zip(program.instructions(), words):
            f.write(f"{word:08x}  // {asm_line(inst, program.labels).replace('#', '//')}\n")

    with open("hazard_expected.vh", "w", encoding="ascii") as f:
        f.write("// Auto-generated by gen_hazard_hex.py\n")
        f.write(f"localparam integer HAZARD_INSTR_COUNT = {inst_count};\n")
        f.write(f"localparam integer HAZARD_REF_DYNAMIC_INSTR = {dynamic_count};\n")
        f.write(f"localparam integer HAZARD_SIG_BASE_WORD = {SIG_BASE_ADDR // 4};\n")
        f.write(f"localparam integer HAZARD_DONE_WORD = {DONE_ADDR // 4};\n")
        f.write(f"localparam [31:0] HAZARD_DONE_VALUE = 32'h{DONE_VALUE:08x};\n")
        f.write("task init_expected_values;\n")
        f.write("    begin\n")
        for reg in range(10, 32):
            f.write(f"        expected_reg[{reg}] = 32'h{regs[reg]:08x};\n")
        f.write("    end\n")
        f.write("endtask\n\n")
        f.write("task check_wrong_path_words;\n")
        f.write("    begin\n")
        for word in WRONG_PATH_WORDS:
            f.write(f"        check_dmem32({word}, 32'h00000000);\n")
        f.write("    end\n")
        f.write("endtask\n")

    with open("hazard_manifest.txt", "w", encoding="ascii") as f:
        f.write(f"static_instruction_count={inst_count}\n")
        f.write(f"reference_dynamic_instruction_count={dynamic_count}\n")
        f.write(f"signature_base_word={SIG_BASE_ADDR // 4}\n")
        f.write(f"done_word={DONE_ADDR // 4}\n")
        f.write(f"done_value=0x{DONE_VALUE:08x}\n")
        f.write("wrong_path_words=" + ",".join(str(w) for w in WRONG_PATH_WORDS) + "\n")
        for reg in range(10, 32):
            f.write(f"x{reg}=0x{regs[reg]:08x}\n")
        for reg in range(10, 32):
            word_addr = SIG_BASE_ADDR // 4 + (reg - 10)
            f.write(f"mem[{word_addr}]=0x{mem.get(word_addr, 0):08x}\n")
        for word in WRONG_PATH_WORDS:
            f.write(f"wrong_path_mem[{word}]=0x{mem.get(word, 0):08x}\n")

    print(f"Generated hazard_code.hex with {inst_count} instructions")
    print(f"Reference dynamic instruction count: {dynamic_count}")
    print(f"Expected x30 control signature: 0x{regs[30]:08x}")


if __name__ == "__main__":
    main()
