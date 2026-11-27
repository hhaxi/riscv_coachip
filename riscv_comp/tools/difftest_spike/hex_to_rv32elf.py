#!/usr/bin/env python3
import argparse
import pathlib
import struct
import sys


NOP = 0x00000013
ELF_LOAD_OFFSET = 0x100
EM_RISCV = 243
SHT_NULL = 0
SHT_PROGBITS = 1
SHT_STRTAB = 3
SHF_WRITE = 0x1
SHF_ALLOC = 0x2
SHF_EXECINSTR = 0x4
PF_X = 0x1
PF_W = 0x2
PF_R = 0x4


def align_up(value, alignment):
    return (value + alignment - 1) & ~(alignment - 1)


def strip_comment(line):
    return line.split("//", 1)[0].split("#", 1)[0].strip()


def parse_hex_text(text, fill_word=NOP, pad_words=0):
    words = {}
    index = 0
    for raw in text.splitlines():
        line = strip_comment(raw)
        if not line:
            continue
        for token in line.replace(",", " ").split():
            if token.startswith("@"):
                index = int(token[1:], 16)
                continue
            words[index] = int(token, 16) & 0xFFFF_FFFF
            index += 1

    if not words:
        return b""

    max_index = max(words)
    if pad_words > 0:
        max_index = max(max_index, pad_words - 1)
    out = bytearray()
    for idx in range(max_index + 1):
        out += struct.pack("<I", words.get(idx, fill_word))
    return bytes(out)


def parse_hex_file(path, pad_words=0):
    return parse_hex_text(pathlib.Path(path).read_text(encoding="utf-8"), pad_words=pad_words)


def build_elf32(program, entry=0, vaddr=0):
    ehsize = 52
    phentsize = 32
    phoff = ehsize
    phnum = 1
    phdr_size = phentsize * phnum
    shentsize = 40
    shstrtab = b"\x00.text\x00.shstrtab\x00"
    text_name = 1
    shstrtab_name = 7
    shstrtab_offset = align_up(ELF_LOAD_OFFSET + len(program), 4)
    shoff = align_up(shstrtab_offset + len(shstrtab), 4)
    shnum = 3
    shstrndx = 2
    if ELF_LOAD_OFFSET < ehsize + phdr_size:
        raise ValueError("ELF_LOAD_OFFSET overlaps ELF headers")

    ident = bytearray(16)
    ident[0:4] = b"\x7fELF"
    ident[4] = 1
    ident[5] = 1
    ident[6] = 1

    elf_header = struct.pack(
        "<16sHHIIIIIHHHHHH",
        bytes(ident),
        2,
        EM_RISCV,
        1,
        entry,
        phoff,
        shoff,
        0,
        ehsize,
        phentsize,
        phnum,
        shentsize,
        shnum,
        shstrndx,
    )

    program_header = struct.pack(
        "<IIIIIIII",
        1,
        ELF_LOAD_OFFSET,
        vaddr,
        vaddr,
        len(program),
        len(program),
        PF_R | PF_W | PF_X,
        0x1000,
    )

    padding = bytes(ELF_LOAD_OFFSET - len(elf_header) - len(program_header))
    before_shstrtab = bytes(shstrtab_offset - ELF_LOAD_OFFSET - len(program))
    before_shdr = bytes(shoff - shstrtab_offset - len(shstrtab))

    null_section = struct.pack("<IIIIIIIIII", SHT_NULL, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    text_section = struct.pack(
        "<IIIIIIIIII",
        text_name,
        SHT_PROGBITS,
        SHF_WRITE | SHF_ALLOC | SHF_EXECINSTR,
        vaddr,
        ELF_LOAD_OFFSET,
        len(program),
        0,
        0,
        4,
        0,
    )
    shstrtab_section = struct.pack(
        "<IIIIIIIIII",
        shstrtab_name,
        SHT_STRTAB,
        0,
        0,
        shstrtab_offset,
        len(shstrtab),
        0,
        0,
        1,
        0,
    )

    return (
        elf_header
        + program_header
        + padding
        + program
        + before_shstrtab
        + shstrtab
        + before_shdr
        + null_section
        + text_section
        + shstrtab_section
    )


def main(argv=None):
    parser = argparse.ArgumentParser(description="Convert readmemh-style hex to a minimal RV32 ELF.")
    parser.add_argument("hex", help="input hex file")
    parser.add_argument("elf", help="output ELF file")
    parser.add_argument("--entry", default="0x0", help="ELF entry address")
    parser.add_argument("--vaddr", default="0x0", help="load virtual address")
    parser.add_argument("--pad-words", type=int, default=0,
                        help="pad program image with NOPs to at least this many words")
    args = parser.parse_args(argv)

    program = parse_hex_file(args.hex, pad_words=args.pad_words)
    elf = build_elf32(program, entry=int(args.entry, 0), vaddr=int(args.vaddr, 0))
    pathlib.Path(args.elf).write_bytes(elf)
    print(f"Wrote {args.elf} ({len(program)} program bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
