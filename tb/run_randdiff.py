#!/usr/bin/env python3
"""Run constrained-random differential tests through riscv_retire_scoreboard_tb."""

from __future__ import annotations

import argparse
import subprocess
from pathlib import Path

import gen_randdiff


def run_cmd(cmd: list[str], cwd: Path) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        cmd,
        cwd=cwd,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        check=False,
    )


def rel_cmd_path(path: Path, root: Path) -> str:
    try:
        return path.relative_to(root).as_posix()
    except ValueError:
        return str(path)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--count", type=int, default=20)
    parser.add_argument("--blocks", type=int, default=80)
    parser.add_argument("--max-cycles", type=int, default=200000)
    parser.add_argument("--out-dir", default="verify_randdiff")
    parser.add_argument("--vvp-name", default="retire_scoreboard_root.vvp")
    args = parser.parse_args()

    if args.count < 1:
        raise SystemExit("--count must be >= 1")

    repo_root = Path(__file__).resolve().parents[1]
    out_dir = Path(args.out_dir)
    if not out_dir.is_absolute():
        out_dir = repo_root / out_dir
    out_dir.mkdir(parents=True, exist_ok=True)

    gen_randdiff.self_test()

    vvp_path = out_dir / args.vvp_name
    compile_log = out_dir / "compile.log"
    compile_cmd = [
        "iverilog",
        "-g2012",
        "-o",
        rel_cmd_path(vvp_path, repo_root),
        "tb/riscv_retire_scoreboard_tb.v",
        "riscv.v",
    ]
    compile_result = run_cmd(compile_cmd, repo_root)
    compile_log.write_text(compile_result.stdout, encoding="utf-8")
    if compile_result.returncode != 0:
        print(f"FAIL compile returncode={compile_result.returncode} log={compile_log}")
        print(compile_result.stdout)
        return compile_result.returncode

    summary_lines = [
        f"seed_start={args.seed}",
        f"count={args.count}",
        f"blocks={args.blocks}",
        f"max_cycles={args.max_cycles}",
        f"vvp={vvp_path}",
        "",
    ]
    failures = 0

    for seed in range(args.seed, args.seed + args.count):
        program = gen_randdiff.build_program(seed, args.blocks)
        hex_path = gen_randdiff.write_program(program, out_dir, seed)
        result_path = out_dir / f"result_seed_{seed}.txt"
        sim_log = out_dir / f"sim_seed_{seed}.log"
        done_value = gen_randdiff.DONE_VALUE_BASE + (seed & 0xFF)
        sim_cmd = [
            "vvp",
            rel_cmd_path(vvp_path, repo_root),
            f"+HEX={rel_cmd_path(hex_path, repo_root)}",
            f"+RESULT={rel_cmd_path(result_path, repo_root)}",
            f"+DONE_WORD={gen_randdiff.DONE_WORD}",
            f"+DONE_VALUE={done_value:08x}",
            f"+MAX_CYCLES={args.max_cycles}",
        ]
        sim_result = run_cmd(sim_cmd, repo_root)
        sim_log.write_text(sim_result.stdout, encoding="utf-8")
        result_text = result_path.read_text(encoding="utf-8").strip() if result_path.exists() else ""
        first_result_line = result_text.splitlines()[0] if result_text else ""
        passed = sim_result.returncode == 0 and first_result_line == "PASS"
        status = "PASS" if passed else "FAIL"
        if not passed:
            failures += 1
        print(f"{status} seed={seed} log={sim_log} result={result_path}")
        summary_lines.append(
            f"{status} seed={seed} returncode={sim_result.returncode} result={result_text!r} log={sim_log}"
        )

    summary_path = out_dir / "summary.txt"
    summary_lines.append("")
    summary_lines.append(f"failures={failures}")
    summary_path.write_text("\n".join(summary_lines) + "\n", encoding="utf-8")

    if failures:
        print(f"FAIL randdiff failures={failures} summary={summary_path}")
        return 1
    print(f"PASS randdiff count={args.count} summary={summary_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
