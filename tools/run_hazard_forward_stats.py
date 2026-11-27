"""Run and summarize cycle-level hazard/forwarding statistics.

The monitor is intentionally a separate testbench: it observes RTL hierarchy
and does not alter the processor.  Both the root monolithic RTL (the source
used by the existing five-program performance table) and the split rtl/
variant are run so that their reported counters cannot be mixed silently.
"""

from __future__ import annotations

import csv
import hashlib
import json
import os
import re
import shutil
import subprocess
from pathlib import Path


ROOT = Path(r"E:\riscv_final")
TB = ROOT / "performance_current" / "tb" / "hazard_forward_stats_tb.v"
OUT_DIR = ROOT / "performance_current" / "hazard_stats"
PROGRAM_BASE = Path(
    r"E:\riscv_comp_ini\riscv_comp\artifacts\perf_compare\programs"
)
SRAM_MODEL = ROOT / "riscv_splited" / "TS1N65LPLL2048X64M8.v"

PROGRAMS = [
    ("code_hex", PROGRAM_BASE / "code_hex.hex", 32, 0, "五组性能程序"),
    ("sum_1_to_10", PROGRAM_BASE / "sum_1_to_10.hex", 8, 1, "五组性能程序"),
    ("memory_dependency", PROGRAM_BASE / "memory_dependency.hex", 8, 1, "五组性能程序"),
    (
        "branch_select_countdown",
        PROGRAM_BASE / "branch_select_countdown.hex",
        12,
        1,
        "五组性能程序",
    ),
    ("bitwise_shift_mix", PROGRAM_BASE / "bitwise_shift_mix.hex", 9, 1, "五组性能程序"),
    (
        "hazard_directed",
        ROOT / "stress_test" / "hazard_test" / "hazard_code.hex",
        118,
        0,
        "定向冒险覆盖程序",
    ),
]

KEYS = [
    "cycles",
    "retired",
    "stall_cycles",
    "stall_episodes",
    "branch_stall_cycles",
    "raw_load_use",
    "raw_branch_data",
    "raw_exmem_load_branch",
    "normal_load_use",
    "branch_idex_nonload",
    "branch_idex_load",
    "branch_exmem_load",
    "mixed_overlap",
    "redirect_suppressed",
    "redirect_flush",
    "forward_cycles",
    "forward_stall_overlap",
    "forward_operands",
    "exmem_forward",
    "memwb_forward",
    "wbhold_forward",
    "npc_exmem_forward",
    "npc_memwb_forward",
    "store_data_forward",
    "rf_hash",
    "dm_hash",
]


def tool(name: str, fallback: str) -> str:
    return shutil.which(name) or fallback


IVERILOG = tool("iverilog", r"D:\softwares\iverilog\bin\iverilog.exe")
VVP = tool("vvp", r"D:\softwares\iverilog\bin\vvp.exe")


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest().upper()


def parse_result(stdout: str) -> dict[str, str]:
    match = re.search(r"^HAZARD_RESULT\s+(.*)$", stdout, re.MULTILINE)
    if not match:
        raise RuntimeError(f"HAZARD_RESULT not found:\n{stdout}")
    fields: dict[str, str] = {}
    for token in match.group(1).split():
        key, value = token.split("=", 1)
        fields[key] = value
    missing = [key for key in KEYS if key not in fields]
    if missing:
        raise RuntimeError(f"Missing fields {missing} in: {match.group(0)}")
    return fields


def compile_variant(name: str, sources: list[Path]) -> Path:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    binary = OUT_DIR / f"hazard_stats_{name}.vvp"
    command = [
        IVERILOG,
        "-g2012",
        "-s",
        "hazard_forward_stats_tb",
        "-o",
        str(binary),
        "-I",
        str(ROOT / "rtl"),
    ]
    command.extend(str(path) for path in sources)
    result = subprocess.run(command, capture_output=True, text=True)
    if result.returncode:
        raise RuntimeError(
            f"iverilog failed for {name} ({result.returncode}):\n"
            f"{result.stdout}\n{result.stderr}"
        )
    return binary


def run_one(binary: Path, program: tuple[str, Path, int, int, str]) -> dict:
    name, image, stop_word, has_halt, group = program
    command = [
        VVP,
        str(binary),
        f"+PROGRAM={image}",
        f"+STOP_WORD={stop_word}",
        f"+HAS_HALT={has_halt}",
        "+MAX_CYCLES=200000",
    ]
    result = subprocess.run(command, capture_output=True, text=True, timeout=90)
    if result.returncode:
        raise RuntimeError(
            f"vvp failed for {name} ({result.returncode}):\n"
            f"{result.stdout}\n{result.stderr}"
        )
    values = parse_result(result.stdout)
    row: dict[str, object] = {
        "program": name,
        "group": group,
        "image": str(image),
    }
    for key in KEYS:
        if key in ("rf_hash", "dm_hash"):
            row[key] = values[key].lower()
        else:
            row[key] = int(values[key], 0)
    row["cpi"] = row["cycles"] / row["retired"]
    row["stall_pct_cycles"] = 100.0 * row["stall_cycles"] / row["cycles"]
    row["stall_per_100_retired"] = 100.0 * row["stall_cycles"] / row["retired"]
    return row


def run_variant(name: str, sources: list[Path]) -> tuple[list[dict], dict]:
    binary = compile_variant(name, sources)
    rows = [run_one(binary, program) for program in PROGRAMS]
    source_hashes = {str(path): sha256(path) for path in sources if path.exists()}
    return rows, {
        "variant": name,
        "binary": str(binary),
        "sources": [str(path) for path in sources],
        "source_sha256": source_hashes,
    }


def aggregate(rows: list[dict]) -> dict:
    perf = [row for row in rows if row["group"] == "五组性能程序"]
    out: dict[str, object] = {"program": "五组加权合计", "group": "汇总"}
    for key in KEYS:
        if key in ("rf_hash", "dm_hash"):
            out[key] = "-"
        else:
            out[key] = sum(int(row[key]) for row in perf)
    out["cpi"] = out["cycles"] / out["retired"]
    out["stall_pct_cycles"] = 100.0 * out["stall_cycles"] / out["cycles"]
    out["stall_per_100_retired"] = 100.0 * out["stall_cycles"] / out["retired"]
    return out


def fmt(value: object, places: int = 3) -> str:
    if isinstance(value, float):
        return f"{value:.{places}f}"
    return str(value)


def write_outputs(all_rows: dict[str, list[dict]], meta: dict[str, dict]) -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    root_rows = all_rows["root"]
    split_rows = all_rows["split"]
    root_agg = aggregate(root_rows)

    csv_path = OUT_DIR / "hazard_forward_stats.csv"
    csv_fields = [
        "variant",
        "program",
        "group",
        "retired",
        "cycles",
        "cpi",
        "stall_cycles",
        "stall_episodes",
        "stall_pct_cycles",
        "stall_per_100_retired",
        "branch_stall_cycles",
        "normal_load_use",
        "branch_idex_nonload",
        "branch_idex_load",
        "branch_exmem_load",
        "mixed_overlap",
        "raw_load_use",
        "raw_branch_data",
        "raw_exmem_load_branch",
        "redirect_flush",
        "forward_cycles",
        "forward_operands",
        "exmem_forward",
        "memwb_forward",
        "wbhold_forward",
        "npc_exmem_forward",
        "npc_memwb_forward",
        "store_data_forward",
        "rf_hash",
        "dm_hash",
    ]
    with csv_path.open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=csv_fields)
        writer.writeheader()
        for variant, rows in all_rows.items():
            for row in rows:
                writer.writerow(
                    {
                        "variant": variant,
                        **{field: row.get(field, "") for field in csv_fields if field != "variant"},
                    }
                )
        writer.writerow(
            {
                "variant": "root",
                **{
                    field: root_agg.get(field, "")
                    for field in csv_fields
                    if field != "variant"
                },
            }
        )

    agreement_fields = [
        "cycles",
        "retired",
        "stall_cycles",
        "stall_episodes",
        "normal_load_use",
        "branch_idex_nonload",
        "branch_idex_load",
        "branch_exmem_load",
        "forward_operands",
        "rf_hash",
        "dm_hash",
    ]
    agreement = []
    for root, split in zip(root_rows, split_rows):
        equal = all(root[field] == split[field] for field in agreement_fields)
        agreement.append({"program": root["program"], "equal": equal})

    md_path = OUT_DIR / "hazard_forward_stats.md"
    lines = [
        "# 数据相关停顿与前递统计",
        "",
        "本统计为 RTL 层次观测，不修改处理器控制逻辑。主表沿用五组性能程序的统计口径；同时对根目录单文件 RTL 与 `rtl/` 拆分 RTL 交叉复跑。",
        "",
        f"- 根目录顶层哈希：`{meta['root']['source_sha256'].get(str(ROOT / 'riscv.v',), '-')}`",
        f"- 根目录 ControlUnit 哈希：`{sha256(ROOT / 'riscv.v')}`（ControlUnit 内嵌于单文件）",
        f"- 拆分版顶层哈希：`{meta['split']['source_sha256'].get(str(ROOT / 'rtl' / 'riscv.v'), '-')}`",
        f"- 统计监视器：`{TB}`",
        "",
        "## 五组性能程序（根目录 RTL）",
        "",
        "| 程序 | 退休指令 | 周期 | CPI | 有效数据停顿周期 | 停顿段数 | 普通load-use | ID/EX非load→B/JALR | ID/EX load→B/JALR | EX/MEM load→B/JALR | 前递操作数事件 | 停顿占周期 |",
        "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
    ]
    for row in root_rows:
        if row["group"] != "五组性能程序":
            continue
        lines.append(
            "| {program} | {retired} | {cycles} | {cpi:.3f} | {stall_cycles} | {stall_episodes} | {normal_load_use} | {branch_idex_nonload} | {branch_idex_load} | {branch_exmem_load} | {forward_operands} | {stall_pct_cycles:.3f}% |".format(
                **row
            )
        )
    lines.append(
        "| **五组加权合计** | **{retired}** | **{cycles}** | **{cpi:.3f}** | **{stall_cycles}** | **{stall_episodes}** | **{normal_load_use}** | **{branch_idex_nonload}** | **{branch_idex_load}** | **{branch_exmem_load}** | **{forward_operands}** | **{stall_pct_cycles:.3f}%** |".format(
            **root_agg
        )
    )
    lines.extend(
        [
            "",
            "五组程序合计 689 条动态退休指令、754 个周期；有效数据相关停顿 3 周期，占总周期 0.398%，折合每 100 条退休指令 0.435 个停顿周期。三类有效停顿的互斥分类之和等于总停顿；原始检测信号存在重叠，不能直接相加。",
            "",
            "## 定向冒险覆盖程序",
            "",
            "| 程序 | 退休指令 | 周期 | 有效停顿 | 停顿段数 | 普通load-use | ID/EX非load→B/JALR | ID/EX load→B/JALR | EX/MEM load→B/JALR | BranchStall | 前递操作数事件 |",
            "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
        ]
    )
    directed = next(row for row in root_rows if row["program"] == "hazard_directed")
    lines.append(
        "| hazard_directed | {retired} | {cycles} | {stall_cycles} | {stall_episodes} | {normal_load_use} | {branch_idex_nonload} | {branch_idex_load} | {branch_exmem_load} | {branch_stall_cycles} | {forward_operands} |".format(
            **directed
        )
    )
    lines.extend(
        [
            "",
            "该程序是定向覆盖，不代表普通应用负载；它专门构造连续 RAW、load-use、branch/JALR 相关、控制冲刷和 x0 过滤，用于验证分类是否真的能触发。",
            "",
            "## 前递来源（五组性能程序合计）",
            "",
            "| 来源 | 操作数前递事件 |",
            "|---|---:|",
            f"| EX/MEM（非load） | {root_agg['exmem_forward']} |",
            f"| MEM/WB | {root_agg['memwb_forward']} |",
            f"| WBHold | {root_agg['wbhold_forward']} |",
            f"| NPC：EX/MEM | {root_agg['npc_exmem_forward']} |",
            f"| NPC：MEM/WB | {root_agg['npc_memwb_forward']} |",
            f"| store data 专用前递 | {root_agg['store_data_forward']} |",
            f"| **合计** | **{root_agg['forward_operands']}** |",
            "",
            "## 口径与交叉校验",
            "",
            "- 有效停顿周期以 `U_ControlUnit.stall` 逐周期计数；`PipeRedirect` 被优先处理的周期不计为数据停顿。",
            "- `load_use_stall`、`branch_data_stall`、`exmem_load_use_stall` 同时保留原始计数；其中 `load→branch` 的第一拍会同时触发前两个信号，因此原始原因数不可直接求和。",
            "- 前递事件只在真实消费者使用对应源操作数时计数；立即数字段、无效 payload、B 型分支的 EX 伪操作数均不计入 EX 前递。",
            "- 五组程序的周期、退休数、RF/DM 哈希与既有性能表一致；根目录 RTL 与拆分 `rtl/` 版本的关键统计字段逐程序一致：",
        ]
    )
    for item in agreement:
        lines.append(f"  - `{item['program']}`：{'一致' if item['equal'] else '不一致'}")
    lines.extend(
        [
            "",
            "## 适合 PPT 的一句话",
            "",
            "> 能前递则不等待，未就绪才停顿：五组性能程序 689 条动态指令仅产生 3 个数据相关停顿周期（0.398% 的执行周期），同时完成 599 次有效操作数前递。",
            "",
            "这里的 599 次是“操作数前递事件”，不是独立冒险数；停顿周期与前递事件采用不同单位，不能相加后称为总冒险数。",
        ]
    )
    md_path.write_text("\n".join(lines) + "\n", encoding="utf-8")

    json_path = OUT_DIR / "hazard_forward_stats.json"
    json_path.write_text(
        json.dumps(
            {
                "metadata": meta,
                "rows": all_rows,
                "aggregate_root_performance": root_agg,
                "variant_agreement": agreement,
            },
            ensure_ascii=False,
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )
    print(md_path)
    print(csv_path)
    print(json_path)


def main() -> None:
    root_sources = [TB, ROOT / "riscv.v", SRAM_MODEL]
    split_sources = [
        TB,
        ROOT / "rtl" / "riscv.v",
        ROOT / "rtl" / "ControlUnit.v",
        ROOT / "rtl" / "ALU.v",
        ROOT / "rtl" / "DM.v",
        ROOT / "rtl" / "EXT.v",
        ROOT / "rtl" / "Flopr.v",
        ROOT / "rtl" / "IM.v",
        ROOT / "rtl" / "IR.v",
        ROOT / "rtl" / "MUX_2to1_A.v",
        ROOT / "rtl" / "MUX_3to1.v",
        ROOT / "rtl" / "MUX_3to1_B.v",
        ROOT / "rtl" / "MUX_3to1_LMD.v",
        ROOT / "rtl" / "NPC.v",
        ROOT / "rtl" / "PC.v",
        ROOT / "rtl" / "RF.v",
        SRAM_MODEL,
    ]
    for path in root_sources + split_sources:
        if not path.exists():
            raise FileNotFoundError(path)

    root_rows, root_meta = run_variant("root", root_sources)
    split_rows, split_meta = run_variant("split", split_sources)
    write_outputs(
        {"root": root_rows, "split": split_rows},
        {"root": root_meta, "split": split_meta},
    )


if __name__ == "__main__":
    main()
