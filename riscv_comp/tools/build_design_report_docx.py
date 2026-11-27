from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_ALIGN_VERTICAL
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Inches, Pt, RGBColor


OUT = r"E:\riscv_comp_ini\riscv_comp\riscv_核心控制_PC更新_冒险处理设计报告.docx"


def set_run_font(run, size=10.5, bold=False, color=None, name="宋体"):
    run.font.name = name
    run._element.rPr.rFonts.set(qn("w:eastAsia"), name)
    run.font.size = Pt(size)
    run.bold = bold
    if color:
        run.font.color.rgb = RGBColor(*color)


def set_para_format(paragraph, before=0, after=6, line=1.15, first_line=False):
    fmt = paragraph.paragraph_format
    fmt.space_before = Pt(before)
    fmt.space_after = Pt(after)
    fmt.line_spacing = line
    if first_line:
        fmt.first_line_indent = Pt(21)


def shade_cell(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), fill)
    tc_pr.append(shd)


def set_cell_text(cell, text, bold=False, color=None, size=9.5, align=None):
    cell.text = ""
    p = cell.paragraphs[0]
    if align is not None:
        p.alignment = align
    set_para_format(p, after=0, line=1.08)
    r = p.add_run(text)
    set_run_font(r, size=size, bold=bold, color=color)
    cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
    for margin in ("top", "bottom", "left", "right"):
        tc_pr = cell._tc.get_or_add_tcPr()
        mar = tc_pr.first_child_found_in("w:tcMar")
        if mar is None:
            mar = OxmlElement("w:tcMar")
            tc_pr.append(mar)
        node = mar.find(qn(f"w:{margin}"))
        if node is None:
            node = OxmlElement(f"w:{margin}")
            mar.append(node)
        node.set(qn("w:w"), "90")
        node.set(qn("w:type"), "dxa")


def set_table_borders(table, color="B7C3D0"):
    tbl = table._tbl
    tbl_pr = tbl.tblPr
    borders = tbl_pr.first_child_found_in("w:tblBorders")
    if borders is None:
        borders = OxmlElement("w:tblBorders")
        tbl_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        tag = "w:{}".format(edge)
        element = borders.find(qn(tag))
        if element is None:
            element = OxmlElement(tag)
            borders.append(element)
        element.set(qn("w:val"), "single")
        element.set(qn("w:sz"), "6")
        element.set(qn("w:space"), "0")
        element.set(qn("w:color"), color)


def add_heading(doc, text, level=1):
    p = doc.add_paragraph()
    p.style = f"Heading {level}"
    r = p.add_run(text)
    if level == 1:
        set_run_font(r, size=14, bold=True, color=(31, 78, 121), name="黑体")
        set_para_format(p, before=7, after=5, line=1.05)
    elif level == 2:
        set_run_font(r, size=11.5, bold=True, color=(46, 91, 113), name="黑体")
        set_para_format(p, before=5, after=3, line=1.05)
    else:
        set_run_font(r, size=10.5, bold=True, color=(55, 70, 85), name="黑体")
        set_para_format(p, before=4, after=2, line=1.05)
    return p


def add_body(doc, text, after=3, first_line=True):
    p = doc.add_paragraph()
    set_para_format(p, after=after, line=1.05, first_line=first_line)
    r = p.add_run(text)
    set_run_font(r, size=9.6)
    return p


def add_bullets(doc, items):
    for item in items:
        p = doc.add_paragraph(style="List Bullet")
        set_para_format(p, after=3, line=1.08)
        r = p.add_run(item)
        set_run_font(r, size=9.5)


def add_note_box(doc, title, text):
    table = doc.add_table(rows=1, cols=1)
    table.autofit = True
    set_table_borders(table, color="D6DEE8")
    cell = table.cell(0, 0)
    shade_cell(cell, "EEF5FA")
    cell.text = ""
    p = cell.paragraphs[0]
    set_para_format(p, after=3, line=1.08)
    r = p.add_run(title)
    set_run_font(r, size=9.5, bold=True, color=(31, 78, 121), name="黑体")
    p2 = cell.add_paragraph()
    set_para_format(p2, after=0, line=1.08)
    r2 = p2.add_run(text)
    set_run_font(r2, size=9.1)
    doc.add_paragraph()


def add_table(doc, headers, rows, widths=None):
    table = doc.add_table(rows=1, cols=len(headers))
    table.autofit = False if widths else True
    set_table_borders(table)
    hdr = table.rows[0].cells
    for i, h in enumerate(headers):
        set_cell_text(hdr[i], h, bold=True, color=(255, 255, 255), size=8.4, align=WD_ALIGN_PARAGRAPH.CENTER)
        shade_cell(hdr[i], "2F5F7F")
        if widths:
            hdr[i].width = widths[i]
    for row in rows:
        cells = table.add_row().cells
        for i, value in enumerate(row):
            align = WD_ALIGN_PARAGRAPH.CENTER if i == 0 or len(str(value)) <= 12 else WD_ALIGN_PARAGRAPH.LEFT
            set_cell_text(cells[i], str(value), size=8.0, align=align)
            if widths:
                cells[i].width = widths[i]
    doc.add_paragraph()
    return table


def add_signal_grid(doc, rows):
    add_table(
        doc,
        ["信号", "所在/来源", "作用说明"],
        rows,
        [Cm(3.3), Cm(3.2), Cm(9.2)],
    )


doc = Document()
section = doc.sections[0]
section.top_margin = Cm(1.45)
section.bottom_margin = Cm(1.35)
section.left_margin = Cm(1.55)
section.right_margin = Cm(1.55)

styles = doc.styles
styles["Normal"].font.name = "宋体"
styles["Normal"]._element.rPr.rFonts.set(qn("w:eastAsia"), "宋体")
styles["Normal"].font.size = Pt(9.8)

footer = section.footer.paragraphs[0]
footer.alignment = WD_ALIGN_PARAGRAPH.CENTER
fr = footer.add_run("核心控制模块 · PC 更新与分支预测 · 冒险处理机制")
set_run_font(fr, size=8.5, color=(90, 103, 116))

# Cover
p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
set_para_format(p, before=6, after=4)
r = p.add_run("RISC-V 五级流水线处理器")
set_run_font(r, size=18, bold=True, color=(31, 78, 121), name="黑体")

p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
set_para_format(p, after=18)
r = p.add_run("核心控制模块、PC 更新与分支预测、冒险处理机制设计报告")
set_run_font(r, size=12, bold=True, color=(52, 73, 94), name="黑体")

table = doc.add_table(rows=4, cols=2)
table.autofit = False
set_table_borders(table, color="CAD5DF")
meta = [
    ("设计对象", "RV32I 子集五级流水线 CPU"),
    ("相关模块", "ControlUnit、PC、NPC、IR、Flopr、DM、RF、旁路选择器"),
    ("设计重点", "流水线控制、静态分支预测、数据/控制冒险处理"),
    ("说明范围", "依据当前 RTL 实现，面向设计报告正文撰写"),
]
for row, (k, v) in zip(table.rows, meta):
    row.cells[0].width = Cm(3.8)
    row.cells[1].width = Cm(10.8)
    shade_cell(row.cells[0], "E6EEF5")
    set_cell_text(row.cells[0], k, bold=True, color=(31, 78, 121), size=10, align=WD_ALIGN_PARAGRAPH.CENTER)
    set_cell_text(row.cells[1], v, size=10, align=WD_ALIGN_PARAGRAPH.LEFT)

doc.add_paragraph()
add_note_box(
    doc,
    "摘要",
    "本文围绕处理器流水线控制平面展开，重点说明 ControlUnit 如何完成组合译码、有效位约束、暂停与清空控制；PC 与 NPC 如何配合实现顺序取指、静态预测和预测失败重定向；以及数据冒险、load-use 冒险、JALR 目标相关和控制冒险的处理策略。报告内容与当前工程 RTL 信号命名保持一致，可直接作为设计报告对应章节使用。",
)

add_heading(doc, "整体结构概述", 1)
add_body(
    doc,
    "本设计基于五级流水线组织方式，将处理器执行过程划分为 IF、ID、EX、MEM、WB 五个阶段。IF 阶段完成 PC 取指和 IF/ID 信息保存；ID 阶段完成寄存器读、立即数生成、控制信号译码和部分控制流预测；EX 阶段完成 ALU 运算、分支条件判断和真实跳转目标计算；MEM 阶段完成数据存储器访问；WB 阶段完成结果写回。为了使流水线能够在相关和跳转场景下保持正确，本设计将控制逻辑集中放在 ControlUnit 和 NPC 两个模块中，分别负责数据通路控制与 PC 选择控制。",
)
add_body(
    doc,
    "从实现角度看，当前 RTL 保持了较清晰的模块边界：PC 模块保存当前 PC 和 IF/ID 元信息，IR 模块保存 IF/ID 指令，Flopr 扩展承担 ID/EX 与 EX/MEM 流水寄存器职责，DM 模块除数据存储器外还承担 MEM/WB 流水寄存器职责。ControlUnit 不再是传统多周期 FSM，而是根据各流水级 valid 位、目的寄存器、写回来源和当前指令源寄存器关系实时产生控制信号。NPC 则统一处理 ID 阶段预测和 EX 阶段重定向，使 PC 更新逻辑具有明确优先级。",
)

add_table(
    doc,
    ["流水级", "主要保存/处理内容", "与本报告相关的关键点"],
    [
        ("IF", "PC、指令存储器地址、下一 PC 选择", "受 PCWrite 控制；预测跳转或重定向会改变 NPC"),
        ("ID", "指令译码、寄存器读、立即数生成、静态预测", "产生 Dec_* 控制信号；检测源寄存器相关"),
        ("EX", "ALU 运算、分支比较、真实跳转目标", "使用 ForwardValueA/B；判断预测是否失败"),
        ("MEM", "数据存储器读写、EX/MEM 状态推进", "load 数据受同步读时序约束；store 数据需旁路"),
        ("WB", "写回数据选择、寄存器堆写回", "RFWrite 受 memwb_valid 约束；WBHoldValue 保持写回值"),
    ],
    [Cm(2.0), Cm(6.0), Cm(7.7)],
)

add_heading(doc, "一、核心控制模块设计", 1)
add_heading(doc, "1.1 控制单元定位", 2)
add_body(
    doc,
    "核心控制模块由 ControlUnit 实现，其设计目标不是简单地产生单条指令的控制码，而是在流水线环境下同时完成译码、旁路选择、暂停控制、flush 控制以及写回/访存副作用约束。该模块的输入覆盖当前 IF/ID 指令字段以及 ID/EX、EX/MEM、MEM/WB 各级的关键状态，因此它能够判断当前指令是否与前序指令存在数据相关，也能够在分支重定向发生时让流水线优先清除错误路径。",
)
add_body(
    doc,
    "ControlUnit 的一个重要特点是将控制信号分为“译码控制”和“阶段动作控制”。译码控制信号以 Dec_* 形式输出，随指令一起进入 ID/EX 流水寄存器；阶段动作控制信号则直接控制当前周期实际发生的写回、访存和流水线推进。这种分层能避免控制信号在流水线中丢失语义，也能防止被 flush 后的无效指令继续产生体系结构副作用。",
)

add_signal_grid(
    doc,
    [
        ("Dec_RFWrite", "ID 阶段译码", "表示当前译码指令最终是否需要写寄存器，进入 ID/EX 后随指令推进。"),
        ("Dec_DMCtrl", "ID 阶段译码", "表示当前指令是否为数据存储器写操作，主要用于 sw。"),
        ("Dec_ALUSrcB", "ID 阶段译码", "选择 EX 阶段 ALU B 端来源，可为寄存器值、立即数或 B 型/S 型偏移。"),
        ("Dec_WDSel", "ID 阶段译码", "选择 WB 阶段写回数据来源，包括 ALU、MEM、PC+4。"),
        ("RFWrite", "MEM/WB 阶段动作", "由 memwb_valid 与 memwb_RFWrite 共同决定，确保只有有效指令写回。"),
        ("DMCtrl", "EX/MEM 阶段动作", "由 exmem_valid 与 exmem_DMCtrl 共同决定，防止 bubble 错误写存储器。"),
    ],
)

add_heading(doc, "1.2 指令译码与控制信号生成", 2)
add_body(
    doc,
    "在组合译码部分，ControlUnit 首先给所有控制信号设置安全默认值：不写寄存器、数据存储器读模式、立即数零扩展、ALU 默认加法、NPC 默认顺序执行。随后根据 opcode 进入不同译码分支，并结合 Funct3、Funct7 决定具体 ALU 操作。这样即使遇到未实现指令，也会退化为无副作用的空操作，不会错误写寄存器或写存储器。",
)

add_table(
    doc,
    ["指令类型", "译码依据", "控制信号重点", "设计含义"],
    [
        ("R 型", "opcode=0110011，Funct7/Funct3", "RFWrite=1，ALUSrcB=rs2，WDSel=ALU", "完成寄存器-寄存器运算，支持 ADD/SUB/AND/OR/XOR/SLL/SRL/SRA。"),
        ("I 型", "opcode=0010011，Funct3", "RFWrite=1，ALUSrcB=Imm", "ADDI 使用符号扩展，ORI 使用零扩展，结果写回 rd。"),
        ("lw", "opcode=0000011", "RFWrite=1，WDSel=MEM，ALUOp=ADD", "EX 级计算地址，MEM 级同步读，WB 级写回。"),
        ("sw", "opcode=0100011", "DMCtrl=WR，ALUSrcB=Offset", "EX 级计算写地址，MEM 级写入经旁路修正后的 rs2 数据。"),
        ("beq/bne", "opcode=1100011，Funct3", "NPCOp=Offset12，ALUOp=BR", "EX 级完成条件判断，NPC 模块比较预测结果与真实结果。"),
        ("jal/jalr", "opcode=1101111/1100111", "RFWrite=1，WDSel=PC，NPCOp=Offset20 或 rs", "写回返回地址 PC+4，同时改变控制流。"),
    ],
    [Cm(2.0), Cm(3.2), Cm(4.2), Cm(6.3)],
)

add_heading(doc, "1.3 有效位约束与副作用控制", 2)
add_body(
    doc,
    "流水线中的 flush 和 bubble 不能只清除指令字段，还必须清除所有可能改变体系结构状态的动作。本设计通过 valid 位约束解决这一问题：寄存器堆写回必须同时满足 memwb_valid 和 memwb_RFWrite，数据存储器写入必须同时满足 exmem_valid 和 exmem_DMCtrl。也就是说，即使某一级流水寄存器中保留了默认控制码，只要 valid 为 0，它就不会真正写寄存器或写存储器。",
)
add_body(
    doc,
    "这种设计使 flush 逻辑更加集中。分支预测失败时，PipeRedirect 会清空 IF/ID 与 ID/EX 中的错误路径指令；load-use 暂停时，PipeFlushIDEX 会在 ID/EX 插入 bubble；而后续是否产生写回、访存副作用统一由 valid 位控制。这样可以避免在多个模块中分别判断“这条指令是否被冲掉”，降低控制逻辑复杂度。",
)

add_note_box(
    doc,
    "设计要点",
    "ControlUnit 的核心不是单纯译码，而是把译码控制、valid 约束、旁路选择和暂停/清空策略放在同一个控制平面中统一决策。这样的好处是相关判断所需的信息集中、优先级清晰，且 flush 后不会留下隐藏副作用。",
)

add_heading(doc, "二、PC 更新与分支预测设计", 1)
add_heading(doc, "2.1 PC 与 NPC 的职责划分", 2)
add_body(
    doc,
    "PC 更新路径由 PC 与 NPC 两个模块协同完成。PC 模块本质上是带写使能和 flush 功能的取指状态寄存器：当 PCWrite 为 1 时，它在时钟上升沿把 NPC 写入 PC；当 PCWrite 为 0 时，PC 保持原值，用于配合 stall。除当前 PC 外，PC 模块还保存 IF/ID 级所需的 ifid_PC、ifid_PCA4、ifid_valid、ifid_pred_taken 和 ifid_pred_target，使预测信息能够随指令进入后续流水级。",
)
add_body(
    doc,
    "NPC 模块则负责“下一 PC 应该是什么”的组合选择。它一方面根据 ID 阶段指令进行静态预测，提前给出 PredTaken_id 和 PredTarget_id；另一方面在 EX 阶段获得真实分支结果、真实目标地址后，判断预测是否失败，并通过 PipeRedirect 触发重定向。这样 PC 模块不需要理解具体指令语义，只需按 NPC 和控制信号更新状态。",
)

add_signal_grid(
    doc,
    [
        ("PCWrite", "ControlUnit", "为 0 时保持 PC 和 IF/ID，用于 load-use、JALR 目标相关等暂停场景。"),
        ("PredTaken_id", "NPC 的 ID 阶段预测", "表示当前 ID 指令是否预测跳转。"),
        ("PredTarget_id", "NPC 的 ID 阶段预测", "表示预测跳转目标，可能来自 J 型偏移、B 型偏移或 JALR 目标计算。"),
        ("idex_pred_taken", "ID/EX 流水寄存器", "保存该指令在 ID 阶段的预测方向，用于 EX 阶段校验。"),
        ("idex_pred_target", "ID/EX 流水寄存器", "保存该指令在 ID 阶段的预测目标，用于 EX 阶段校验。"),
        ("PipeRedirect", "NPC 的 EX 阶段校验", "预测方向或目标错误时置位，触发 PC 修正和错误路径 flush。"),
    ],
)

add_heading(doc, "2.2 静态分支预测策略", 2)
add_body(
    doc,
    "本设计采用静态预测而不是动态分支历史表，主要考虑到实现复杂度、面积开销和课程设计验证难度。静态预测无需额外 RAM 或计数器，只需根据指令类型和偏移方向即可给出预测结果。虽然预测精度不如动态预测器，但对小规模 RV32I 测试程序和典型循环结构已经具有较好的实用性。",
)

add_table(
    doc,
    ["控制流类型", "预测规则", "预测目标计算", "原因"],
    [
        ("jal", "总是预测跳转", "IDPC + J-type offset", "jal 是无条件跳转，方向确定，越早改变 PC 越能减少控制冒险损失。"),
        ("jalr", "目标操作数可用时预测跳转", "(IDRsValue + IDImm32) & 0xfffffffe", "JALR 目标依赖 rs1，必须先保证 ID 阶段拿到可信数据。"),
        ("向后 B 型分支", "预测跳转", "IDPC + B-type offset", "循环尾部常使用负偏移回跳，预测跳转有利于循环场景。"),
        ("向前 B 型分支", "预测不跳转", "PC + 4", "条件跳过、异常分支等向前分支常不跳转，顺序取指更稳妥。"),
        ("普通指令", "不跳转", "PC + 4", "保持顺序执行。"),
    ],
    [Cm(2.6), Cm(3.0), Cm(4.2), Cm(5.9)],
)

add_body(
    doc,
    "对于 B 型分支，NPC 使用偏移量符号位判断方向：若 B 型偏移为负数，说明目标地址位于当前 PC 之前，即常见的循环回跳，预测为 taken；若偏移为正数，则预测为 not taken。对于 jalr，NPC 会优先使用 IDForwardValue1 作为 rs1 的值，这个值可能来自寄存器堆读口，也可能来自 EX/MEM、MEM/WB 或上一拍写回保持值的旁路。若 load 数据尚未稳定，ControlUnit 会关闭 IDJalrPredEn，避免使用错误目标进行预测。",
)

add_heading(doc, "2.3 PC 更新优先级与预测失败修正", 2)
add_body(
    doc,
    "NPC 的输出选择遵循明确优先级：第一优先级为 PipeRedirect，第二优先级为 ID 阶段预测跳转，最后才是顺序 PC+4。这样的优先级保证了预测失败修正不会被新的预测覆盖。例如某条分支在 EX 阶段发现预测错误时，同周期 ID 阶段即使又识别出一个预测跳转，也必须让 EX 阶段的真实重定向优先，否则错误路径可能继续扩大。",
)
add_table(
    doc,
    ["优先级", "条件", "NPC 取值", "流水线动作"],
    [
        ("1", "PipeRedirect=1", "真实目标或 idex_PCA4", "清空错误路径，PC 转向真实后继。"),
        ("2", "PredTaken_id=1", "PredTarget_id", "按 ID 阶段预测目标取指，并使顺序路径指令无效。"),
        ("3", "无重定向且不预测跳转", "PC + 4", "正常顺序执行。"),
    ],
    [Cm(2.0), Cm(4.0), Cm(4.2), Cm(5.5)],
)

add_body(
    doc,
    "预测校验发生在 EX 阶段。对于 beq/bne，ALU 给出 zero 结果后，NPC 根据 Funct3 判断真实分支方向；再把真实方向与 idex_pred_taken 比较，把真实目标与 idex_pred_target 比较。只要方向不同，或者 taken 方向下目标不一致，即产生 branch_mispredict。对于 jal 和 jalr，因为语义上必须跳转，所以主要检查预测是否 taken 以及目标地址是否正确。JALR 的真实目标还会执行最低位置零操作，符合 RISC-V 对间接跳转地址对齐的要求。",
)

add_heading(doc, "2.4 IF/ID 有效位维护", 2)
add_body(
    doc,
    "PC 模块不仅更新 PC，还维护 IF/ID 的有效位。当 PipeFlush 有效时，ifid_PC、ifid_PCA4 与 ifid_valid 被清零，表示当前取指路径上的指令已经无效。当 ID 阶段预测跳转时，下一拍 PC 更新到预测目标，但原本顺序取到的指令不会被标记为有效，这等价于主动丢弃顺序路径上的错误候选指令。该设计使预测正确时的代价较小，预测失败时也能通过 PipeRedirect 迅速恢复。",
)

add_heading(doc, "三、冒险处理机制设计", 1)
add_heading(doc, "3.1 冒险类型与总体策略", 2)
add_body(
    doc,
    "五级流水线提高了指令吞吐率，但也带来了数据冒险和控制冒险。数据冒险的本质是后续指令需要读取的寄存器结果尚未写回；控制冒险的本质是下一条 PC 在分支或跳转真实结果确定前存在不确定性。本设计采用“旁路优先、必要时暂停、错误路径清空”的策略：普通 ALU 相关尽量用旁路解决，load 相关由于同步存储器时序限制必须暂停，控制流预测失败则通过 PipeRedirect flush。",
)
add_body(
    doc,
    "ControlUnit 在 IF/ID 阶段根据当前指令类型生成 id_uses_rs1 和 id_uses_rs2，只对真实会读取的源寄存器进行相关检测。这样可以避免把立即数字段误认为源寄存器，也避免对 x0 的无意义相关判断。相关检测覆盖 ID/EX、EX/MEM、MEM/WB 级的目的寄存器和写回来源，并结合 WDSel 判断结果是否已经可以旁路。",
)

add_table(
    doc,
    ["当前指令类型", "使用 rs1", "使用 rs2", "相关处理意义"],
    [
        ("R 型", "是", "是", "两个 ALU 操作数都可能需要旁路或等待。"),
        ("I 型 / lw", "是", "否", "基址或 ALU A 端可能相关，立即数不参与相关。"),
        ("sw", "是", "是", "rs1 是地址基址，rs2 是写存储器数据，两者都可能相关。"),
        ("beq/bne", "是", "是", "分支比较依赖两个源操作数，错误数据会导致 PC 错误。"),
        ("jalr", "是", "否", "目标地址依赖 rs1，需要特别保证预测目标可靠。"),
        ("jal", "否", "否", "目标来自立即数，不需要寄存器源操作数。"),
    ],
    [Cm(3.0), Cm(2.0), Cm(2.0), Cm(8.7)],
)

add_heading(doc, "3.2 ALU 结果旁路设计", 2)
add_body(
    doc,
    "对普通 ALU 结果相关，流水线无需暂停。ControlUnit 为 EX 阶段两个源操作数分别产生 ForwardSelA、ForwardSelB 和对应 ForwardValueA、ForwardValueB。若 EX/MEM 阶段存在有效写回且目的寄存器与当前 EX 阶段源寄存器相同，并且写回来源不是 MEM，则优先选择 EX/MEM 结果；若没有命中，再检查 MEM/WB 阶段写回值；最后检查上一拍保持的 WBHoldValue。该优先级保证距离最近的生产者结果优先，避免旧值覆盖新值。",
)
add_body(
    doc,
    "旁路值的来源不仅包括 ALU 运算结果，也包括 jal/jalr 写回的 PC+4。ControlUnit 通过 exmem_WDSel 判断 EX/MEM 阶段写回来源：如果来源是 WDSel_FromPC，则旁路 exmem_PCA4；否则旁路 ALU_result_r。这样当后续指令立即读取链接寄存器时，不必等待 WB 阶段完成，也能拿到正确返回地址。",
)

add_table(
    doc,
    ["旁路来源", "适用结果", "选择条件", "说明"],
    [
        ("EX/MEM", "ALU 或 PC+4", "目的寄存器命中且不是 load", "最近生产者优先，解决相邻 ALU 相关。"),
        ("MEM/WB", "写回值 WD", "EX/MEM 未命中且 MEM/WB 命中", "解决间隔一条指令的相关。"),
        ("WBHoldValue", "上一拍写回值", "寄存器堆读口尚未体现新值时命中", "增强同步存储器和寄存器堆时序下的数据稳定性。"),
        ("寄存器堆读值", "RD1/RD2", "无旁路命中", "正常无相关路径。"),
    ],
    [Cm(2.8), Cm(3.0), Cm(5.0), Cm(4.9)],
)

add_heading(doc, "3.3 Store 数据旁路", 2)
add_body(
    doc,
    "store 指令有一个容易遗漏的相关点：写入数据来自 rs2，而不是 ALU 运算结果本身。如果 sw 紧跟在产生待存数据的指令之后，单纯给 ALU 输入做旁路还不够，因为 MEM 阶段真正写入数据存储器的是随流水线传递下来的 store data。本设计在 MUX_3to1_B 中输出 StoreDataOut，该值来自已经经过 ForwardSelB 修正的 rs2 数据。随后 StoreDataOut 被送入 EX/MEM 流水寄存器，最终在 MEM 阶段作为 PipeWD 写入数据存储器。",
)

add_note_box(
    doc,
    "示例",
    "若 add x5,x1,x2 后立即执行 sw x5,0(x3)，sw 在 EX 阶段需要用 x3 计算地址，同时还要把 x5 作为写存储器数据。ForwardSelB 命中 add 的结果后，StoreDataOut 会携带正确的 x5 值进入 EX/MEM，因此 MEM 阶段写入的数据不会是旧寄存器值。",
)

add_heading(doc, "3.4 Load-use 与同步 SRAM 约束", 2)
add_body(
    doc,
    "load-use 冒险不能简单用 EX/MEM 旁路解决。原因是当前数据存储器采用同步读方式，load 指令在 MEM 阶段给出地址后，读数据在时钟边沿后才稳定进入 RD/MEM-WB 路径。若紧随其后的指令立即进入 EX 阶段使用该数据，就会面临数据尚未稳定或组合路径过长的问题。因此本设计对 load-use 采用暂停策略。",
)
add_body(
    doc,
    "ControlUnit 分别检测 ID/EX 阶段 load 与 EX/MEM 阶段 load 对当前 IF/ID 指令的影响。若当前指令需要的 rs1 或 rs2 等于前序 load 的目的寄存器，且目的寄存器不是 x0，则产生 load_use_stall 或 exmem_load_use_stall。stall 有效时，PCWrite=0、IRWrite=0，使取指和译码阶段保持；同时 PipeFlushIDEX=1，使 ID/EX 插入 bubble。这样消费者指令会停留在 ID 阶段，直到 load 数据进入稳定写回或保持路径后再继续执行。",
)

add_table(
    doc,
    ["周期", "load 所在级", "consumer 所在级", "控制动作", "目的"],
    [
        ("C0", "ID/EX", "IF/ID", "PCWrite=0，IRWrite=0，ID/EX 插入 bubble", "等待 load 地址计算进入后续阶段。"),
        ("C1", "EX/MEM", "IF/ID", "继续 stall", "等待同步数据存储器读数进入稳定路径。"),
        ("C2", "MEM/WB", "ID/EX", "取消 stall，consumer 推进", "可通过写回值或 WBHoldValue 获得正确数据。"),
        ("C3", "WB/保持", "EX", "正常执行并使用旁路结果", "消费者使用稳定数据完成运算或比较。"),
    ],
    [Cm(1.6), Cm(2.6), Cm(2.8), Cm(5.0), Cm(3.7)],
)

add_heading(doc, "3.5 Load-branch 与 JALR 目标相关", 2)
add_body(
    doc,
    "分支指令虽然不写回寄存器，但它对源操作数的正确性要求更高，因为比较结果会直接影响 PC。若 lw 后紧跟 beq/bne，分支比较使用的 rs1 或 rs2 可能正是 load 的目的寄存器。由于 B 型分支被纳入 id_uses_rs1 和 id_uses_rs2 判断，load-branch 会自动触发与 load-use 相同的暂停逻辑，直到比较数据可用后再进入 EX 阶段。这样可以避免分支方向判断错误导致整条流水线走向错误路径。",
)
add_body(
    doc,
    "JALR 的特殊性在于它的目标地址依赖 rs1，并且为了减少跳转损失，设计希望尽量在 ID 阶段计算预测目标。如果 JALR 的 rs1 来自普通 ALU 结果，ControlUnit 可以通过 IDForwardValue1 从 EX/MEM 或 MEM/WB 旁路获得值；如果生产者仍在 ID/EX 阶段且结果尚未形成，则 jalr_id_stall 暂停一拍；如果 rs1 来自尚未稳定的 load，IDJalrPredEn 会关闭 ID 阶段预测，避免基于错误数据跳转。后续 EX 阶段计算真实目标后，通过 PipeRedirect 修正 PC。",
)

add_table(
    doc,
    ["场景", "风险", "处理方式"],
    [
        ("lw 后接 ALU 指令", "ALU 操作数使用未稳定 load 数据", "暂停到 load 进入 MEM/WB 或 WBHoldValue 路径。"),
        ("lw 后接 beq/bne", "分支比较方向错误，PC 走错", "按 load-use 逻辑暂停，分支延后比较。"),
        ("ALU 后接 jalr", "ID 阶段目标值暂不可用", "必要时 jalr_id_stall 一拍，再通过 ID 旁路预测。"),
        ("lw 后接 jalr", "ID 阶段预测目标不可靠", "关闭 IDJalrPredEn，等待 EX 阶段真实目标重定向。"),
    ],
    [Cm(3.2), Cm(5.0), Cm(7.5)],
)

add_heading(doc, "3.6 控制冒险与 Flush 机制", 2)
add_body(
    doc,
    "控制冒险通过预测和修正两步处理。ID 阶段发现 jal、可预测 jalr 或向后 B 型分支时，会提前给出预测方向和目标，并把预测元信息随指令保存到流水寄存器。EX 阶段得到真实条件和真实目标后进行比较，若发现预测方向或预测目标不一致，则置位 PipeRedirect。此时 PC 更新到真实目标，IF/ID 与 ID/EX 中错误路径指令被清空，后续副作用又由 valid 位屏蔽，因此错误路径不会改变寄存器堆或数据存储器。",
)
add_body(
    doc,
    "在优先级上，PipeRedirect 高于 stall。若某一周期既存在暂停条件又存在预测失败修正，设计选择先修正 PC 并清除错误路径，而不是继续保持旧指令。这一点非常关键：stall 是为了等待正确数据，而 PipeRedirect 表示当前路径本身已经错误，继续保持错误路径只会延长恢复时间。因此 ControlUnit 中 stall 与 PipeRedirect 互斥处理，保证重定向优先。",
)

add_heading(doc, "四、设计总结", 1)
add_body(
    doc,
    "综上，本设计通过 ControlUnit、PC 和 NPC 的分工，构建了一个面向五级流水线的集中式控制体系。ControlUnit 负责指令译码、valid 约束、旁路选择和暂停/清空控制；PC 负责保存取指状态及 IF/ID 元信息；NPC 负责静态预测、真实目标计算和预测失败重定向。三者配合后，处理器可以在普通 ALU 相关、store 数据相关、load-use、load-branch、JAL/JALR 和分支预测失败等场景下保持正确执行。",
)
add_body(
    doc,
    "该方案的核心思路可以概括为三点：第一，能旁路的结果尽量旁路，减少不必要的流水线停顿；第二，对同步 SRAM 导致的 load 数据时序问题采用明确的 stall 与 bubble 策略，保证消费者只使用稳定数据；第三，对控制流采用静态预测提高常见场景效率，并在 EX 阶段用 PipeRedirect 统一修正错误预测。整体设计兼顾了实现复杂度、时序稳定性和验证可观察性，适合作为 RV32I 子集五级流水线 CPU 的控制通路实现方案。",
)

add_heading(doc, "4.1 设计取舍与验证关注点", 2)
add_body(
    doc,
    "从设计取舍看，本处理器没有引入复杂动态预测器，也没有为了追求极限 CPI 而让 load 数据走很长的组合旁路。相反，设计选择把关键路径控制在较稳健的范围内：ALU 与 PC+4 结果通过多级旁路快速转发，load 结果等待同步存储器读出稳定后再被消费者使用，控制流则依靠轻量级静态预测减少常见跳转损失。该策略更适合课程设计和 FPGA/仿真环境，因为它便于观察、便于定位问题，也更容易用波形证明正确性。",
)
add_table(
    doc,
    ["关注点", "关键观察信号", "预期现象"],
    [
        ("译码与副作用", "Dec_*、RFWrite、DMCtrl、各级 valid", "无效指令不写寄存器、不写数据存储器，flush 后副作用被屏蔽。"),
        ("PC 更新", "PC、NPC、PCWrite、PipeRedirect", "stall 时 PC 保持；预测或重定向时 PC 转到对应目标。"),
        ("静态预测", "PredTaken_id、PredTarget_id、idex_pred_*", "jal 预测跳转，向后分支预测跳转，预测信息随流水线推进。"),
        ("数据旁路", "ForwardSelA/B、ForwardValueA/B、WBHoldValue", "ALU 相关无需暂停，消费者在 EX 阶段使用最新生产者结果。"),
        ("load 相关", "load_use_stall、exmem_load_use_stall、PipeFlushIDEX", "load-use/load-branch 触发暂停并插入 bubble，直到数据稳定。"),
        ("控制冒险", "branch_mispredict、PipeRedirect、ifid_valid、idex_valid", "预测失败后错误路径指令被清空，真实目标重新取指。"),
    ],
    [Cm(3.0), Cm(5.3), Cm(7.4)],
)
add_body(
    doc,
    "因此，在撰写仿真或验收部分时，可以围绕上述信号组织波形证据：先展示普通 ALU 旁路无停顿，再展示 load-use 的两级等待，最后展示分支预测失败时的 PC 修正和 valid 清空。这样既能说明功能结果正确，也能说明流水线控制时序符合设计预期。",
)

doc.save(OUT)
print(OUT)
