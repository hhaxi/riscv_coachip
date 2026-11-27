from __future__ import annotations

import csv
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont
from docx import Document
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor


OUT = Path("artifacts/流水线与多周期CPU对比章节.docx")
PERF_CSV = Path("artifacts/perf_compare/tables/performance_summary.csv")
MIX_CSV = Path("artifacts/perf_compare/tables/instruction_mix.csv")
FIG_DIR = Path("artifacts/pipeline_vs_multicycle_figures")

PROGRAM_LABELS = {
    "code_hex": "code.hex",
    "sum_1_to_10": "sum_loop",
    "memory_dependency": "mem_dep",
    "branch_select_countdown": "br_loop",
    "bitwise_shift_mix": "bit_mix",
}


def load_font(size: int, bold: bool = False):
    candidates = [
        "C:/Windows/Fonts/simhei.ttf" if bold else "C:/Windows/Fonts/simsun.ttc",
        "C:/Windows/Fonts/msyhbd.ttc" if bold else "C:/Windows/Fonts/msyh.ttc",
        "C:/Windows/Fonts/simkai.ttf",
    ]
    for item in candidates:
        p = Path(item)
        if p.exists():
            return ImageFont.truetype(str(p), size=size)
    return ImageFont.load_default()


def draw_box(draw, xy, text, fill, outline="#1F4E79", font=None, text_fill="#1F2630"):
    x1, y1, x2, y2 = xy
    draw.rounded_rectangle(xy, radius=18, fill=fill, outline=outline, width=3)
    font = font or load_font(24, True)
    lines = text.split("\n")
    line_h = font.size + 5 if hasattr(font, "size") else 28
    total_h = line_h * len(lines)
    y = y1 + (y2 - y1 - total_h) / 2
    for line in lines:
        bbox = draw.textbbox((0, 0), line, font=font)
        x = x1 + (x2 - x1 - (bbox[2] - bbox[0])) / 2
        draw.text((x, y), line, fill=text_fill, font=font)
        y += line_h


def draw_arrow(draw, start, end, fill="#4B6475", width=3):
    draw.line([start, end], fill=fill, width=width)
    x1, y1 = start
    x2, y2 = end
    if abs(x2 - x1) >= abs(y2 - y1):
        direction = 1 if x2 >= x1 else -1
        head = [(x2, y2), (x2 - 12 * direction, y2 - 7), (x2 - 12 * direction, y2 + 7)]
    else:
        direction = 1 if y2 >= y1 else -1
        head = [(x2, y2), (x2 - 7, y2 - 12 * direction), (x2 + 7, y2 - 12 * direction)]
    draw.polygon(head, fill=fill)


def draw_multicycle_datapath(path: Path):
    img = Image.new("RGB", (1800, 950), "white")
    draw = ImageDraw.Draw(img)
    title_font = load_font(38, True)
    box_font = load_font(24, True)
    small_font = load_font(21)
    draw.text((70, 45), "多周期 CPU 数据通路示意", fill="#1F4E79", font=title_font)
    draw.text((70, 100), "特点：一条指令在多个周期内复用同一套运算、访存和写回资源", fill="#5A6773", font=small_font)

    boxes = {
        "pc": (80, 220, 270, 340, "PC"),
        "im": (390, 200, 650, 360, "IM\n指令存储器"),
        "ir": (760, 220, 950, 340, "IR\n指令寄存器"),
        "rf": (1080, 190, 1370, 370, "RF\n通用寄存器堆"),
        "alu": (740, 520, 1010, 690, "ALU\n运算/地址计算"),
        "dm": (1120, 520, 1400, 690, "DM\n数据存储器"),
        "mux": (1460, 300, 1690, 450, "WD MUX\n写回选择"),
        "cu": (410, 560, 650, 720, "FSM\n控制器"),
    }
    for _, (x1, y1, x2, y2, text) in boxes.items():
        fill = "#EEF6FB" if text != "FSM\n控制器" else "#F6F1E8"
        draw_box(draw, (x1, y1, x2, y2), text, fill, font=box_font)

    draw_arrow(draw, (270, 280), (390, 280))
    draw_arrow(draw, (650, 280), (760, 280))
    draw_arrow(draw, (950, 280), (1080, 280))
    draw_arrow(draw, (1225, 370), (875, 520))
    draw_arrow(draw, (1010, 605), (1120, 605))
    draw_arrow(draw, (1400, 605), (1575, 450))
    draw_arrow(draw, (1460, 375), (1370, 280))
    draw_arrow(draw, (875, 520), (175, 340))
    draw_arrow(draw, (530, 560), (530, 360), fill="#A36A00")
    draw_arrow(draw, (650, 640), (740, 620), fill="#A36A00")
    draw_arrow(draw, (650, 610), (1080, 330), fill="#A36A00")
    draw.text((705, 760), "单条指令按 IF/ID/EX/MEM/WB 等状态顺序推进，资源复用但吞吐率较低", fill="#5A6773", font=small_font)
    img.save(path)


def draw_pipeline_datapath(path: Path):
    img = Image.new("RGB", (1800, 980), "white")
    draw = ImageDraw.Draw(img)
    title_font = load_font(38, True)
    box_font = load_font(23, True)
    small_font = load_font(21)
    draw.text((70, 45), "五级流水线 CPU 数据通路示意", fill="#1F4E79", font=title_font)
    draw.text((70, 100), "特点：多条指令在 IF、ID、EX、MEM、WB 阶段重叠执行，阶段间用流水寄存器隔离", fill="#5A6773", font=small_font)

    stage_y1, stage_y2 = 210, 660
    stages = [
        (70, 260, "IF\nPC + IM"),
        (380, 570, "ID\nRF + EXT\nControl"),
        (690, 880, "EX\nALU\nBranch Check"),
        (1000, 1190, "MEM\nDM"),
        (1310, 1500, "WB\nWD MUX\nRF Write"),
    ]
    for x1, x2, label in stages:
        draw.rounded_rectangle((x1, stage_y1, x2, stage_y2), radius=20, fill="#EEF6FB", outline="#1F4E79", width=3)
        draw_box(draw, (x1 + 25, 330, x2 - 25, 535), label, "#FFFFFF", font=box_font)

    regs = [
        (300, 245, 340, 630, "IF/ID"),
        (610, 245, 650, 630, "ID/EX"),
        (920, 245, 960, 630, "EX/MEM"),
        (1230, 245, 1270, 630, "MEM/WB"),
    ]
    for x1, y1, x2, y2, text in regs:
        draw.rounded_rectangle((x1, y1, x2, y2), radius=12, fill="#F6F1E8", outline="#A36A00", width=3)
        chars = "\n".join(list(text))
        bbox = draw.textbbox((0, 0), chars, font=small_font)
        draw.text((x1 + (x2 - x1 - (bbox[2] - bbox[0])) / 2, y1 + 35), chars, fill="#5C3D00", font=small_font)

    for x in [260, 340, 570, 650, 880, 960, 1190, 1270]:
        draw_arrow(draw, (x, 445), (x + 35, 445))

    draw.rounded_rectangle((760, 720, 1140, 850), radius=20, fill="#F5F7FA", outline="#5A6773", width=3)
    draw.text((800, 755), "forwarding / stall / flush\nvalid 位控制错误路径提交", fill="#1F2630", font=small_font)
    draw_arrow(draw, (1240, 720), (800, 650), fill="#7E5A9B")
    draw_arrow(draw, (1120, 720), (820, 650), fill="#7E5A9B")
    draw_arrow(draw, (850, 720), (510, 650), fill="#7E5A9B")
    draw.text((1010, 875), "旁路与冒险控制使流水线保持正确性", fill="#5A6773", font=small_font)
    img.save(path)


def set_font(run, name="宋体", size=10.5, color=None, bold=False):
    run.font.name = name
    run._element.rPr.rFonts.set(qn("w:eastAsia"), name)
    run.font.size = Pt(size)
    run.bold = bold
    if color:
        run.font.color.rgb = RGBColor.from_string(color)


def shade_cell(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), fill)
    tc_pr.append(shd)


def set_cell_margins(cell, top=90, start=110, bottom=90, end=110):
    tc_pr = cell._tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for key, val in [("top", top), ("start", start), ("bottom", bottom), ("end", end)]:
        node = tc_mar.find(qn(f"w:{key}"))
        if node is None:
            node = OxmlElement(f"w:{key}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(val))
        node.set(qn("w:type"), "dxa")


def set_cell_text(cell, text, bold=False, align="left", size=8.8):
    cell.text = ""
    p = cell.paragraphs[0]
    p.alignment = {
        "left": WD_ALIGN_PARAGRAPH.LEFT,
        "center": WD_ALIGN_PARAGRAPH.CENTER,
        "right": WD_ALIGN_PARAGRAPH.RIGHT,
    }[align]
    p.paragraph_format.line_spacing = 1.12
    run = p.add_run(str(text))
    set_font(run, "宋体", size, bold=bold)
    cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
    set_cell_margins(cell)


def style_table(table, widths):
    table.style = "Table Grid"
    table.autofit = False
    for row in table.rows:
        for idx, width in enumerate(widths):
            row.cells[idx].width = Cm(width)
            set_cell_margins(row.cells[idx])


def style_doc(doc):
    section = doc.sections[0]
    section.top_margin = Cm(2.2)
    section.bottom_margin = Cm(2.0)
    section.left_margin = Cm(2.45)
    section.right_margin = Cm(2.25)

    normal = doc.styles["Normal"]
    normal.font.name = "宋体"
    normal._element.rPr.rFonts.set(qn("w:eastAsia"), "宋体")
    normal.font.size = Pt(10.5)
    normal.paragraph_format.line_spacing = 1.25
    normal.paragraph_format.space_after = Pt(6)

    for name, size, color, before, after in [
        ("Title", 18, "1F4E79", 0, 10),
        ("Heading 1", 16, "1F4E79", 12, 8),
        ("Heading 2", 13, "1F4E79", 10, 6),
        ("Heading 3", 11.5, "2F6F8F", 8, 4),
    ]:
        st = doc.styles[name]
        st.font.name = "黑体"
        st._element.rPr.rFonts.set(qn("w:eastAsia"), "黑体")
        st.font.size = Pt(size)
        st.font.bold = True
        st.font.color.rgb = RGBColor.from_string(color)
        st.paragraph_format.space_before = Pt(before)
        st.paragraph_format.space_after = Pt(after)


def add_para(doc, text, indent=True):
    p = doc.add_paragraph()
    p.paragraph_format.line_spacing = 1.25
    p.paragraph_format.space_after = Pt(6)
    if indent:
        p.paragraph_format.first_line_indent = Pt(21)
    run = p.add_run(text)
    set_font(run, "宋体", 10.5)
    return p


def add_caption(doc, text):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(4)
    p.paragraph_format.space_after = Pt(7)
    run = p.add_run(text)
    set_font(run, "宋体", 9, color="5A6773")


def add_table(doc, caption, headers, rows, widths, center_cols=None):
    add_caption(doc, caption)
    table = doc.add_table(rows=1, cols=len(headers))
    for idx, header in enumerate(headers):
        set_cell_text(table.rows[0].cells[idx], header, bold=True, align="center", size=9.0)
        shade_cell(table.rows[0].cells[idx], "D9EAF7")
    center_cols = set(center_cols or [])
    for row in rows:
        cells = table.add_row().cells
        for idx, text in enumerate(row):
            align = "center" if idx in center_cols else "left"
            set_cell_text(cells[idx], text, align=align, size=8.5)
    style_table(table, widths)
    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_after = Pt(4)


def add_note_box(doc, title, text):
    table = doc.add_table(rows=1, cols=1)
    style_table(table, [15.2])
    cell = table.rows[0].cells[0]
    shade_cell(cell, "EEF6FB")
    cell.text = ""
    p = cell.paragraphs[0]
    p.paragraph_format.line_spacing = 1.18
    r1 = p.add_run(title + "：")
    set_font(r1, "黑体", 10, color="1F4E79", bold=True)
    r2 = p.add_run(text)
    set_font(r2, "宋体", 10)
    doc.add_paragraph().paragraph_format.space_after = Pt(1)


def read_csv(path: Path):
    with path.open("r", encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))


def build_figures():
    FIG_DIR.mkdir(parents=True, exist_ok=True)
    multi = FIG_DIR / "multicycle_datapath.png"
    pipe = FIG_DIR / "pipeline_datapath.png"
    draw_multicycle_datapath(multi)
    draw_pipeline_datapath(pipe)
    return multi, pipe


def build_doc():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    multi_fig, pipe_fig = build_figures()
    perf_rows = read_csv(PERF_CSV)
    mix_rows = read_csv(MIX_CSV)

    doc = Document()
    style_doc(doc)

    title = doc.add_paragraph(style="Title")
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    title.add_run("五、流水线与多周期 CPU 对比")

    add_note_box(
        doc,
        "章节定位",
        "本章从设计思想、数据通路、执行时序、CPI 与吞吐率、控制方式、冒险处理以及面积时序复杂度等方面，对本设计的五级流水线 CPU 与原多周期 CPU 进行对比，并结合实际仿真数据说明流水线结构带来的性能收益。",
    )

    doc.add_heading("5.1 设计思想对比", level=2)
    add_para(
        doc,
        "多周期 CPU 的核心思想是“单条指令分阶段执行”。处理器在不同周期内依次完成取指、译码、执行、访存和写回等操作，多个阶段复用同一套数据通路资源。"
        "这种结构控制逻辑相对直观，通常由有限状态机根据当前指令类型决定下一状态和本周期控制信号。"
        "由于同一时刻主要服务于一条指令，多周期 CPU 的指令间并行度较低，但单条指令的执行过程清晰，适合作为处理器基本数据通路的教学起点。",
    )
    add_para(
        doc,
        "流水线 CPU 的核心思想是“多条指令重叠执行”。本设计将指令执行过程划分为 IF、ID、EX、MEM、WB 五个阶段，并在阶段之间插入流水寄存器保存数据和控制信息。"
        "当第一条指令进入 ID 阶段时，第二条指令即可进入 IF 阶段；当流水线填满后，理想情况下每个周期都有一条指令完成写回。"
        "因此，流水线并不显著缩短单条指令从取指到写回的总延迟，而是通过提高指令吞吐率来提升整体性能。",
    )
    add_table(
        doc,
        "表 5-1 设计思想对比",
        ["对比项", "多周期 CPU", "五级流水线 CPU"],
        [
            ("执行方式", "一条指令分多个周期完成，各阶段按状态机顺序执行。", "多条指令在不同阶段同时推进，阶段之间通过流水寄存器隔离。"),
            ("资源使用", "同一套 ALU、存储器接口和写回路径在不同周期复用。", "每个周期不同阶段同时工作，需要保存阶段间数据和控制信号。"),
            ("性能目标", "降低单周期数据通路长度，保证每个状态动作简单。", "提高指令吞吐率，使稳定运行时 CPI 接近 1。"),
            ("控制重点", "重点是当前指令处于哪个状态以及下一状态如何转移。", "重点是阶段同步、有效位、数据前递、停顿、冲刷和重定向。"),
        ],
        [3.0, 6.0, 6.0],
    )

    doc.add_heading("5.2 数据通路结构对比", level=2)
    add_para(
        doc,
        "多周期数据通路强调资源复用。PC、IR、RF、ALU、DM 和写回 MUX 等模块按状态机控制依次工作，同一条指令在不同周期使用这些模块。"
        "例如，取指阶段访问 IM，执行阶段使用 ALU，访存阶段访问 DM，写回阶段再通过 MUX 将结果写入寄存器堆。"
        "由于同一周期通常只需要完成当前状态对应的一部分操作，控制关系较集中。",
    )
    doc.add_picture(str(multi_fig), width=Cm(15.2))
    add_caption(doc, "图 5-1 多周期 CPU 数据通路示意")
    add_para(
        doc,
        "流水线数据通路则强调阶段并行。IF 阶段负责 PC 更新和取指，ID 阶段完成指令译码、寄存器读取和立即数扩展，EX 阶段完成 ALU 运算和分支确认，MEM 阶段访问数据存储器，WB 阶段完成结果写回。"
        "为了让不同指令可以同时停留在不同阶段，设计需要在 IF/ID、ID/EX、EX/MEM 和 MEM/WB 之间保存 PC、操作数、寄存器号、控制信号和 valid 信息。",
    )
    doc.add_picture(str(pipe_fig), width=Cm(15.2))
    add_caption(doc, "图 5-2 五级流水线 CPU 数据通路示意")
    add_para(
        doc,
        "从结构复杂度看，流水线版比多周期版增加了更多阶段寄存器和旁路选择路径。"
        "这些结构带来了额外面积和控制复杂度，但也使取指、译码、执行、访存和写回能够在不同指令之间并行发生，是吞吐率提升的根本来源。",
    )

    doc.add_heading("5.3 指令执行时序对比", level=2)
    add_para(
        doc,
        "多周期 CPU 的执行时序以“状态”为基本单位。下一条指令通常需要等当前指令完成并更新 PC 后才能开始取指，因此指令之间几乎没有重叠。"
        "不同类型指令所需状态数不同，例如 R 型和 I 型指令需要取指、译码、执行、写回；lw 还需要访存后再写回；sw、branch 和 jump 则根据是否需要写回决定状态数。",
    )
    add_para(
        doc,
        "流水线 CPU 的执行时序以“阶段”为基本单位。若没有停顿和冲刷，指令每个周期向后推进一级，新指令也可以每个周期进入 IF 阶段。"
        "下表以连续指令为例展示两种结构的时序差异。",
    )
    timing_rows = [
        ("C1", "指令1 IF", "指令1 IF"),
        ("C2", "指令1 ID", "指令1 ID，指令2 IF"),
        ("C3", "指令1 EX", "指令1 EX，指令2 ID，指令3 IF"),
        ("C4", "指令1 MEM 或 WB", "指令1 MEM，指令2 EX，指令3 ID，指令4 IF"),
        ("C5", "指令1 写回或下一条开始", "指令1 WB，指令2 MEM，指令3 EX，指令4 ID，指令5 IF"),
        ("C6", "指令2 IF/ID", "指令2 WB，指令3 MEM，指令4 EX，指令5 ID，指令6 IF"),
        ("C7", "指令2 后续阶段", "流水线稳定推进，理论上每周期完成一条指令"),
    ]
    add_table(doc, "表 5-2 指令执行时序对比", ["周期", "多周期 CPU", "五级流水线 CPU"], timing_rows, [2.0, 5.9, 7.2], center_cols=[0])
    add_para(
        doc,
        "需要注意的是，表中的流水线时序是理想情况。实际运行中，load-use、load-branch、jalr 依赖、分支预测失败等情况会引入气泡；但即使存在这些停顿，多条指令重叠执行仍能显著降低平均 CPI。",
    )

    doc.add_page_break()
    doc.add_heading("5.4 CPI 与吞吐率分析", level=2)
    add_para(
        doc,
        "CPI 表示平均每条指令消耗的时钟周期数。多周期 CPU 的 CPI 主要由指令所需状态数决定，算术指令、访存指令、分支跳转指令对应的周期数不同；程序的平均 CPI 则取决于各类指令在动态执行流中的比例。"
        "流水线 CPU 在理想情况下填满后每个周期提交一条指令，因此理论 CPI 接近 1；实际 CPI 会受到流水线填充、停顿、冲刷和同步存储器访问时序影响。",
    )
    add_para(
        doc,
        "为了得到更直接的对比，本设计使用同一批 hex 程序分别在当前流水线 CPU 和原多周期 CPU 上进行仿真。统计中，流水线版以 MEM/WB 阶段 valid 提交作为指令完成点，多周期版以 PCWrite 作为单条指令完成点；retired 只统计非 NOP、非 halt 的动态指令。"
        "同时比较两版 CPU 运行结束后的寄存器堆和数据存储器哈希值，确保性能数据对应相同的功能结果。",
    )
    perf_table_rows = []
    for r in perf_rows:
        perf_table_rows.append(
            [
                PROGRAM_LABELS.get(r["program"], r["program"]),
                r["dynamic_retired_inst"],
                r["pipeline_cycles"],
                r["pipeline_cpi"],
                r["multicycle_cycles"],
                r["multicycle_cpi"],
                r["speedup_by_cycles"],
                r["cycle_reduction"],
            ]
        )
    add_table(
        doc,
        "表 5-3 两版 CPU 性能测试结果",
        ["程序", "动态提交", "流水线周期", "流水线 CPI", "多周期周期", "多周期 CPI", "加速比", "周期减少"],
        perf_table_rows,
        [3.0, 1.8, 1.8, 1.8, 1.9, 1.9, 1.6, 1.7],
        center_cols=[1, 2, 3, 4, 5, 6, 7],
    )
    add_para(
        doc,
        "从表中可以看出，当前流水线 CPU 在所有测试程序中均明显快于多周期 CPU。原有 code.hex 的动态提交指令数为 567，流水线版消耗 932 个周期，CPI 为 1.644；多周期版消耗 2089 个周期，CPI 为 3.684。"
        "按周期数计算，流水线版在 code.hex 上约为多周期版的 2.24 倍。对于 bitwise_shift_mix 这类主要由连续 ALU/移位指令组成、冒险较少的小程序，流水线加速比达到 2.786；而 branch_select_countdown 含有较多控制流，受分支和跳转气泡影响，加速比约为 2.02。",
    )
    mix_table_rows = [
        [PROGRAM_LABELS.get(r["program"], r["program"]), r["dynamic_retired_inst"], r["alu"], r["load"], r["store"], r["branch"], r["jump"]]
        for r in mix_rows
    ]
    add_table(
        doc,
        "表 5-4 测试程序动态指令构成",
        ["程序", "动态提交", "ALU/I", "load", "store", "branch", "jump"],
        mix_table_rows,
        [3.5, 2.0, 1.8, 1.5, 1.5, 1.6, 1.5],
        center_cols=[1, 2, 3, 4, 5, 6],
    )
    add_para(
        doc,
        "动态指令构成也解释了 CPI 差异的来源。memory_dependency 程序虽然指令数少，但包含 load 后紧随消费者的相关关系，因此流水线 CPI 提高到 2.125。"
        "sum_1_to_10 和 branch_select_countdown 中存在循环控制流，分支和 jal 指令会带来预测、确认和回跳开销，因此 CPI 高于纯算术程序。"
        "总体而言，流水线结构的收益来自指令重叠执行，而 CPI 偏离 1 的部分主要来自同步存储访问、控制冒险和数据冒险产生的气泡。",
    )

    doc.add_heading("5.5 控制方式对比", level=2)
    add_para(
        doc,
        "多周期 CPU 的控制方式偏集中式 FSM。ControlUnit 根据当前 state 和 opcode/funct 信息生成本周期控制信号，并决定下一状态。"
        "这种方式的优势是控制过程直观：FETCH、DECODE、EXECUTE、MEMORY、WRITEBACK、BRANCH、JUMP 等状态对应不同硬件动作，便于观察单条指令如何逐步完成。"
        "但由于状态机一次主要服务于一条指令，指令级并行能力有限。",
    )
    add_para(
        doc,
        "流水线 CPU 的控制方式更偏分布式。译码阶段生成的控制信号不只在当前周期使用，还需要随指令进入 ID/EX、EX/MEM、MEM/WB 等阶段寄存器，在对应阶段生效。"
        "同时，ControlUnit 还要根据不同阶段的寄存器号、写回使能、WDSel、valid 位和重定向信号，产生 forwarding、stall、flush 等控制。"
        "因此，流水线控制不再只是状态转移问题，而是多个阶段之间的协同问题。",
    )
    add_table(
        doc,
        "表 5-5 控制方式对比",
        ["对比项", "多周期 CPU", "五级流水线 CPU"],
        [
            ("控制核心", "有限状态机控制当前指令阶段。", "译码控制 + 流水寄存控制 + 冒险控制共同工作。"),
            ("控制信号生命周期", "多数控制信号只在当前状态使用。", "控制信号需要随指令进入后续阶段。"),
            ("PC 更新", "通常在当前指令完成点更新。", "每周期尝试取下一条指令，预测失败时重定向。"),
            ("错误路径处理", "基本不存在流水线错误路径提交问题。", "必须使用 valid、flush 和 redirect 避免错误路径指令提交。"),
        ],
        [3.0, 6.0, 6.0],
    )

    doc.add_heading("5.6 冒险处理复杂度对比", level=2)
    add_para(
        doc,
        "多周期 CPU 在同一时刻主要执行一条指令，因此不存在典型意义上的流水线数据冒险。当前指令完成写回后，下一条指令才会继续读取寄存器，RAW 相关通常不会形成阶段间冲突。"
        "控制冒险也相对简单，分支或跳转在当前指令对应状态中更新 PC，后续取指自然从正确地址开始。",
    )
    add_para(
        doc,
        "流水线 CPU 中，多条指令并行推进，后一条指令可能在前一条指令尚未写回时就需要使用其结果。"
        "因此，本设计需要实现 ALU 结果前递、MEM/WB 写回值选择、load-use 停顿、load-branch 停顿、jalr 依赖处理、预测失败冲刷和 PC 重定向等机制。"
        "这些机制提升了设计复杂度，但也是流水线在保持正确性的同时获得吞吐率提升的必要代价。",
    )
    add_table(
        doc,
        "表 5-6 冒险处理复杂度对比",
        ["冒险类型", "多周期 CPU", "五级流水线 CPU"],
        [
            ("结构冒险", "资源按状态复用，通常由状态机自然错开。", "需要保证 IF/MEM、寄存器读写和阶段资源不会冲突。"),
            ("RAW 数据冒险", "后一条指令读取时，前一条通常已经完成写回。", "需要 forwarding；load 数据未稳定时还需要 stall。"),
            ("load-use", "不形成流水线相邻阶段冲突。", "同步 DM 下需要额外等待，避免消费者读到旧值或 X。"),
            ("控制冒险", "分支跳转完成后再取下一条指令。", "需要预测、EX 阶段确认、flush 和 redirect。"),
            ("错误提交风险", "较低。", "必须依靠 valid 位屏蔽气泡和错误路径指令。"),
        ],
        [3.0, 5.9, 6.1],
    )

    doc.add_heading("5.7 面积、时序与设计复杂度分析", level=2)
    add_para(
        doc,
        "从面积角度看，流水线 CPU 相比多周期 CPU 增加了 IF/ID、ID/EX、EX/MEM、MEM/WB 等阶段寄存器，以及更多旁路选择器、比较逻辑和控制信号保存单元。"
        "这些结构会增加寄存器数量和组合控制逻辑面积。多周期 CPU 由于资源复用程度更高，硬件结构相对紧凑。",
    )
    add_para(
        doc,
        "从时序角度看，多周期 CPU 将一条指令拆分到多个较短状态中，可以避免单周期 CPU 那种超长组合路径。"
        "流水线 CPU 进一步将数据通路切成五个阶段，理论上有利于提高时钟频率；但实际设计中，forwarding 选择、load 数据路径、分支比较和 PC 重定向都可能成为关键路径。"
        "尤其在同步 SRAM 宏单元接入后，SRAM Q 到旁路选择、寄存器堆或 ID/EX 的路径必须谨慎处理，否则会削弱流水线分阶段带来的时序优势。",
    )
    add_para(
        doc,
        "从设计复杂度看，多周期 CPU 的主要难点在于状态机是否覆盖所有指令，以及各状态控制信号是否正确。"
        "流水线 CPU 则需要同时考虑功能正确、阶段对齐、冒险处理、预测恢复、无效指令屏蔽和综合时序收敛。"
        "因此，流水线版代码和验证工作量明显更大，但换来了更高的指令吞吐率和更接近真实处理器的结构特征。",
    )
    add_table(
        doc,
        "表 5-7 面积、时序与复杂度对比",
        ["对比项", "多周期 CPU", "五级流水线 CPU"],
        [
            ("面积", "阶段寄存器少，资源复用程度高。", "阶段寄存器、旁路 MUX、比较器和控制逻辑更多。"),
            ("时钟频率潜力", "每个状态组合路径相对短，但吞吐率受多周期执行限制。", "阶段切分有利于提高频率，但旁路和 SRAM 路径可能成为关键路径。"),
            ("吞吐率", "平均 CPI 由状态数决定，通常大于 3。", "理想 CPI 接近 1，实际 CPI 受冒险气泡影响。"),
            ("验证难度", "主要验证单条指令状态流程。", "需要验证指令交叠、各种冒险和预测失败恢复。"),
            ("扩展性", "增加指令通常增加 FSM 分支。", "增加指令还需考虑阶段控制、旁路和冒险规则。"),
        ],
        [3.0, 6.0, 6.0],
    )

    doc.add_heading("5.8 本章小结", level=2)
    add_para(
        doc,
        "多周期 CPU 和流水线 CPU 都通过阶段划分避免了过长的单周期数据通路，但二者的目标不同。"
        "多周期 CPU 更强调资源复用和控制清晰，一条指令分多个周期完成；流水线 CPU 更强调指令重叠执行，通过阶段寄存器和冒险处理机制提高吞吐率。",
    )
    add_para(
        doc,
        "结合本设计的仿真结果，流水线版在 code.hex 上 CPI 为 1.644，多周期版 CPI 为 3.684，按周期数计算加速比约为 2.24。"
        "在多组小语言程序中，流水线版也均表现出约 2.0 倍以上的性能提升。"
        "这说明五级流水线结构能够显著改善指令吞吐率，但同时需要付出更多硬件面积、控制复杂度和验证成本。"
        "因此，流水线 CPU 的设计重点不是简单增加寄存器，而是在正确处理数据冒险、控制冒险和同步存储器时序的前提下，让尽可能多的指令持续重叠执行。",
    )

    doc.save(OUT)
    print(OUT)


if __name__ == "__main__":
    build_doc()
