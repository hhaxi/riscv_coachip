from __future__ import annotations

import csv
import re
from pathlib import Path

from docx import Document
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[1]
RESULT_DIR = ROOT / "tools" / "difftest_nemu" / "results" / "20260504_234304"
MANIFEST = ROOT / "tools" / "difftest_nemu" / "programs" / "manifest.csv"
OUT = ROOT / "artifacts" / "NEMU_Difftest测试报告.docx"


def set_run_font(run, font_name: str = "宋体", size: float | None = None, bold: bool | None = None) -> None:
    run.font.name = font_name
    run._element.rPr.rFonts.set(qn("w:eastAsia"), font_name)
    if size is not None:
        run.font.size = Pt(size)
    if bold is not None:
        run.bold = bold


def shade_cell(cell, fill: str) -> None:
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), fill)
    tc_pr.append(shd)


def set_cell_margins(cell, top=90, start=110, bottom=90, end=110) -> None:
    tc_pr = cell._tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for key, value in [("top", top), ("start", start), ("bottom", bottom), ("end", end)]:
        node = tc_mar.find(qn(f"w:{key}"))
        if node is None:
            node = OxmlElement(f"w:{key}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def set_cell_text(cell, text: str, bold=False, align="left", size=9.2, color: str | None = None) -> None:
    cell.text = ""
    p = cell.paragraphs[0]
    p.alignment = {
        "left": WD_ALIGN_PARAGRAPH.LEFT,
        "center": WD_ALIGN_PARAGRAPH.CENTER,
        "right": WD_ALIGN_PARAGRAPH.RIGHT,
    }[align]
    p.paragraph_format.line_spacing = 1.12
    p.paragraph_format.space_after = Pt(0)
    run = p.add_run(text)
    set_run_font(run, "宋体", size, bold)
    if color is not None:
        run.font.color.rgb = RGBColor.from_string(color)
    cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
    set_cell_margins(cell)


def style_table(table, widths_cm: list[float] | None = None, header_fill="DCEBF7") -> None:
    table.style = "Table Grid"
    table.autofit = False
    if widths_cm:
        for row in table.rows:
            for idx, width in enumerate(widths_cm):
                row.cells[idx].width = Cm(width)
    for idx, row in enumerate(table.rows):
        for cell in row.cells:
            set_cell_margins(cell)
            if idx == 0:
                shade_cell(cell, header_fill)
                for p in cell.paragraphs:
                    for r in p.runs:
                        r.bold = True


def add_para(doc: Document, text: str, indent=True, size=10.5) -> None:
    p = doc.add_paragraph()
    p.paragraph_format.line_spacing = 1.25
    p.paragraph_format.space_after = Pt(5)
    if indent:
        p.paragraph_format.first_line_indent = Pt(21)
    run = p.add_run(text)
    set_run_font(run, "宋体", size)


def add_code(doc: Document, text: str) -> None:
    table = doc.add_table(rows=1, cols=1)
    style_table(table, [15.5], header_fill="F2F5F7")
    cell = table.rows[0].cells[0]
    shade_cell(cell, "F6F8FA")
    cell.text = ""
    for idx, line in enumerate(text.splitlines()):
        p = cell.paragraphs[0] if idx == 0 else cell.add_paragraph()
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.line_spacing = 1.05
        r = p.add_run(line)
        set_run_font(r, "Consolas", 8.7)


def add_callout(doc: Document, title: str, body: str, fill="EAF4F8") -> None:
    table = doc.add_table(rows=1, cols=1)
    style_table(table, [15.5], header_fill=fill)
    cell = table.rows[0].cells[0]
    shade_cell(cell, fill)
    cell.text = ""
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(3)
    r = p.add_run(title)
    set_run_font(r, "黑体", 10.5, True)
    p2 = cell.add_paragraph()
    p2.paragraph_format.line_spacing = 1.18
    p2.paragraph_format.space_after = Pt(0)
    r2 = p2.add_run(body)
    set_run_font(r2, "宋体", 10)


def read_csv(path: Path) -> list[dict[str, str]]:
    with path.open("r", encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def parse_commit_count(log_path: Path) -> int:
    text = log_path.read_text(encoding="utf-8", errors="ignore")
    m = re.search(r"PASS: compared\s+(\d+)\s+commits", text)
    if not m:
        return 0
    return int(m.group(1))


def setup_document(doc: Document) -> None:
    sec = doc.sections[0]
    sec.top_margin = Cm(2.2)
    sec.bottom_margin = Cm(2.0)
    sec.left_margin = Cm(2.45)
    sec.right_margin = Cm(2.25)

    styles = doc.styles
    normal = styles["Normal"]
    normal.font.name = "宋体"
    normal._element.rPr.rFonts.set(qn("w:eastAsia"), "宋体")
    normal.font.size = Pt(10.5)
    normal.paragraph_format.line_spacing = 1.25
    normal.paragraph_format.space_after = Pt(5)

    for name, font, size, color in [
        ("Heading 1", "黑体", 16, "1F4E79"),
        ("Heading 2", "黑体", 13, "1F4E79"),
        ("Heading 3", "黑体", 11.5, "2F6F8F"),
    ]:
        st = styles[name]
        st.font.name = font
        st._element.rPr.rFonts.set(qn("w:eastAsia"), font)
        st.font.size = Pt(size)
        st.font.bold = True
        st.font.color.rgb = RGBColor.from_string(color)
        st.paragraph_format.space_before = Pt(9)
        st.paragraph_format.space_after = Pt(5)


def add_title(doc: Document) -> None:
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(8)
    r = p.add_run("基于 NEMU 的 Difftest 测试报告")
    set_run_font(r, "黑体", 18, True)
    r.font.color.rgb = RGBColor.from_string("173B57")

    p2 = doc.add_paragraph()
    p2.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p2.paragraph_format.space_after = Pt(12)
    r2 = p2.add_run("测试对象：五级流水 RISC-V CPU；结果目录：tools/difftest_nemu/results/20260504_234304")
    set_run_font(r2, "宋体", 9.5)
    r2.font.color.rgb = RGBColor.from_string("566573")


def main() -> None:
    OUT.parent.mkdir(parents=True, exist_ok=True)
    summary_rows = read_csv(RESULT_DIR / "summary.csv")
    manifest_rows = {row["id"]: row for row in read_csv(MANIFEST)}
    coverage_zh = {
        "n00_full_subset_hazard": "16 条指令、RAW、load-use、分支、JAL/JALR 综合覆盖",
        "n01_alu_raw": "算术逻辑、移位、连续 RAW 前递",
        "n02_branch_loop": "后向 bne 循环、前向 beq、jal 跳转",
        "n03_jal_jalr": "jal 跳过错误路径、jalr 目标恢复",
        "n04_load_branch": "访存、load-use、load-branch",
        "n05_load_jalr": "load 相关 jalr 目标与预测关闭路径",
    }
    for row in summary_rows:
        row["commits"] = str(parse_commit_count(ROOT / row["log"]))
        row["coverage"] = coverage_zh.get(row["id"], manifest_rows[row["id"]]["coverage"])
        row["asm"] = manifest_rows[row["id"]]["asm"]
        row["asm_name"] = Path(row["asm"]).name

    pass_count = sum(1 for row in summary_rows if row["result"] == "PASS")
    total_count = len(summary_rows)
    total_commits = sum(int(row["commits"]) for row in summary_rows)

    doc = Document()
    setup_document(doc)
    add_title(doc)

    add_callout(
        doc,
        "测试结论",
        f"本次 NEMU lockstep difftest 共执行 {total_count} 个测试程序，"
        f"{pass_count} 个通过，累计比较 {total_commits} 次有效提交。"
        "测试覆盖基础算术逻辑、移位、访存、RAW 前递、load-use、load-branch、"
        "JAL/JALR 与控制流重定向等场景，未发现 RTL 与参考模型提交级行为不一致。",
    )

    doc.add_heading("1. 测试目的", level=1)
    add_para(
        doc,
        "本章采用基于 NEMU 的差分测试方法，对处理器的提交级行为进行自动化验证。"
        "与只观察波形的方式相比，difftest 能够在每一条有效提交指令处，将 RTL CPU 的 PC、"
        "指令内容、写回寄存器号和写回数据与参考模型进行逐项比较，从而减少人工观察寄存器值"
        "时可能产生的遗漏。",
    )
    add_para(
        doc,
        "本次测试重点验证 16 条指令子集的功能正确性，以及流水线结构中较容易出错的数据冒险"
        "和控制冒险处理。测试结果可以作为功能仿真波形之外的补充证据，说明处理器在最终可见"
        "状态上与成熟参考模型保持一致。",
    )

    doc.add_heading("2. 测试环境与工具", level=1)
    table = doc.add_table(rows=1, cols=2)
    style_table(table, [4.4, 11.1])
    set_cell_text(table.rows[0].cells[0], "项目", True, "center")
    set_cell_text(table.rows[0].cells[1], "说明", True, "center")
    env_rows = [
        ("运行环境", "WSL/Linux 环境"),
        ("RTL 仿真工具", "Verilator，将 Verilog 顶层 riscv 转换为 C++ 仿真模型"),
        ("参考模型", "NEMU riscv32 interpreter shared object"),
        ("测试输入", "tools/difftest_nemu/programs/*.hex"),
        ("结果目录", "tools/difftest_nemu/results/20260504_234304"),
        ("判定依据", "提交级 PC、指令、写回寄存器号和写回数据一致"),
    ]
    for left, right in env_rows:
        row = table.add_row()
        set_cell_text(row.cells[0], left, False, "center")
        set_cell_text(row.cells[1], right)

    doc.add_heading("3. Difftest 框架与对比机制", level=1)
    add_para(
        doc,
        "测试框架采用 Verilator 与 NEMU 锁步执行的方式。测试程序首先以 readmemh hex 格式加载到"
        "RTL 指令存储器，同时以字节镜像形式加载到 NEMU 的内存空间。RTL 每当 MEM/WB 阶段产生"
        "有效提交时，测试框架调用 NEMU 执行一条指令，并立即比较双方的提交结果。",
    )
    add_para(
        doc,
        "由于本设计的 RTL 从 0x00000000 开始取指，而 NEMU 通常从 0x80000000 开始运行，测试框架"
        "对 PC 和落在程序映射区间内的地址型写回值进行归一化处理。这样既可以保持 RTL 原有低地址"
        "取指结构，又能利用 NEMU 的统一内存模型进行参考验证。",
    )

    table = doc.add_table(rows=1, cols=3)
    style_table(table, [4.0, 5.0, 6.5])
    for idx, text in enumerate(["对比项", "来源", "判定方式"]):
        set_cell_text(table.rows[0].cells[idx], text, True, "center")
    compare_rows = [
        ("PC", "RTL memwb_PCA4 - 4；NEMU 当前 PC", "归一化后必须一致"),
        ("指令", "RTL IM 对应 PC 处指令；hex 镜像", "机器码必须一致"),
        ("写回寄存器", "RTL WR；NEMU 执行后寄存器状态", "写回目标寄存器一致"),
        ("写回数据", "RTL WD；NEMU rd 执行后数值", "归一化后数据一致"),
        ("额外寄存器变化", "NEMU 执行前后 GPR", "非目标寄存器不应意外改变"),
    ]
    for row_data in compare_rows:
        row = table.add_row()
        for idx, text in enumerate(row_data):
            set_cell_text(row.cells[idx], text, align="center" if idx == 0 else "left")

    doc.add_heading("4. 测试程序设计", level=1)
    add_para(
        doc,
        "测试程序集按照功能覆盖和风险覆盖两条线设计。功能覆盖关注 16 条指令子集是否均能产生正确"
        "提交结果；风险覆盖则关注流水线设计中的 RAW 前递、load-use 停顿、load-branch 控制、"
        "JAL/JALR 跳转以及预测失败后的恢复逻辑。",
    )
    table = doc.add_table(rows=1, cols=4)
    style_table(table, [3.4, 6.2, 2.2, 3.7])
    for idx, text in enumerate(["测试程序", "测试重点", "周期预算", "汇编文件"]):
        set_cell_text(table.rows[0].cells[idx], text, True, "center")
    for row_data in summary_rows:
        row = table.add_row()
        set_cell_text(row.cells[0], row_data["id"], align="center", size=8.6)
        set_cell_text(row.cells[1], row_data["coverage"], size=8.6)
        set_cell_text(row.cells[2], row_data["cycles"], align="center", size=8.6)
        set_cell_text(row.cells[3], row_data["asm_name"], align="center", size=8.2)

    doc.add_heading("5. 测试运行方法", level=1)
    add_para(
        doc,
        "在 WSL 中进入工程根目录，并指定已经构建好的 NEMU shared object 后运行批量脚本。"
        "脚本会依次调用 run_nemu_difftest.sh，完成 Verilator 构建、程序加载、锁步执行和结果汇总。",
    )
    add_code(
        doc,
        "cd /mnt/e/riscv_comp_ini/riscv_comp\n"
        "NEMU_SO=/home/hhx/riscv_tools/nemu/build/riscv32-nemu-interpreter-so \\\n"
        "bash tools/difftest_nemu/run_suite.sh",
    )
    add_para(
        doc,
        "单个测试程序也可以独立运行，便于定位某类冒险或控制流问题。例如 load-branch 测试可使用"
        "如下命令单独执行。",
    )
    add_code(
        doc,
        "bash tools/difftest_nemu/run_nemu_difftest.sh \\\n"
        "  /home/hhx/riscv_tools/nemu/build/riscv32-nemu-interpreter-so \\\n"
        "  tools/difftest_nemu/programs/n04_load_branch.hex \\\n"
        "  320 0",
    )

    doc.add_page_break()
    doc.add_heading("6. 测试结果", level=1)
    table = doc.add_table(rows=1, cols=4)
    style_table(table, [6.4, 3.0, 3.0, 3.0])
    headers = ["测试程序", "周期预算", "提交数", "结果"]
    for idx, text in enumerate(headers):
        set_cell_text(table.rows[0].cells[idx], text, True, "center")
    for row_data in summary_rows:
        row = table.add_row()
        set_cell_text(row.cells[0], row_data["id"], align="center", size=9.0)
        set_cell_text(row.cells[1], row_data["cycles"], align="center", size=9.0)
        set_cell_text(row.cells[2], row_data["commits"], align="center", size=9.0)
        set_cell_text(row.cells[3], row_data["result"], bold=True, align="center", size=9.2, color="1F7A1F")

    add_para(
        doc,
        "每个测试的详细输出保存在结果目录中的同名 .log 文件中，汇总结果保存在 summary.csv 中。",
        indent=False,
    )

    add_callout(
        doc,
        "汇总结果",
        f"本轮测试共 {total_count} 个测试程序，全部通过；累计比较 {total_commits} 次提交。"
        "结果说明在这些测试覆盖场景下，RTL 的最终提交行为与 NEMU 参考模型一致。",
        fill="E8F5E9",
    )

    doc.add_heading("7. 结果分析", level=1)
    add_para(
        doc,
        "n01_alu_raw 测试覆盖连续算术逻辑和移位操作，且构造了密集 RAW 相关关系。该测试通过说明"
        "ALU 运算结果、EX/MEM 与 MEM/WB 前递路径、寄存器写回选择在连续相关指令中能够保持正确。",
    )
    add_para(
        doc,
        "n02_branch_loop 与 n03_jal_jalr 主要覆盖控制流。前者通过后向 bne 循环和前向 beq 路径检验"
        "静态预测、分支目标计算和预测失败恢复；后者检验 jal 链接值写回、jalr 间接跳转目标计算以及"
        "错误路径指令冲刷。二者均通过，说明当前 PC/NPC 更新和控制冒险处理能保证提交级正确性。",
    )
    add_para(
        doc,
        "n04_load_branch 和 n05_load_jalr 针对同步访存带来的慢速 load 场景。n04 在 load 后立即接"
        "ALU 消费者和分支消费者，验证 load-use 与 load-branch 停顿机制；n05 将 jalr 的目标寄存器"
        "设置为 load 结果，验证 jalr 在 load 相关风险下不进行不可靠预测，而是等待数据稳定后再恢复"
        "正确 PC。两项测试通过说明慢速存储相关冒险控制策略有效。",
    )
    add_para(
        doc,
        "n00_full_subset_hazard 是综合测试程序，覆盖 16 条指令中的算术逻辑、移位、立即数、访存、"
        "分支、jal 和 jalr，并混合多种数据相关和控制相关情况。该测试通过提供了最高层次的综合性"
        "正确性证据。",
    )

    doc.add_heading("8. 问题定位与回归说明", level=1)
    add_para(
        doc,
        "在早期测试中，difftest 曾暴露出两类问题。第一类是后向分支负偏移目标计算异常，表现为"
        "RTL PC 比参考模型多出 0x2000，根因为 B 型立即数在目标地址计算中没有显式扩展到 32 位。"
        "修正后，NPC 模块对 B/J 型偏移均采用显式符号扩展。第二类是 RTL 与 NEMU 地址基址不同导致"
        "load 后 jalr 地址型写回值比较误报，修正后测试框架会对映射程序区间内的地址型写回值进行"
        "统一归一化。修正后重新运行测试集，6 个测试全部通过。",
    )

    doc.add_heading("9. 局限性说明", level=1)
    add_para(
        doc,
        "本次 difftest 主要比较提交级行为，能够高效验证最终可见状态，但不会直接展示流水线内部"
        "每个周期的 stall、flush、forwarding 信号。因此，对于某个具体冒险机制的时序细节，仍需要"
        "结合波形仿真进行观察。另一方面，当前 NEMU 参考模型经过适配后覆盖本设计的 16 条 RISC-V"
        "指令子集，若后续扩展新指令，也需要同步扩展参考模型和测试程序。",
    )

    doc.add_heading("10. 本章小结", level=1)
    add_para(
        doc,
        "基于 NEMU 的 difftest 框架实现了 RTL CPU 与参考模型的自动化锁步验证。测试结果表明，"
        "在本次测试覆盖的指令功能、数据冒险、控制冒险和慢速 load 相关场景下，处理器提交级行为"
        "与 NEMU 保持一致。该框架能够作为后续修改 RTL、调整冒险策略或扩展指令集时的回归测试基础。",
    )

    doc.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
