from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont
from docx import Document
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor


OUT = Path("artifacts") / "处理器总体设计章节.docx"
FIG_DIR = Path("artifacts") / "processor_overview_figures"


def load_font(size: int, bold: bool = False):
    candidates = [
        "C:/Windows/Fonts/msyhbd.ttc" if bold else "C:/Windows/Fonts/msyh.ttc",
        "C:/Windows/Fonts/simhei.ttf" if bold else "C:/Windows/Fonts/simsun.ttc",
        "C:/Windows/Fonts/simkai.ttf",
    ]
    for item in candidates:
        path = Path(item)
        if path.exists():
            return ImageFont.truetype(str(path), size=size)
    return ImageFont.load_default()


def draw_centered_text(draw, xy, text, font, fill="#1F2630", line_gap=6):
    x1, y1, x2, y2 = xy
    lines = text.split("\n")
    heights = []
    widths = []
    for line in lines:
        box = draw.textbbox((0, 0), line, font=font)
        widths.append(box[2] - box[0])
        heights.append(box[3] - box[1])
    total_h = sum(heights) + line_gap * (len(lines) - 1)
    y = y1 + (y2 - y1 - total_h) / 2
    for line, width, height in zip(lines, widths, heights):
        x = x1 + (x2 - x1 - width) / 2
        draw.text((x, y), line, font=font, fill=fill)
        y += height + line_gap


def draw_box(draw, xy, text, fill="#EEF6FB", outline="#1F4E79", font=None, radius=16):
    draw.rounded_rectangle(xy, radius=radius, fill=fill, outline=outline, width=3)
    draw_centered_text(draw, xy, text, font or load_font(26, True))


def draw_stage(draw, xy, title, body, fill="#EEF6FB"):
    x1, y1, x2, y2 = xy
    draw.rounded_rectangle(xy, radius=24, fill=fill, outline="#1F4E79", width=4)
    title_font = load_font(28, True)
    body_font = load_font(22)
    draw_centered_text(draw, (x1, y1 + 22, x2, y1 + 76), title, title_font, fill="#1F4E79")
    draw_centered_text(draw, (x1 + 20, y1 + 90, x2 - 20, y2 - 20), body, body_font)


def draw_arrow(draw, start, end, fill="#455A64", width=4):
    draw.line([start, end], fill=fill, width=width)
    x1, y1 = start
    x2, y2 = end
    if abs(x2 - x1) >= abs(y2 - y1):
        direction = 1 if x2 >= x1 else -1
        head = [(x2, y2), (x2 - 16 * direction, y2 - 9), (x2 - 16 * direction, y2 + 9)]
    else:
        direction = 1 if y2 >= y1 else -1
        head = [(x2, y2), (x2 - 9, y2 - 16 * direction), (x2 + 9, y2 - 16 * direction)]
    draw.polygon(head, fill=fill)


def draw_dashed_line(draw, start, end, fill="#A36A00", width=3, dash=16, gap=10):
    x1, y1 = start
    x2, y2 = end
    length = ((x2 - x1) ** 2 + (y2 - y1) ** 2) ** 0.5
    if length == 0:
        return
    dx = (x2 - x1) / length
    dy = (y2 - y1) / length
    pos = 0
    while pos < length:
        seg_end = min(pos + dash, length)
        draw.line(
            [
                (x1 + dx * pos, y1 + dy * pos),
                (x1 + dx * seg_end, y1 + dy * seg_end),
            ],
            fill=fill,
            width=width,
        )
        pos += dash + gap


def draw_processor_overview(path: Path):
    img = Image.new("RGB", (2200, 1250), "white")
    draw = ImageDraw.Draw(img)
    title_font = load_font(42, True)
    small_font = load_font(22)
    label_font = load_font(24, True)

    draw.text((80, 55), "五级流水 RISC-V CPU 顶层数据通路与控制通路", fill="#1F4E79", font=title_font)
    draw.text(
        (80, 115),
        "数据按 IF、ID、EX、MEM、WB 五级推进；控制信号在 ID 产生，并随流水寄存器进入后级。",
        fill="#5A6773",
        font=small_font,
    )

    stages = [
        (90, 245, 390, 670, "IF", "PC\nIM\n取指"),
        (500, 245, 800, 670, "ID", "IR\nRF\nEXT\n译码"),
        (910, 245, 1210, 670, "EX", "MUX\nALU\n分支确认"),
        (1320, 245, 1620, 670, "MEM", "DM\n访存\nEX/MEM信息"),
        (1730, 245, 2030, 670, "WB", "WD MUX\nRF Write\n写回"),
    ]
    for x1, y1, x2, y2, title, body in stages:
        draw_stage(draw, (x1, y1, x2, y2), title, body)

    regs = [
        (420, 280, 470, 635, "IF/ID"),
        (830, 280, 880, 635, "ID/EX"),
        (1240, 280, 1290, 635, "EX/MEM"),
        (1650, 280, 1700, 635, "MEM/WB"),
    ]
    for x1, y1, x2, y2, text in regs:
        draw.rounded_rectangle((x1, y1, x2, y2), radius=13, fill="#F8F1E4", outline="#B36B00", width=3)
        draw_centered_text(draw, (x1, y1, x2, y2), "\n".join(text), load_font(21, True), fill="#6A4100", line_gap=2)

    for start, end in [
        ((390, 455), (420, 455)),
        ((470, 455), (500, 455)),
        ((800, 455), (830, 455)),
        ((880, 455), (910, 455)),
        ((1210, 455), (1240, 455)),
        ((1290, 455), (1320, 455)),
        ((1620, 455), (1650, 455)),
        ((1700, 455), (1730, 455)),
    ]:
        draw_arrow(draw, start, end)

    draw_box(draw, (135, 760, 360, 895), "NPC\nPC 选择\n预测/重定向", fill="#F5F7FA", outline="#456990", font=label_font)
    draw_arrow(draw, (250, 760), (250, 670), fill="#456990")
    draw_arrow(draw, (250, 895), (145, 670), fill="#456990")

    draw_box(draw, (555, 760, 760, 895), "ControlUnit\n译码控制\n冒险处理", fill="#F6F1E8", outline="#A36A00", font=label_font)
    draw_arrow(draw, (655, 760), (655, 670), fill="#A36A00")
    draw_dashed_line(draw, (760, 820), (1030, 670), fill="#A36A00")
    draw_dashed_line(draw, (760, 835), (1470, 670), fill="#A36A00")
    draw_dashed_line(draw, (760, 850), (1880, 670), fill="#A36A00")

    draw_box(draw, (910, 760, 1210, 895), "forwarding\nstall / flush\nvalid 控制", fill="#F5F7FA", outline="#7E5A9B", font=label_font)
    draw_dashed_line(draw, (1060, 760), (655, 670), fill="#7E5A9B")
    draw_dashed_line(draw, (1060, 760), (1058, 670), fill="#7E5A9B")
    draw_dashed_line(draw, (1060, 760), (1470, 670), fill="#7E5A9B")

    draw_box(draw, (1480, 760, 1725, 895), "MEM/WB\nvalid + WR\nWDSel", fill="#F5F7FA", outline="#456990", font=label_font)
    draw_arrow(draw, (1725, 825), (1810, 670), fill="#456990")
    draw_arrow(draw, (1810, 670), (615, 670), fill="#456990")

    legend_y = 1020
    draw.line([(90, legend_y), (170, legend_y)], fill="#455A64", width=5)
    draw.text((190, legend_y - 18), "数据通路：PC、指令、操作数、ALU结果、访存数据和写回数据", fill="#455A64", font=small_font)
    draw_dashed_line(draw, (90, legend_y + 55), (170, legend_y + 55), fill="#A36A00", width=4)
    draw.text((190, legend_y + 37), "控制通路：译码控制信号、冒险控制信号、预测与重定向信息", fill="#A36A00", font=small_font)
    draw_dashed_line(draw, (90, legend_y + 110), (170, legend_y + 110), fill="#7E5A9B", width=4)
    draw.text((190, legend_y + 92), "反馈通路：旁路、停顿、冲刷和有效位共同保证错误路径不会提交", fill="#7E5A9B", font=small_font)

    img.save(path)


def draw_valid_mechanism(path: Path):
    img = Image.new("RGB", (1800, 850), "white")
    draw = ImageDraw.Draw(img)
    title_font = load_font(38, True)
    small_font = load_font(23)
    box_font = load_font(24, True)

    draw.text((70, 45), "流水线寄存器与 valid / stall / flush 机制", fill="#1F4E79", font=title_font)
    draw.text((70, 100), "valid 位描述阶段内指令是否有效；stall 保持前端并向后注入气泡；flush 清除错误路径。", fill="#5A6773", font=small_font)

    boxes = [
        (100, 220, 360, 365, "IF/ID\nifid_valid"),
        (520, 220, 780, 365, "ID/EX\nidex_valid"),
        (940, 220, 1200, 365, "EX/MEM\nexmem_valid"),
        (1360, 220, 1620, 365, "MEM/WB\nmemwb_valid"),
    ]
    for x1, y1, x2, y2, text in boxes:
        draw_box(draw, (x1, y1, x2, y2), text, font=box_font)
    for start, end in [((360, 292), (520, 292)), ((780, 292), (940, 292)), ((1200, 292), (1360, 292))]:
        draw_arrow(draw, start, end)

    draw_box(draw, (160, 510, 510, 675), "stall\nPCWrite = 0\nIRWrite = 0\nPipeFlushIDEX = 1", fill="#F6F1E8", outline="#A36A00", font=small_font)
    draw_arrow(draw, (335, 510), (630, 365), fill="#A36A00")

    draw_box(draw, (725, 510, 1075, 675), "PipeRedirect / flush\n清 IF/ID\n清 ID/EX\nNPC 改为恢复 PC", fill="#F6F1E8", outline="#A36A00", font=small_font)
    draw_arrow(draw, (900, 510), (235, 365), fill="#A36A00")
    draw_arrow(draw, (900, 510), (650, 365), fill="#A36A00")

    draw_box(draw, (1290, 510, 1640, 675), "valid 屏蔽提交\nRFWrite = valid & 写使能\nDMCtrl = valid & 写使能", fill="#F5F7FA", outline="#7E5A9B", font=small_font)
    draw_arrow(draw, (1465, 510), (1490, 365), fill="#7E5A9B")

    draw.text((100, 760), "核心思想：控制冒险或数据冒险出现时，不让错误路径进入有效提交点；正常情况下，各级 valid 随数据和控制信息逐级前移。", fill="#1F2630", font=small_font)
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


def set_cell_text(cell, text, bold=False, align="left", size=9.0):
    cell.text = ""
    p = cell.paragraphs[0]
    p.alignment = {
        "left": WD_ALIGN_PARAGRAPH.LEFT,
        "center": WD_ALIGN_PARAGRAPH.CENTER,
        "right": WD_ALIGN_PARAGRAPH.RIGHT,
    }[align]
    p.paragraph_format.line_spacing = 1.12
    p.paragraph_format.space_after = Pt(0)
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


def add_table(doc, caption, headers, rows, widths, center_cols=None, size=9.0):
    add_caption(doc, caption)
    table = doc.add_table(rows=1, cols=len(headers))
    style_table(table, widths)
    center_cols = set(center_cols or [])
    for i, header in enumerate(headers):
        shade_cell(table.rows[0].cells[i], "DDEBF7")
        set_cell_text(table.rows[0].cells[i], header, bold=True, align="center", size=size)
    for row in rows:
        cells = table.add_row().cells
        for i, item in enumerate(row):
            set_cell_text(cells[i], item, align="center" if i in center_cols else "left", size=size)
    doc.add_paragraph()
    return table


def add_caption(doc, text):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(3)
    p.paragraph_format.space_after = Pt(4)
    run = p.add_run(text)
    set_font(run, "宋体", 9.5, color="6B7785")


def add_heading(doc, text, level=1):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(12 if level == 1 else 8)
    p.paragraph_format.space_after = Pt(6)
    run = p.add_run(text)
    set_font(run, "黑体", 17 if level == 1 else 14, color="1F4E79", bold=True)
    return p


def add_para(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.first_line_indent = Cm(0.74)
    p.paragraph_format.line_spacing = 1.25
    p.paragraph_format.space_after = Pt(5)
    run = p.add_run(text)
    set_font(run, "宋体", 10.5)
    return p


def add_callout(doc, label, text):
    table = doc.add_table(rows=1, cols=1)
    table.autofit = False
    cell = table.rows[0].cells[0]
    cell.width = Cm(16.2)
    shade_cell(cell, "EAF3F8")
    set_cell_margins(cell, top=130, bottom=130, start=160, end=160)
    p = cell.paragraphs[0]
    p.paragraph_format.line_spacing = 1.18
    run = p.add_run(label)
    set_font(run, "黑体", 10.5, color="1F4E79", bold=True)
    run = p.add_run(text)
    set_font(run, "宋体", 10.5)
    doc.add_paragraph()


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
    normal.paragraph_format.space_after = Pt(5)


def build_doc():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    FIG_DIR.mkdir(parents=True, exist_ok=True)
    overview_fig = FIG_DIR / "processor_top_datapath.png"
    valid_fig = FIG_DIR / "pipeline_valid_mechanism.png"
    draw_processor_overview(overview_fig)
    draw_valid_mechanism(valid_fig)

    doc = Document()
    style_doc(doc)

    title = doc.add_paragraph()
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    title.paragraph_format.space_before = Pt(20)
    title.paragraph_format.space_after = Pt(18)
    run = title.add_run("二、处理器总体设计")
    set_font(run, "黑体", 22, color="1F4E79", bold=True)

    add_callout(
        doc,
        "章节定位：",
        "本章从整体层面说明本设计的五级流水 CPU 架构、顶层数据通路、控制通路、流水线寄存器与有效位机制，以及各功能模块在处理器中的位置。具体模块内部实现将在后续章节展开。",
    )

    add_heading(doc, "2.1 整体架构设计", 1)
    add_para(
        doc,
        "本处理器采用五级流水线结构，将一条指令的执行过程划分为 IF、ID、EX、MEM 和 WB 五个阶段。IF 阶段完成 PC 更新和指令存储器访问；ID 阶段完成指令字段解析、寄存器堆读取、立即数扩展、主控制信号生成以及部分跳转预测；EX 阶段完成 ALU 运算、地址计算、条件分支判断和预测结果确认；MEM 阶段访问数据存储器并继续传递写回信息；WB 阶段在写回选择器中选出最终结果并写入通用寄存器堆。",
    )
    add_para(
        doc,
        "与多周期结构相比，流水线结构不再让一条指令独占所有硬件阶段，而是让多条指令在不同阶段重叠推进。当前指令位于 EX 阶段时，后一条指令可以处于 ID 阶段，更后一条指令可以处于 IF 阶段。这样虽然单条指令从取指到写回仍需要多个周期，但当流水线填满后，理想情况下每个周期都可以有一条指令完成写回，从而提高整体吞吐率。",
    )
    add_para(
        doc,
        "为了保证阶段之间的数据稳定，本设计在 IF/ID、ID/EX、EX/MEM、MEM/WB 等边界保存必要的数据和控制信息。流水线寄存器不仅传递 PC、操作数、立即数、目的寄存器号等数据，还传递 RFWrite、DMCtrl、ALUSrc、WDSel、NPCOp、ALUOp 等控制信号，使后续阶段能够按照译码阶段确定的指令类型继续执行。",
    )

    add_table(
        doc,
        "表 2-1 五级流水阶段职责",
        ["流水级", "主要硬件", "主要功能", "向后级传递的信息"],
        [
            ["IF", "PC、IM", "根据 NPC 给出的下一条地址取指，并产生 PC+4。", "指令、PC、PC+4、IF/ID valid。"],
            ["ID", "IR、RF、EXT、ControlUnit、NPC", "译码、读寄存器、扩展立即数、产生控制信号，并完成 ID 级预测。", "操作数、立即数、寄存器号、控制信号、预测信息。"],
            ["EX", "MUX、ALU、NPC 确认逻辑", "选择 ALU 操作数，完成运算、访存地址计算和分支确认。", "ALU 结果、写存数据、目的寄存器号、MEM/WB 控制。"],
            ["MEM", "DM", "完成数据存储器读写，并形成 MEM/WB 阶段寄存信息。", "访存读出数据、ALU 结果、PC+4、写回控制。"],
            ["WB", "WD MUX、RF", "选择 ALU、DM 或 PC+4 结果，写回通用寄存器堆。", "最终写回值 WD。"],
        ],
        [1.7, 3.3, 5.5, 5.3],
        center_cols={0},
        size=8.8,
    )

    add_heading(doc, "2.2 顶层数据通路", 1)
    add_para(
        doc,
        "处理器顶层以 riscv 模块为核心连接各个功能单元。前端由 PC、NPC、IM 和 IR 组成，PC 保存当前取指地址，NPC 根据顺序执行、ID 级预测和 EX 级重定向结果选择下一条 PC，IM 在时钟边沿输出指令，IR 以组合逻辑方式将取出的指令送入译码路径。译码阶段从指令中拆分 opcode、funct3、funct7、rs1、rs2、rd 和立即数字段，并通过 RF、EXT 和 ControlUnit 生成后续阶段需要的数据与控制信息。",
    )
    add_para(
        doc,
        "执行阶段的数据通路以 ALU 为中心。寄存器堆读出的 RD1、RD2 经 ID/EX 寄存器进入 EX 阶段，ControlUnit 根据冒险情况生成 ForwardValueA 和 ForwardValueB，使 ALU 输入可以从原始操作数、前递结果或立即数中选择。ALU 结果一方面进入 EX/MEM 阶段，用于访存地址或普通运算结果；另一方面配合 zero 信号和 NPC 逻辑完成分支实际方向确认。",
    )
    add_para(
        doc,
        "访存阶段由 DM 完成数据读写，同时在 DM 内部保存 MEM/WB 阶段需要的 valid、RFWrite、WR、WDSel、PCA4 和 ALU_result 等信息。写回阶段的 MUX_3to1_LMD 根据 WDSel 在 ALU 结果、数据存储器读出值和 PC+4 之间选择最终写回值 WD，并在 RFWrite 有效且目的寄存器不为 x0 时写入寄存器堆。",
    )

    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.add_run().add_picture(str(overview_fig), width=Cm(16.4))
    add_caption(doc, "图 2-1 处理器顶层数据通路与控制通路示意")

    add_heading(doc, "2.3 控制通路设计", 1)
    add_para(
        doc,
        "控制通路的核心是 ControlUnit。它在 ID 阶段根据 opcode、funct3、funct7 生成指令对应的基础控制信号，例如 RFWrite、DMCtrl、ExtSel、ALUSrcA、ALUSrcB、RegSel、NPCOp、WDSel 和 ALUOp。与多周期 CPU 中的状态机控制不同，流水线 CPU 的控制信号不能只服务于当前周期，而必须和指令数据一起进入流水线寄存器，在指令到达相应阶段时继续生效。",
    )
    add_para(
        doc,
        "本设计将译码阶段直接产生的控制信号命名为 Dec_*，这些信号随 ID/EX 寄存器进入执行阶段。EX 阶段使用 ALUSrcA、ALUSrcB 和 ALUOp 控制操作数选择与 ALU 运算；MEM 阶段使用 DMCtrl 控制数据存储器读写；WB 阶段使用 WDSel 和 RFWrite 控制写回数据来源和寄存器堆写使能。由于每一级都带有 valid 位，最终写寄存器和写数据存储器时还需要结合对应阶段的 valid 信息，避免气泡或错误路径指令产生副作用。",
    )
    add_para(
        doc,
        "除了基础译码，ControlUnit 还负责冒险相关控制。它根据 IF/ID、ID/EX、EX/MEM、MEM/WB 中保存的源寄存器号、目的寄存器号、写回使能和 WDSel 判断 RAW、load-use、jalr 依赖等情况，并据此产生 PCWrite、IRWrite、PipeFlushIDEX、ForwardValueA、ForwardValueB 和 IDJalrPredEn 等信号。NPC 则负责将预测请求、实际跳转结果和恢复 PC 汇总为下一拍 PC。",
    )

    add_table(
        doc,
        "表 2-2 控制信号在流水线中的作用位置",
        ["信号类别", "产生位置", "主要使用阶段", "作用"],
        [
            ["译码控制 Dec_*", "ID 阶段 ControlUnit", "ID/EX 以后", "描述当前指令后续阶段所需的操作方式。"],
            ["ALU 控制", "ID 产生，ID/EX 保存", "EX", "选择 ALU 操作数来源和运算类型。"],
            ["访存控制", "ID 产生，逐级传递", "MEM", "控制 DM 读写，并判断写存数据有效性。"],
            ["写回控制", "ID 产生，逐级传递", "WB", "选择写回数据来源并控制 RF 写入。"],
            ["冒险控制", "ControlUnit / NPC", "IF、ID、EX", "产生 stall、flush、forwarding 和 redirect。"],
        ],
        [3.2, 3.5, 3.0, 6.0],
        center_cols={1, 2},
        size=8.8,
    )

    add_heading(doc, "2.4 流水线寄存器与有效位机制", 1)
    add_para(
        doc,
        "流水线寄存器是本设计正确性的关键。IF/ID 寄存器由 PC 模块维护，保存 ifid_PC、ifid_PCA4、ifid_valid 以及 ID 级预测相关信息；ID/EX 寄存器由 U_A 和 U_B 两个 Flopr 实例共同承担，分别保存 RD1、RD2 以及 PC、立即数、寄存器号、控制信号和预测信息；EX/MEM 寄存器由 U_ALUOut 保存 ALU_result、store_data、WR、WDSel、RFWrite、DMCtrl 和 valid；MEM/WB 阶段信息则在 DM 模块中寄存。",
    )
    add_para(
        doc,
        "valid 位用于区分真实指令和气泡。流水线发生停顿时，前端 PC 和 IR 保持，ID/EX 被清空为无效气泡，使消费者指令暂时不进入执行阶段；发生预测失败或跳转重定向时，错误路径上的 IF/ID 和 ID/EX 内容被清除，NPC 改为恢复 PC。这样即使硬件中仍存在被取出的错误路径指令，也不会因为 valid 无效而产生寄存器写回或存储器写入。",
    )
    add_para(
        doc,
        "从控制优先级看，重定向请求优先于普通停顿。PipeRedirect 表示 EX 阶段已经确认预测错误或 jal/jalr 目标错误，此时必须先修正 PC 并冲刷流水线前端；普通 load-use 或 jalr 依赖则通过 PCWrite、IRWrite 和 PipeFlushIDEX 形成停顿与气泡。PC 模块中 ifid_valid 的更新还会考虑 IDPredTaken_in：当 ID 阶段预测跳转时，顺序取到的下一条指令先被标为无效，防止错误路径提前进入有效译码。",
    )

    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.add_run().add_picture(str(valid_fig), width=Cm(15.8))
    add_caption(doc, "图 2-2 流水线寄存器与有效位控制机制")

    add_table(
        doc,
        "表 2-3 stall、flush 与 valid 的关系",
        ["机制", "触发原因", "主要动作", "设计目的"],
        [
            ["stall", "load-use、jalr 数据依赖等", "PCWrite=0、IRWrite=0，并对 ID/EX 注入气泡。", "等待数据稳定，避免消费者读取旧值或 X 值。"],
            ["flush", "PipeRedirect 或错误路径需要清除", "清除 IF/ID、ID/EX，NPC 选择恢复 PC。", "阻止错误路径指令继续提交。"],
            ["valid", "随指令逐级传递", "参与 RFWrite、DMCtrl 等提交类控制。", "让气泡存在于流水线中但不产生状态改变。"],
            ["forwarding", "后级结果被前级消费者使用", "选择 EX/MEM、MEM/WB 或保持值作为 ALU 输入。", "减少不必要停顿，提高吞吐率。"],
        ],
        [2.0, 4.0, 5.2, 5.0],
        center_cols={0},
        size=8.8,
    )

    add_heading(doc, "2.5 各模块功能概览", 1)
    add_para(
        doc,
        "本节只从系统层面对各模块功能进行概览，便于理解顶层连接关系。各模块的端口、内部实现和关键代码逻辑将在后续模块设计章节中展开。总体上，PC、NPC、IM 和 IR 组成取指与控制流前端；RF、EXT、ControlUnit 组成译码与控制核心；MUX、ALU 和 NPC 的 EX 确认逻辑组成执行阶段；DM 和写回选择器完成存储访问和结果写回。",
    )

    doc.add_page_break()
    add_table(
        doc,
        "表 2-4 顶层模块功能概览",
        ["模块", "所属阶段", "功能概览"],
        [
            ["PC", "IF", "保存当前取指地址，维护 IF/ID 阶段 PC、PC+4、valid 和预测信息。"],
            ["NPC", "IF/ID/EX", "根据顺序执行、ID 级预测和 EX 级重定向选择下一条 PC，并判断预测是否失败。"],
            ["IM", "IF", "同步输出指令，为流水线前端提供取指结果。"],
            ["IR", "ID", "将取出的指令组合直连到译码路径，避免额外多打一拍。"],
            ["RF", "ID/WB", "提供双读单写通用寄存器堆，x0 恒为 0，WB 阶段写回。"],
            ["EXT", "ID", "根据指令类型和 ExtSel 生成 32 位立即数。"],
            ["ControlUnit", "ID/全局控制", "完成指令译码、控制信号生成、冒险检测、停顿冲刷和前递值选择。"],
            ["Flopr", "流水级边界", "在阶段之间保存数据、控制信号和 valid，支持复位与 PipeFlush 清空。"],
            ["MUX/ALU", "EX/WB", "完成操作数选择、ALU 运算和写回数据选择。"],
            ["DM", "MEM", "完成数据存储器访问，并承担 MEM/WB 阶段寄存信息保存。"],
        ],
        [2.5, 2.8, 10.6],
        center_cols={0, 1},
        size=8.8,
    )

    add_para(
        doc,
        "综上，本处理器总体结构的核心是以五级流水阶段为主线，将数据、控制和有效位同步推进。数据通路负责让指令从取指到写回连续流动，控制通路负责在正确阶段产生并使用控制信号，valid、stall、flush 和 forwarding 机制则负责处理流水化后引入的数据冒险与控制冒险。后续章节将在这一整体框架基础上，分别展开 IM/DM/RF、ControlUnit、NPC/PC 以及其他数据通路模块的具体设计。",
    )

    doc.save(OUT)
    print(OUT)


if __name__ == "__main__":
    build_doc()
