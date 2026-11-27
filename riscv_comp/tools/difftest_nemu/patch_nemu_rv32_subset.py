#!/usr/bin/env python3
import pathlib
import re
import sys


BEGIN = "  /* RTL_DIFFTEST_RV32_SUBSET_BEGIN */"
END = "  /* RTL_DIFFTEST_RV32_SUBSET_END */"

SUBSET = f"""{BEGIN}
  INSTPAT("0000000 ????? ????? 000 ????? 01100 11", add  , R, R(rd) = src1 + src2);
  INSTPAT("0100000 ????? ????? 000 ????? 01100 11", sub  , R, R(rd) = src1 - src2);
  INSTPAT("0000000 ????? ????? 111 ????? 01100 11", and  , R, R(rd) = src1 & src2);
  INSTPAT("0000000 ????? ????? 110 ????? 01100 11", or   , R, R(rd) = src1 | src2);
  INSTPAT("0000000 ????? ????? 100 ????? 01100 11", xor  , R, R(rd) = src1 ^ src2);
  INSTPAT("0000000 ????? ????? 001 ????? 01100 11", sll  , R, R(rd) = src1 << BITS(src2, 4, 0));
  INSTPAT("0000000 ????? ????? 101 ????? 01100 11", srl  , R, R(rd) = src1 >> BITS(src2, 4, 0));
  INSTPAT("0100000 ????? ????? 101 ????? 01100 11", sra  , R, R(rd) = (sword_t)src1 >> BITS(src2, 4, 0));
  INSTPAT("??????? ????? ????? 000 ????? 00100 11", addi , I, R(rd) = src1 + imm);
  INSTPAT("??????? ????? ????? 110 ????? 00100 11", ori  , I, R(rd) = src1 | imm);
  INSTPAT("??????? ????? ????? 010 ????? 00000 11", lw   , I, R(rd) = Mr(src1 + imm, 4));
  INSTPAT("??????? ????? ????? 010 ????? 01000 11", sw   , S, Mw(src1 + imm, 4, src2));
  INSTPAT("??????? ????? ????? 000 ????? 11000 11", beq  , B, if (src1 == src2) s->dnpc = s->pc + imm);
  INSTPAT("??????? ????? ????? 001 ????? 11000 11", bne  , B, if (src1 != src2) s->dnpc = s->pc + imm);
  INSTPAT("??????? ????? ????? ??? ????? 11011 11", jal  , J, R(rd) = s->pc + 4; s->dnpc = s->pc + imm);
  INSTPAT("??????? ????? ????? 000 ????? 11001 11", jalr , I, s->dnpc = (src1 + imm) & ~1u; R(rd) = s->pc + 4);
{END}"""


def patch_inst(inst_path: pathlib.Path) -> bool:
    text = inst_path.read_text(encoding="utf-8")
    text, helper_changed = patch_decode_helpers(text)
    without_subset = remove_existing_subset(text)

    idx = find_invalid_instpat_index(without_subset)
    new_text = without_subset[:idx] + SUBSET + "\n" + without_subset[idx:]

    changed = helper_changed or new_text != text
    if changed:
        inst_path.write_text(new_text, encoding="utf-8")
    return changed


def remove_existing_subset(text: str) -> str:
    begin_idx = text.find(BEGIN)
    if begin_idx < 0:
        return text

    end_idx = text.find(END, begin_idx)
    if end_idx < 0:
        raise RuntimeError(f"found {BEGIN!r} but not {END!r}")

    end_line_idx = text.find("\n", end_idx)
    if end_line_idx < 0:
        end_line_idx = len(text)
    else:
        end_line_idx += 1

    return text[:begin_idx] + text[end_line_idx:]


def find_invalid_instpat_index(text: str) -> int:
    match = re.search(r"^[ \t]*INSTPAT\([^;\n]*INV\(s->pc\)[^;\n]*;\s*$", text, re.M)
    if match:
        return match.start()

    match = re.search(r"^[ \t]*INSTPAT\([^;\n]*,\s*inv\s*,[^;\n]*;\s*$", text, re.M)
    if match:
        return match.start()

    match = re.search(r"^[ \t]*INSTPAT_END\(\);\s*$", text, re.M)
    if match:
        return match.start()

    raise RuntimeError("could not find INSTPAT invalid/default anchor in inst.c")


def patch_decode_helpers(text: str) -> tuple[str, bool]:
    changed = False

    if "TYPE_R" not in text:
        if "TYPE_N," in text:
            text = text.replace("TYPE_N,", "TYPE_N,\n  TYPE_R, TYPE_B, TYPE_J,", 1)
        elif "TYPE_N" in text:
            text = text.replace("TYPE_N", "TYPE_N,\n  TYPE_R, TYPE_B, TYPE_J", 1)
        else:
            raise RuntimeError("could not find TYPE_N in decode type enum")
        changed = True

    if "#define immB()" not in text:
        imm_helpers = (
            "#define immB() do { *imm = SEXT((BITS(i, 31, 31) << 12) | "
            "(BITS(i, 7, 7) << 11) | (BITS(i, 30, 25) << 5) | "
            "(BITS(i, 11, 8) << 1), 13); } while(0)\n"
            "#define immJ() do { *imm = SEXT((BITS(i, 31, 31) << 20) | "
            "(BITS(i, 19, 12) << 12) | (BITS(i, 20, 20) << 11) | "
            "(BITS(i, 30, 21) << 1), 21); } while(0)"
        )
        imm_s_idx = text.find("#define immS()")
        if imm_s_idx < 0:
            raise RuntimeError("could not find immS helper in inst.c")
        imm_s_end = text.find("\n", imm_s_idx)
        if imm_s_end < 0:
            imm_s_end = len(text)
        text = text[: imm_s_end + 1] + imm_helpers + "\n" + text[imm_s_end + 1 :]
        changed = True

    if "case TYPE_R:" not in text:
        type_s_idx = text.find("case TYPE_S:")
        if type_s_idx < 0:
            raise RuntimeError("could not find TYPE_S switch case in inst.c")
        type_s_end = text.find("\n", type_s_idx)
        if type_s_end < 0:
            type_s_end = len(text)
        cases = (
            "    case TYPE_R: src1R(); src2R();         break;\n"
            "    case TYPE_B: src1R(); src2R(); immB(); break;\n"
            "    case TYPE_J:                   immJ(); break;"
        )
        text = text[: type_s_end + 1] + cases + "\n" + text[type_s_end + 1 :]
        changed = True

    return text, changed


def patch_config(config_path: pathlib.Path) -> bool:
    if not config_path.exists():
        return False

    text = config_path.read_text(encoding="utf-8")
    changed = False
    lines = text.splitlines()

    if not any(line == "CONFIG_ISA_riscv32=y" for line in lines):
        lines.append("CONFIG_ISA_riscv32=y")
        changed = True
    if any(line == "CONFIG_ISA_riscv=y" for line in lines):
        lines = ["# CONFIG_ISA_riscv is not set" if line == "CONFIG_ISA_riscv=y" else line for line in lines]
        changed = True

    new_text = "\n".join(lines) + "\n"
    if changed:
        config_path.write_text(new_text, encoding="utf-8")
    return changed


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: patch_nemu_rv32_subset.py /path/to/nemu", file=sys.stderr)
        return 2

    nemu_dir = pathlib.Path(sys.argv[1]).resolve()
    inst_path = nemu_dir / "src" / "isa" / "riscv32" / "inst.c"
    if not inst_path.exists():
        print(f"FAIL: NEMU riscv32 inst.c not found: {inst_path}", file=sys.stderr)
        return 1

    inst_changed = patch_inst(inst_path)
    config_changed = patch_config(nemu_dir / ".config")

    print(f"patched {inst_path}")
    print(f"  instruction subset block: {'updated' if inst_changed else 'already current'}")
    print(f"  .config ISA guard      : {'updated' if config_changed else 'unchanged'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
