#!/usr/bin/env python3
from dataclasses import dataclass
import argparse
import itertools
import pathlib
import re
import sys


MASK32 = 0xFFFF_FFFF
OPCODE_JAL = 0x6F
OPCODE_JALR = 0x67


SPIKE_INST_RE = re.compile(
    r"core\s+\d+:\s+0x([0-9a-fA-F]+)\s+\(0x([0-9a-fA-F]+)\)"
)
SPIKE_WB_RE = re.compile(
    r"core\s+\d+:\s+\d+\s+0x([0-9a-fA-F]+)\s+\(0x([0-9a-fA-F]+)\)\s+x(\d+)\s+0x([0-9a-fA-F]+)"
)


@dataclass
class Commit:
    pc: int
    inst: int
    rf_wen: bool
    rf_waddr: int
    rf_wdata: int
    cycle: int = 0


@dataclass
class CompareResult:
    ok: bool
    compared: int
    message: str = ""


def u32(value):
    return value & MASK32


def opcode(inst):
    return inst & 0x7F


def is_link_write_inst(inst):
    return opcode(inst) in (OPCODE_JAL, OPCODE_JALR)


def normalize_pc(pc, base):
    return u32(pc - base)


def normalize_wdata(commit, base):
    if commit.rf_wen and is_link_write_inst(commit.inst):
        return u32(commit.rf_wdata - base)
    return u32(commit.rf_wdata)


def read_rtl_commits(path):
    path = pathlib.Path(path)
    with path.open("r", encoding="utf-8") as f:
        for lineno, raw in enumerate(f, 1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            fields = line.split()
            if len(fields) != 6:
                raise ValueError(f"{path}:{lineno}: expected 6 fields, got {len(fields)}")
            yield Commit(
                cycle=int(fields[0], 0),
                pc=int(fields[1], 16),
                inst=int(fields[2], 16),
                rf_wen=bool(int(fields[3], 0)),
                rf_waddr=int(fields[4], 16),
                rf_wdata=int(fields[5], 16),
            )


def count_rtl_commits(path):
    return sum(1 for _ in read_rtl_commits(path))


def read_spike_commits(path):
    path = pathlib.Path(path)
    pending = None

    def flush_pending():
        nonlocal pending
        if pending is None:
            return None
        out = pending
        pending = None
        return out

    with path.open("r", encoding="utf-8", errors="replace") as f:
        for raw in f:
            line = raw.strip()
            if not line:
                continue

            wb = SPIKE_WB_RE.search(line)
            if wb:
                pc = int(wb.group(1), 16)
                inst = int(wb.group(2), 16)
                waddr = int(wb.group(3), 10)
                wdata = int(wb.group(4), 16)
                if pending is not None and pending.pc == pc and pending.inst == inst:
                    pending.rf_wen = waddr != 0
                    pending.rf_waddr = waddr
                    pending.rf_wdata = u32(wdata) if waddr != 0 else 0
                continue

            inst_match = SPIKE_INST_RE.search(line)
            if inst_match:
                previous = flush_pending()
                if previous is not None:
                    yield previous
                pending = Commit(
                    pc=int(inst_match.group(1), 16),
                    inst=int(inst_match.group(2), 16),
                    rf_wen=False,
                    rf_waddr=0,
                    rf_wdata=0,
                )

    last = flush_pending()
    if last is not None:
        yield last


def skip_commits_before_pc(commits, min_pc):
    for commit in commits:
        if commit.pc >= min_pc:
            yield commit


def compare_commits(rtl, spike, index, rtl_pc_base=0, spike_pc_base=0):
    rtl_pc = normalize_pc(rtl.pc, rtl_pc_base)
    spike_pc = normalize_pc(spike.pc, spike_pc_base)
    if rtl_pc != spike_pc:
        return (
            f"commit {index}: pc mismatch, "
            f"rtl=0x{rtl.pc:08x}/norm=0x{rtl_pc:08x}, "
            f"spike=0x{spike.pc:08x}/norm=0x{spike_pc:08x}"
        )
    if rtl.inst != spike.inst:
        return (
            f"commit {index}: inst mismatch at pc=0x{rtl_pc:08x}, "
            f"rtl=0x{rtl.inst:08x}, spike=0x{spike.inst:08x}"
        )
    if rtl.rf_wen != spike.rf_wen:
        return (
            f"commit {index}: rf_wen mismatch at pc=0x{rtl_pc:08x}, "
            f"rtl={int(rtl.rf_wen)}, spike={int(spike.rf_wen)}"
        )
    if rtl.rf_wen:
        rtl_wdata = normalize_wdata(rtl, rtl_pc_base)
        spike_wdata = normalize_wdata(spike, spike_pc_base)
        if rtl.rf_waddr != spike.rf_waddr or rtl_wdata != spike_wdata:
            return (
                f"commit {index}: writeback mismatch at pc=0x{rtl_pc:08x}, "
                f"rtl=x{rtl.rf_waddr}=0x{u32(rtl.rf_wdata):08x}/norm=0x{rtl_wdata:08x}, "
                f"spike=x{spike.rf_waddr}=0x{u32(spike.rf_wdata):08x}/norm=0x{spike_wdata:08x}"
            )
    return None


def compare_traces(
    rtl_trace,
    spike_log,
    max_commits=0,
    rtl_pc_base=0,
    spike_pc_base=0,
    skip_spike_before_pc_base=False,
):
    rtl_iter = read_rtl_commits(rtl_trace)
    spike_iter = read_spike_commits(spike_log)
    if skip_spike_before_pc_base:
        spike_iter = skip_commits_before_pc(spike_iter, spike_pc_base)
    compared = 0

    for index, pair in enumerate(itertools.zip_longest(rtl_iter, spike_iter), 1):
        rtl, spike = pair
        if max_commits and compared >= max_commits:
            break
        if rtl is None:
            return CompareResult(False, compared, f"spike has extra commit {index}")
        if spike is None:
            return CompareResult(False, compared, f"rtl has extra commit {index}")

        message = compare_commits(rtl, spike, index, rtl_pc_base, spike_pc_base)
        if message is not None:
            return CompareResult(False, compared, message)
        compared += 1

    return CompareResult(True, compared, f"PASS: compared {compared} commits")


def main(argv=None):
    parser = argparse.ArgumentParser(
        description="Compare RTL commit trace against Spike commit log."
    )
    parser.add_argument("--rtl-trace", required=True, help="RTL commit trace file")
    parser.add_argument("--spike-log", required=True, help="Spike -l --log-commits log file")
    parser.add_argument("--max-commits", type=int, default=0, help="optional commit limit")
    parser.add_argument("--rtl-pc-base", default="0x0", help="base address used by RTL trace PCs")
    parser.add_argument("--spike-pc-base", default="0x0", help="base address used by Spike PCs")
    parser.add_argument("--skip-spike-before-pc-base", action="store_true",
                        help="ignore Spike reset ROM commits below --spike-pc-base")
    parser.add_argument("--print-rtl-count", action="store_true",
                        help="print RTL commit count and exit")
    args = parser.parse_args(argv)

    if args.print_rtl_count:
        print(count_rtl_commits(args.rtl_trace))
        return 0

    result = compare_traces(
        args.rtl_trace,
        args.spike_log,
        args.max_commits,
        rtl_pc_base=int(args.rtl_pc_base, 0),
        spike_pc_base=int(args.spike_pc_base, 0),
        skip_spike_before_pc_base=args.skip_spike_before_pc_base,
    )
    print(result.message)
    return 0 if result.ok else 1


if __name__ == "__main__":
    sys.exit(main())
