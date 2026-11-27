#!/usr/bin/env python3
import argparse
import sys

from rv32i16_ref import RV32I16Ref, load_hex_words, u32


def parse_hex(value):
    return int(value, 0)


def parse_data_init(item):
    if "=" not in item:
        raise argparse.ArgumentTypeError("data init must be WORD_INDEX=VALUE")
    key, value = item.split("=", 1)
    return int(key, 0), int(value, 0)


def iter_trace(path):
    with open(path, "r", encoding="utf-8") as f:
        for lineno, raw in enumerate(f, 1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            fields = line.split()
            if len(fields) != 6:
                raise ValueError(f"{path}:{lineno}: expected 6 fields, got {len(fields)}")
            cycle = int(fields[0], 0)
            pc = int(fields[1], 16)
            inst = int(fields[2], 16)
            rf_wen = bool(int(fields[3], 0))
            rf_waddr = int(fields[4], 16)
            rf_wdata = int(fields[5], 16)
            yield lineno, cycle, pc, inst, rf_wen, rf_waddr, rf_wdata


def main():
    parser = argparse.ArgumentParser(description="Compare RTL commit trace against RV32I16 reference model.")
    parser.add_argument("--program", default="hex/code.hex", help="program hex file")
    parser.add_argument("--trace", default="tools/difftest_lite/commit.trace", help="RTL commit trace")
    parser.add_argument("--data", action="append", type=parse_data_init, default=[],
                        help="initial data word, e.g. --data 35=148")
    parser.add_argument("--max-commits", type=int, default=0, help="optional commit limit")
    args = parser.parse_args()

    ref = RV32I16Ref(load_hex_words(args.program))
    for word_index, value in args.data:
        ref.set_data_word(word_index, value)

    compared = 0
    for lineno, cycle, pc, inst, rf_wen, rf_waddr, rf_wdata in iter_trace(args.trace):
        if args.max_commits and compared >= args.max_commits:
            break

        if ref.pc != pc:
            print(f"FAIL line {lineno}: cycle {cycle}: pc mismatch, ref=0x{ref.pc:08x}, rtl=0x{pc:08x}")
            return 1

        fetched = ref.fetch(pc)
        if fetched != inst:
            print(f"FAIL line {lineno}: cycle {cycle}: inst mismatch at pc=0x{pc:08x}, "
                  f"ref=0x{fetched:08x}, rtl=0x{inst:08x}")
            return 1

        try:
            commit = ref.step_inst(inst, pc)
        except ValueError as exc:
            print(f"FAIL line {lineno}: cycle {cycle}: {exc}")
            return 1

        exp_wen = commit.rf_wen
        exp_waddr = commit.rf_waddr if exp_wen else 0
        exp_wdata = commit.rf_wdata if exp_wen else 0

        if rf_wen != exp_wen:
            print(f"FAIL line {lineno}: cycle {cycle}: rf_wen mismatch at pc=0x{pc:08x}, "
                  f"ref={int(exp_wen)}, rtl={int(rf_wen)}")
            return 1

        if rf_wen and (rf_waddr != exp_waddr or u32(rf_wdata) != exp_wdata):
            print(f"FAIL line {lineno}: cycle {cycle}: writeback mismatch at pc=0x{pc:08x}, "
                  f"ref=x{exp_waddr}=0x{exp_wdata:08x}, "
                  f"rtl=x{rf_waddr}=0x{u32(rf_wdata):08x}")
            return 1

        compared += 1

    print(f"PASS: compared {compared} committed instructions")
    return 0


if __name__ == "__main__":
    sys.exit(main())

