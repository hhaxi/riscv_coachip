#!/usr/bin/env python3
from dataclasses import dataclass


MASK32 = 0xFFFF_FFFF


OP_R = 0b0110011
OP_I = 0b0010011
OP_B = 0b1100011
OP_LW = 0b0000011
OP_SW = 0b0100011
OP_JAL = 0b1101111
OP_JALR = 0b1100111


def u32(value):
    return value & MASK32


def s32(value):
    value &= MASK32
    return value - (1 << 32) if value & (1 << 31) else value


def sign_extend(value, bits):
    sign = 1 << (bits - 1)
    return (value & (sign - 1)) - (value & sign)


def bits(value, hi, lo):
    return (value >> lo) & ((1 << (hi - lo + 1)) - 1)


def load_hex_words(path):
    words = {}
    addr = 0
    with open(path, "r", encoding="utf-8") as f:
        for raw in f:
            line = raw.split("//", 1)[0].split("#", 1)[0].strip()
            if not line:
                continue
            for token in line.replace(",", " ").split():
                if token.startswith("@"):
                    addr = int(token[1:], 16)
                    continue
                words[addr] = int(token, 16) & MASK32
                addr += 1
    return words


@dataclass
class Commit:
    pc: int
    inst: int
    rf_wen: bool = False
    rf_waddr: int = 0
    rf_wdata: int = 0
    mem_wen: bool = False
    mem_addr: int = 0
    mem_wdata: int = 0


class RV32I16Ref:
    def __init__(self, program=None):
        self.pc = 0
        self.x = [0] * 32
        self.imem = dict(program or {})
        self.dmem = {}

    def set_data_word(self, word_index, value):
        self.dmem[int(word_index)] = u32(value)

    def fetch(self, pc=None):
        pc = self.pc if pc is None else pc
        return self.imem.get((pc & MASK32) >> 2, 0x00000013)

    def step_inst(self, inst, pc=None):
        pc = self.pc if pc is None else u32(pc)
        opcode = inst & 0x7F
        rd = bits(inst, 11, 7)
        funct3 = bits(inst, 14, 12)
        rs1 = bits(inst, 19, 15)
        rs2 = bits(inst, 24, 20)
        funct7 = bits(inst, 31, 25)
        next_pc = u32(pc + 4)
        commit = Commit(pc=pc, inst=inst)

        def write_reg(reg, value):
            value_u = u32(value)
            if reg != 0:
                self.x[reg] = value_u
                commit.rf_wen = True
                commit.rf_waddr = reg
                commit.rf_wdata = value_u

        if opcode == OP_R:
            shamt = self.x[rs2] & 0x1F
            if funct3 == 0b000 and funct7 == 0b0000000:
                write_reg(rd, self.x[rs1] + self.x[rs2])
            elif funct3 == 0b000 and funct7 == 0b0100000:
                write_reg(rd, self.x[rs1] - self.x[rs2])
            elif funct3 == 0b111 and funct7 == 0b0000000:
                write_reg(rd, self.x[rs1] & self.x[rs2])
            elif funct3 == 0b110 and funct7 == 0b0000000:
                write_reg(rd, self.x[rs1] | self.x[rs2])
            elif funct3 == 0b100 and funct7 == 0b0000000:
                write_reg(rd, self.x[rs1] ^ self.x[rs2])
            elif funct3 == 0b001 and funct7 == 0b0000000:
                write_reg(rd, self.x[rs1] << shamt)
            elif funct3 == 0b101 and funct7 == 0b0000000:
                write_reg(rd, self.x[rs1] >> shamt)
            elif funct3 == 0b101 and funct7 == 0b0100000:
                write_reg(rd, s32(self.x[rs1]) >> shamt)
            else:
                raise ValueError(f"unsupported R instruction 0x{inst:08x}")

        elif opcode == OP_I:
            imm = sign_extend(bits(inst, 31, 20), 12)
            if funct3 == 0b000:
                write_reg(rd, self.x[rs1] + imm)
            elif funct3 == 0b110:
                write_reg(rd, self.x[rs1] | imm)
            else:
                raise ValueError(f"unsupported I instruction 0x{inst:08x}")

        elif opcode == OP_LW:
            imm = sign_extend(bits(inst, 31, 20), 12)
            addr = u32(self.x[rs1] + imm)
            write_reg(rd, self.dmem.get(addr >> 2, 0))

        elif opcode == OP_SW:
            imm = (bits(inst, 31, 25) << 5) | bits(inst, 11, 7)
            imm = sign_extend(imm, 12)
            addr = u32(self.x[rs1] + imm)
            self.dmem[addr >> 2] = u32(self.x[rs2])
            commit.mem_wen = True
            commit.mem_addr = addr
            commit.mem_wdata = u32(self.x[rs2])

        elif opcode == OP_B:
            imm = (
                (bits(inst, 31, 31) << 12)
                | (bits(inst, 7, 7) << 11)
                | (bits(inst, 30, 25) << 5)
                | (bits(inst, 11, 8) << 1)
            )
            imm = sign_extend(imm, 13)
            taken = False
            if funct3 == 0b000:
                taken = self.x[rs1] == self.x[rs2]
            elif funct3 == 0b001:
                taken = self.x[rs1] != self.x[rs2]
            else:
                raise ValueError(f"unsupported B instruction 0x{inst:08x}")
            if taken:
                next_pc = u32(pc + imm)

        elif opcode == OP_JAL:
            imm = (
                (bits(inst, 31, 31) << 20)
                | (bits(inst, 19, 12) << 12)
                | (bits(inst, 20, 20) << 11)
                | (bits(inst, 30, 21) << 1)
            )
            imm = sign_extend(imm, 21)
            write_reg(rd, pc + 4)
            next_pc = u32(pc + imm)

        elif opcode == OP_JALR:
            imm = sign_extend(bits(inst, 31, 20), 12)
            target = u32(self.x[rs1] + imm) & ~1
            write_reg(rd, pc + 4)
            next_pc = target

        else:
            raise ValueError(f"unsupported opcode 0x{opcode:02x} in 0x{inst:08x}")

        self.x[0] = 0
        self.pc = next_pc
        return commit

