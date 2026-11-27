from __future__ import annotations

import csv
import pathlib
import re
import subprocess
import sys
from dataclasses import dataclass


ROOT = pathlib.Path(__file__).resolve().parents[1]
OLD_ROOT = pathlib.Path(r"E:\riscv_comp - 副本 - 副本")
OUT = ROOT / "artifacts" / "perf_compare"
PROGRAM_DIR = OUT / "programs"
TB_DIR = OUT / "tb"
BUILD_DIR = OUT / "build"
LOG_DIR = OUT / "logs"
TABLE_DIR = OUT / "tables"

NOP = "00000013"
HALT = "0000006f"


@dataclass
class Program:
    name: str
    description: str
    hex_path: pathlib.Path
    asm_path: pathlib.Path | None
    source_path: pathlib.Path | None
    stop_word: int
    has_halt: bool
    static_useful: int


PIPELINE_TB = r'''
`timescale 1ns / 1ps

module perf_pipeline_tb;
    reg clk;
    reg rst;
    integer i;
    integer cycles;
    integer retired;
    integer alu_count;
    integer load_count;
    integer store_count;
    integer branch_count;
    integer jump_count;
    integer stop_word;
    integer has_halt;
    integer max_cycles;
    integer commit_word;
    integer stop_event;
    integer j;
    reg [31:0] commit_pc;
    reg [31:0] commit_inst;
    reg [31:0] rf_hash;
    reg [31:0] dm_hash;
    reg [2047:0] program_path;

    localparam [31:0] PERF_NOP = 32'h0000_0013;
    localparam [31:0] PERF_HALT = 32'h0000_006f;

    riscv dut(.clk(clk), .rst(rst));

    always #5 clk = ~clk;

    task count_inst;
        input [31:0] inst;
        begin
            case (inst[6:0])
                7'b0110011, 7'b0010011: alu_count = alu_count + 1;
                7'b0000011: load_count = load_count + 1;
                7'b0100011: store_count = store_count + 1;
                7'b1100011: branch_count = branch_count + 1;
                7'b1101111, 7'b1100111: jump_count = jump_count + 1;
                default: begin end
            endcase
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        cycles = 0;
        retired = 0;
        alu_count = 0;
        load_count = 0;
        store_count = 0;
        branch_count = 0;
        jump_count = 0;
        stop_word = 0;
        has_halt = 0;
        max_cycles = 200000;

        if (!$value$plusargs("PROGRAM=%s", program_path)) begin
            $display("FAIL: missing +PROGRAM");
            $finish_and_return(1);
        end
        if (!$value$plusargs("STOP_WORD=%d", stop_word)) begin
            $display("FAIL: missing +STOP_WORD");
            $finish_and_return(1);
        end
        if (!$value$plusargs("HAS_HALT=%d", has_halt)) begin
            has_halt = 0;
        end
        if (!$value$plusargs("MAX_CYCLES=%d", max_cycles)) begin
            max_cycles = 200000;
        end

        for (i = 0; i < 1024; i = i + 1) begin
            dut.U_IM.memory[i] = PERF_NOP;
            dut.U_DM.memory[i] = 32'h0;
        end
        for (i = 0; i < 32; i = i + 1) begin
            dut.U_RF.register[i] = 32'h0;
        end

        $readmemh(program_path, dut.U_IM.memory);
        #15 rst = 1'b0;
    end

    always @(posedge clk) begin
        if (!rst) begin
            cycles = cycles + 1;
            stop_event = 0;

            if (dut.memwb_valid) begin
                commit_pc = dut.memwb_PCA4 - 32'd4;
                commit_word = commit_pc[11:2];
                commit_inst = dut.U_IM.memory[commit_word];

                if ((has_halt != 0) && (commit_word == stop_word) && (commit_inst == PERF_HALT)) begin
                    stop_event = 1;
                end
                else if ((has_halt == 0) && (commit_word == stop_word)) begin
                    stop_event = 1;
                end

                if ((commit_inst != PERF_NOP) && !((has_halt != 0) && (commit_word == stop_word) && (commit_inst == PERF_HALT))) begin
                    retired = retired + 1;
                    count_inst(commit_inst);
                end

                if (stop_event) begin
                    rf_hash = 32'h1357_9bdf;
                    dm_hash = 32'h2468_ace0;
                    for (j = 0; j < 32; j = j + 1) begin
                        rf_hash = {rf_hash[30:0], rf_hash[31]} ^ dut.U_RF.register[j] ^ j;
                    end
                    for (j = 0; j < 1024; j = j + 1) begin
                        dm_hash = {dm_hash[28:0], dm_hash[31:29]} ^ dut.U_DM.memory[j] ^ j;
                    end
                    $display("PERF_RESULT mode=pipeline cycles=%0d retired=%0d alu=%0d load=%0d store=%0d branch=%0d jump=%0d stop_word=%0d rf_hash=%08x dm_hash=%08x",
                             cycles, retired, alu_count, load_count, store_count, branch_count, jump_count, stop_word, rf_hash, dm_hash);
                    $finish;
                end
            end

            if (cycles >= max_cycles) begin
                $display("PERF_TIMEOUT mode=pipeline cycles=%0d retired=%0d", cycles, retired);
                $finish_and_return(1);
            end
        end
    end
endmodule
'''


MULTICYCLE_TB = r'''
`timescale 1ns / 1ps

module perf_multicycle_tb;
    reg clk;
    reg rst;
    integer i;
    integer cycles;
    integer retired;
    integer alu_count;
    integer load_count;
    integer store_count;
    integer branch_count;
    integer jump_count;
    integer stop_word;
    integer has_halt;
    integer max_cycles;
    integer commit_word;
    integer stop_event;
    integer j;
    reg [31:0] commit_inst;
    reg [31:0] rf_hash;
    reg [31:0] dm_hash;
    reg [2047:0] program_path;

    localparam [31:0] PERF_NOP = 32'h0000_0013;
    localparam [31:0] PERF_HALT = 32'h0000_006f;

    riscv dut(.clk(clk), .rst(rst));

    always #5 clk = ~clk;

    task count_inst;
        input [31:0] inst;
        begin
            case (inst[6:0])
                7'b0110011, 7'b0010011: alu_count = alu_count + 1;
                7'b0000011: load_count = load_count + 1;
                7'b0100011: store_count = store_count + 1;
                7'b1100011: branch_count = branch_count + 1;
                7'b1101111, 7'b1100111: jump_count = jump_count + 1;
                default: begin end
            endcase
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        cycles = 0;
        retired = 0;
        alu_count = 0;
        load_count = 0;
        store_count = 0;
        branch_count = 0;
        jump_count = 0;
        stop_word = 0;
        has_halt = 0;
        max_cycles = 200000;

        if (!$value$plusargs("PROGRAM=%s", program_path)) begin
            $display("FAIL: missing +PROGRAM");
            $finish_and_return(1);
        end
        if (!$value$plusargs("STOP_WORD=%d", stop_word)) begin
            $display("FAIL: missing +STOP_WORD");
            $finish_and_return(1);
        end
        if (!$value$plusargs("HAS_HALT=%d", has_halt)) begin
            has_halt = 0;
        end
        if (!$value$plusargs("MAX_CYCLES=%d", max_cycles)) begin
            max_cycles = 200000;
        end

        for (i = 0; i < 1024; i = i + 1) begin
            dut.U_IM.memory[i] = PERF_NOP;
            dut.U_DM.memory[i] = 32'h0;
        end
        for (i = 0; i < 32; i = i + 1) begin
            dut.U_RF.register[i] = 32'h0;
        end

        $readmemh(program_path, dut.U_IM.memory);
        #15 rst = 1'b0;
    end

    always @(posedge clk) begin
        if (!rst) begin
            cycles = cycles + 1;
            stop_event = 0;

            if (dut.PCWrite) begin
                commit_word = dut.PC[11:2];
                commit_inst = dut.out_ins;

                if ((has_halt != 0) && (commit_word == stop_word) && (commit_inst == PERF_HALT)) begin
                    stop_event = 1;
                end
                else if ((has_halt == 0) && (commit_word == stop_word)) begin
                    stop_event = 1;
                end

                if ((commit_inst != PERF_NOP) && !((has_halt != 0) && (commit_word == stop_word) && (commit_inst == PERF_HALT))) begin
                    retired = retired + 1;
                    count_inst(commit_inst);
                end

                if (stop_event) begin
                    rf_hash = 32'h1357_9bdf;
                    dm_hash = 32'h2468_ace0;
                    for (j = 0; j < 32; j = j + 1) begin
                        rf_hash = {rf_hash[30:0], rf_hash[31]} ^ dut.U_RF.register[j] ^ j;
                    end
                    for (j = 0; j < 1024; j = j + 1) begin
                        dm_hash = {dm_hash[28:0], dm_hash[31:29]} ^ dut.U_DM.memory[j] ^ j;
                    end
                    $display("PERF_RESULT mode=multicycle cycles=%0d retired=%0d alu=%0d load=%0d store=%0d branch=%0d jump=%0d stop_word=%0d rf_hash=%08x dm_hash=%08x",
                             cycles, retired, alu_count, load_count, store_count, branch_count, jump_count, stop_word, rf_hash, dm_hash);
                    $finish;
                end
            end

            if (cycles >= max_cycles) begin
                $display("PERF_TIMEOUT mode=multicycle cycles=%0d retired=%0d", cycles, retired);
                $finish_and_return(1);
            end
        end
    end
endmodule
'''


TINY_PROGRAMS = {
    "sum_1_to_10": (
        "循环累加 1 到 10，并把结果 55 写入数据存储器。",
        """\
i = 1;
end = 11;
sum = 0;
while i != end {
  sum = sum + i;
  i = i + 1;
}
store(100, sum);
halt;
""",
    ),
    "memory_dependency": (
        "包含 store、load 和紧随 load 的消费者，突出 load-use 数据相关。",
        """\
a = 7;
store(160, a);
b = load(160);
c = b + 5;
store(164, c);
d = load(164);
e = d + b;
store(168, e);
halt;
""",
    ),
    "branch_select_countdown": (
        "先进行 if/else 判断，再通过循环递减到目标值，突出控制流。",
        """\
a = 3;
b = 3;
c = 0;
if a == b {
  c = 21;
} else {
  c = 99;
}
d = 4;
while c != d {
  c = c - 1;
}
store(180, c);
halt;
""",
    ),
    "bitwise_shift_mix": (
        "组合位运算和移位运算，形成一个小型 checksum 风格计算。",
        """\
a = 5;
b = 3;
c = a << b;
d = a ^ b;
e = c | d;
f = e >> 1;
g = f & e;
store(200, g);
halt;
""",
    ),
}


def ensure_dirs() -> None:
    for path in (PROGRAM_DIR, TB_DIR, BUILD_DIR, LOG_DIR, TABLE_DIR):
        path.mkdir(parents=True, exist_ok=True)


def extract_hex_words(path: pathlib.Path) -> list[str]:
    words: list[str] = []
    for line in path.read_text(encoding="utf-8", errors="ignore").splitlines():
        line = re.split(r"//|#", line, maxsplit=1)[0].strip()
        if not line:
            continue
        m = re.match(r"([0-9a-fA-F]{8})", line)
        if m:
            words.append(m.group(1).lower())
    return words


def write_sanitized_hex(words: list[str], path: pathlib.Path) -> None:
    path.write_text("\n".join(words) + "\n", encoding="utf-8")


def program_from_hex(name: str, description: str, source_hex: pathlib.Path, asm_path: pathlib.Path | None = None) -> Program:
    words = extract_hex_words(source_hex)
    if not words:
        raise RuntimeError(f"no hex words found in {source_hex}")
    hex_path = PROGRAM_DIR / f"{name}.hex"
    write_sanitized_hex(words, hex_path)
    if asm_path is None:
        copied_asm = PROGRAM_DIR / f"{name}.S"
        copied_asm.write_text(source_hex.read_text(encoding="utf-8", errors="ignore"), encoding="utf-8")
        asm_path = copied_asm
    useful = sum(1 for word in words if word not in (NOP, HALT))
    return Program(name, description, hex_path, asm_path, None, len(words) - 1, words[-1] == HALT, useful)


def compile_tiny_programs() -> list[Program]:
    sys.path.insert(0, str(ROOT / "tools" / "tiny_lang_compiler"))
    import tinycc  # type: ignore

    programs: list[Program] = []
    for name, (description, source) in TINY_PROGRAMS.items():
        source_path = PROGRAM_DIR / f"{name}.tiny"
        hex_path = PROGRAM_DIR / f"{name}.hex"
        asm_path = PROGRAM_DIR / f"{name}.S"
        source_path.write_text(source, encoding="utf-8")
        result = tinycc.compile_source(source)
        hex_path.write_text("\n".join(result.hex_words) + "\n", encoding="utf-8")
        asm_path.write_text(result.asm + "\n", encoding="utf-8")
        words = [word.lower() for word in result.hex_words]
        useful = sum(1 for word in words if word not in (NOP, HALT))
        programs.append(Program(name, description, hex_path, asm_path, source_path, len(words) - 1, words[-1] == HALT, useful))
    return programs


def rtl_files_current() -> list[pathlib.Path]:
    return [p for p in sorted((ROOT / "rtl").glob("*.v")) if p.name not in {"IM_new.v", "DM_new.v"}]


def rtl_files_old() -> list[pathlib.Path]:
    return sorted((OLD_ROOT / "rtl").glob("*.v"))


def as_posix(path: pathlib.Path) -> str:
    return path.resolve().as_posix()


def run_cmd(cmd: list[str], cwd: pathlib.Path, log_path: pathlib.Path | None = None) -> str:
    proc = subprocess.run(cmd, cwd=str(cwd), text=True, capture_output=True)
    text = proc.stdout + proc.stderr
    if log_path is not None:
        log_path.write_text(text, encoding="utf-8", errors="ignore")
    if proc.returncode != 0:
        raise RuntimeError(f"command failed ({proc.returncode}): {' '.join(cmd)}\n{text[-4000:]}")
    return text


def build_tb() -> tuple[pathlib.Path, pathlib.Path]:
    pipe_tb = TB_DIR / "perf_pipeline_tb.v"
    multi_tb = TB_DIR / "perf_multicycle_tb.v"
    pipe_tb.write_text(PIPELINE_TB, encoding="utf-8")
    multi_tb.write_text(MULTICYCLE_TB, encoding="utf-8")
    return pipe_tb, multi_tb


def compile_designs(pipe_tb: pathlib.Path, multi_tb: pathlib.Path) -> tuple[pathlib.Path, pathlib.Path]:
    pipe_vvp = BUILD_DIR / "perf_pipeline.vvp"
    multi_vvp = BUILD_DIR / "perf_multicycle.vvp"

    pipe_cmd = [
        "iverilog",
        "-g2012",
        "-I",
        as_posix(ROOT / "rtl"),
        "-I",
        as_posix(ROOT / "rtl" / "includes"),
        "-o",
        as_posix(pipe_vvp),
        *[as_posix(p) for p in rtl_files_current()],
        as_posix(pipe_tb),
    ]
    multi_cmd = [
        "iverilog",
        "-g2012",
        "-I",
        as_posix(OLD_ROOT / "rtl"),
        "-I",
        as_posix(OLD_ROOT / "rtl" / "includes"),
        "-o",
        as_posix(multi_vvp),
        *[as_posix(p) for p in rtl_files_old()],
        as_posix(multi_tb),
    ]
    run_cmd(pipe_cmd, ROOT, LOG_DIR / "compile_pipeline.log")
    run_cmd(multi_cmd, ROOT, LOG_DIR / "compile_multicycle.log")
    return pipe_vvp, multi_vvp


RESULT_RE = re.compile(
    r"PERF_RESULT\s+mode=(?P<mode>\w+)\s+cycles=(?P<cycles>\d+)\s+retired=(?P<retired>\d+)\s+"
    r"alu=(?P<alu>\d+)\s+load=(?P<load>\d+)\s+store=(?P<store>\d+)\s+branch=(?P<branch>\d+)\s+jump=(?P<jump>\d+)\s+stop_word=(?P<stop_word>\d+)"
    r"\s+rf_hash=(?P<rf_hash>[0-9a-fA-F]+)\s+dm_hash=(?P<dm_hash>[0-9a-fA-F]+)"
)


def run_one(vvp: pathlib.Path, mode: str, program: Program) -> dict[str, int | float | str]:
    log_path = LOG_DIR / f"{program.name}_{mode}.log"
    cmd = [
        "vvp",
        as_posix(vvp),
        f"+PROGRAM={as_posix(program.hex_path)}",
        f"+STOP_WORD={program.stop_word}",
        f"+HAS_HALT={1 if program.has_halt else 0}",
        "+MAX_CYCLES=200000",
    ]
    text = run_cmd(cmd, ROOT, log_path)
    match = RESULT_RE.search(text)
    if not match:
        raise RuntimeError(f"missing PERF_RESULT in {log_path}\n{text[-4000:]}")
    result: dict[str, int | float | str] = {"program": program.name, "mode": mode}
    for key in ("cycles", "retired", "alu", "load", "store", "branch", "jump", "stop_word"):
        result[key] = int(match.group(key))
    result["rf_hash"] = match.group("rf_hash").lower()
    result["dm_hash"] = match.group("dm_hash").lower()
    retired = int(result["retired"])
    cycles = int(result["cycles"])
    result["cpi"] = cycles / retired if retired else 0.0
    return result


def write_tables(programs: list[Program], rows: list[dict[str, int | float | str]]) -> None:
    by_prog: dict[str, dict[str, dict[str, int | float | str]]] = {}
    for row in rows:
        by_prog.setdefault(str(row["program"]), {})[str(row["mode"])] = row

    summary_rows = []
    for program in programs:
        pipe = by_prog[program.name]["pipeline"]
        multi = by_prog[program.name]["multicycle"]
        speedup = float(multi["cycles"]) / float(pipe["cycles"])
        state_match = (pipe["rf_hash"] == multi["rf_hash"]) and (pipe["dm_hash"] == multi["dm_hash"])
        summary_rows.append(
            {
                "program": program.name,
                "description": program.description,
                "state_match": "yes" if state_match else "NO",
                "static_useful_inst": program.static_useful,
                "dynamic_retired_inst": pipe["retired"],
                "pipeline_cycles": pipe["cycles"],
                "pipeline_cpi": f"{float(pipe['cpi']):.3f}",
                "multicycle_cycles": multi["cycles"],
                "multicycle_cpi": f"{float(multi['cpi']):.3f}",
                "speedup_by_cycles": f"{speedup:.3f}",
                "cycle_reduction": f"{(1.0 - float(pipe['cycles']) / float(multi['cycles'])) * 100:.1f}%",
            }
        )

    mix_rows = []
    for program in programs:
        pipe = by_prog[program.name]["pipeline"]
        mix_rows.append(
            {
                "program": program.name,
                "dynamic_retired_inst": pipe["retired"],
                "alu": pipe["alu"],
                "load": pipe["load"],
                "store": pipe["store"],
                "branch": pipe["branch"],
                "jump": pipe["jump"],
            }
        )

    summary_csv = TABLE_DIR / "performance_summary.csv"
    with summary_csv.open("w", newline="", encoding="utf-8-sig") as f:
        writer = csv.DictWriter(f, fieldnames=list(summary_rows[0].keys()))
        writer.writeheader()
        writer.writerows(summary_rows)

    mix_csv = TABLE_DIR / "instruction_mix.csv"
    with mix_csv.open("w", newline="", encoding="utf-8-sig") as f:
        writer = csv.DictWriter(f, fieldnames=list(mix_rows[0].keys()))
        writer.writeheader()
        writer.writerows(mix_rows)

    md = TABLE_DIR / "performance_summary.md"
    lines: list[str] = []
    lines.append("# CPU Performance Comparison\n")
    lines.append("统计口径：cycles 从 reset 释放后的第一个有效时钟开始计数；retired 统计非 NOP、非 halt 的动态提交指令；CPI = cycles / retired。流水线版提交点为 memwb_valid，多周期版完成点为 PCWrite。\n")
    lines.append("## 性能汇总\n")
    headers = ["程序", "说明", "状态一致", "静态有效指令", "动态提交", "流水线周期", "流水线 CPI", "多周期周期", "多周期 CPI", "加速比", "周期减少"]
    lines.append("| " + " | ".join(headers) + " |")
    lines.append("|" + "|".join(["---"] * len(headers)) + "|")
    for row in summary_rows:
        lines.append(
            "| "
            + " | ".join(
                str(row[key])
                for key in [
                    "program",
                    "description",
                    "state_match",
                    "static_useful_inst",
                    "dynamic_retired_inst",
                    "pipeline_cycles",
                    "pipeline_cpi",
                    "multicycle_cycles",
                    "multicycle_cpi",
                    "speedup_by_cycles",
                    "cycle_reduction",
                ]
            )
            + " |"
        )
    lines.append("\n## 动态指令类别统计\n")
    headers2 = ["程序", "动态提交", "ALU/I", "load", "store", "branch", "jump"]
    lines.append("| " + " | ".join(headers2) + " |")
    lines.append("|" + "|".join(["---"] * len(headers2)) + "|")
    for row in mix_rows:
        lines.append(
            "| "
            + " | ".join(
                str(row[key])
                for key in ["program", "dynamic_retired_inst", "alu", "load", "store", "branch", "jump"]
            )
            + " |"
        )
    lines.append("\n## 生成文件\n")
    for program in programs:
        lines.append(f"- `{program.name}`: `{program.hex_path.relative_to(ROOT)}`")
        if program.asm_path:
            lines.append(f"  - asm: `{program.asm_path.relative_to(ROOT)}`")
        if program.source_path:
            lines.append(f"  - source: `{program.source_path.relative_to(ROOT)}`")
    lines.append(f"- CSV: `{summary_csv.relative_to(ROOT)}`, `{mix_csv.relative_to(ROOT)}`\n")
    md.write_text("\n".join(lines), encoding="utf-8-sig")


def main() -> int:
    if not OLD_ROOT.exists():
        raise RuntimeError(f"old CPU root not found: {OLD_ROOT}")
    ensure_dirs()
    programs = [
        program_from_hex("code_hex", "原有 code.hex，覆盖 16 条指令、循环、访存和 jal 跳转。", ROOT / "hex" / "code.hex"),
        *compile_tiny_programs(),
    ]
    pipe_tb, multi_tb = build_tb()
    pipe_vvp, multi_vvp = compile_designs(pipe_tb, multi_tb)
    rows = []
    for program in programs:
        rows.append(run_one(pipe_vvp, "pipeline", program))
        rows.append(run_one(multi_vvp, "multicycle", program))
    write_tables(programs, rows)
    print(TABLE_DIR / "performance_summary.md")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
