from pathlib import Path

from docx import Document
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor


OUT = Path("artifacts/核心控制模块与PC更新分支预测设计.docx")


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


def set_cell_text(cell, text, bold=False, align="left", size=9.2):
    cell.text = ""
    p = cell.paragraphs[0]
    p.alignment = {
        "left": WD_ALIGN_PARAGRAPH.LEFT,
        "center": WD_ALIGN_PARAGRAPH.CENTER,
        "right": WD_ALIGN_PARAGRAPH.RIGHT,
    }[align]
    p.paragraph_format.line_spacing = 1.15
    run = p.add_run(text)
    set_font(run, "宋体", size, bold=bold)
    cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
    set_cell_margins(cell)


def style_table(table, widths=None):
    table.style = "Table Grid"
    table.autofit = False
    if widths:
        for row in table.rows:
            for idx, width in enumerate(widths):
                row.cells[idx].width = Cm(width)
    for row in table.rows:
        for cell in row.cells:
            set_cell_margins(cell)


def style_doc(doc):
    section = doc.sections[0]
    section.top_margin = Cm(2.2)
    section.bottom_margin = Cm(2.0)
    section.left_margin = Cm(2.45)
    section.right_margin = Cm(2.25)

    styles = doc.styles
    normal = styles["Normal"]
    normal.font.name = "宋体"
    normal._element.rPr.rFonts.set(qn("w:eastAsia"), "宋体")
    normal.font.size = Pt(10.5)
    normal.paragraph_format.line_spacing = 1.25
    normal.paragraph_format.space_after = Pt(6)

    for name, size, color, before, after in [
        ("Heading 1", 16, "1F4E79", 12, 8),
        ("Heading 2", 13, "1F4E79", 10, 6),
        ("Heading 3", 11.5, "2F6F8F", 8, 4),
    ]:
        st = styles[name]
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
    p.paragraph_format.space_before = Pt(3)
    p.paragraph_format.space_after = Pt(7)
    run = p.add_run(text)
    set_font(run, "宋体", 9, color="5A6773")


def add_code(doc, lines):
    table = doc.add_table(rows=1, cols=1)
    style_table(table, [15.3])
    cell = table.rows[0].cells[0]
    shade_cell(cell, "F5F7FA")
    cell.text = ""
    p = cell.paragraphs[0]
    p.paragraph_format.line_spacing = 1.05
    run = p.add_run("\n".join(lines))
    run.font.name = "Consolas"
    run._element.rPr.rFonts.set(qn("w:eastAsia"), "Consolas")
    run.font.size = Pt(8.8)
    doc.add_paragraph().paragraph_format.space_after = Pt(1)


def add_flow(doc, caption, steps):
    table = doc.add_table(rows=1, cols=len(steps))
    style_table(table, [15.3 / len(steps)] * len(steps))
    for idx, step in enumerate(steps):
        cell = table.rows[0].cells[idx]
        shade_cell(cell, "EEF6FB" if idx % 2 == 0 else "F7FBFD")
        set_cell_text(cell, step, bold=True, align="center", size=8.8)
    add_caption(doc, caption)


def add_interface_table(doc, caption, rows):
    add_caption(doc, caption)
    table = doc.add_table(rows=1, cols=4)
    headers = ["接口类别", "信号", "方向/位宽", "功能说明"]
    for idx, h in enumerate(headers):
        set_cell_text(table.rows[0].cells[idx], h, bold=True, align="center")
        shade_cell(table.rows[0].cells[idx], "D9EAF7")
    for category, signal, width, desc in rows:
        cells = table.add_row().cells
        for idx, text in enumerate([category, signal, width, desc]):
            set_cell_text(cells[idx], text, align="center" if idx < 3 else "left", size=8.8)
    style_table(table, [2.4, 4.2, 2.8, 5.9])


def add_control_unit_interfaces(doc):
    rows = [
        ("时钟复位", "clk, rst", "input", "为 WBHoldValue 等时序保持逻辑提供时钟和复位。"),
        ("译码输入", "opcode, Funct3, Funct7", "input", "来自 IR 输出的指令字段，用于区分 16 条指令并生成基本控制信号。"),
        ("ID 状态", "ifid_valid, rs1_curr, rs2_curr", "input", "标记 IF/ID 指令是否有效，并提供当前指令源寄存器编号。"),
        ("ID 数据", "id_RD1_in", "input [31:0]", "ID 阶段读出的 rs1 数据，是 jalr 预测的默认数据来源。"),
        ("ID/EX 状态", "idex_valid, idex_RFWrite_in, idex_WDSel_in, idex_WR_in", "input", "用于判断 ID/EX 中的生产者是否为 load 或可写回指令。"),
        ("ID/EX 数据", "idex_rs1_in, idex_rs2_in, idex_RD1_in, idex_RD2_in", "input", "提供 EX 阶段消费者的源寄存器编号和寄存器原值。"),
        ("EX/MEM 状态", "exmem_valid, exmem_RFWrite_in, exmem_WR_in, exmem_WDSel_in", "input", "用于 EX/MEM 到 EX 的前递判断，同时屏蔽 load 的过早前递。"),
        ("EX/MEM 数据", "exmem_ALU_in, exmem_PCA4_in", "input [31:0]", "提供 EX/MEM 阶段可前递的 ALU 结果或 jal/jalr 链接值。"),
        ("MEM/WB 状态", "memwb_valid, memwb_RFWrite_in, memwb_WR_in, memwb_WDSel_in", "input", "用于 MEM/WB 前递判断和 RF 写回控制。"),
        ("MEM/WB 数据", "memwb_value_in", "input [31:0]", "当前写回阶段的最终写回值。"),
        ("重定向输入", "PipeRedirect", "input", "来自 NPC 的预测失败重定向信号，优先级高于普通 stall。"),
        ("译码输出", "Dec_RFWrite, Dec_DMCtrl, Dec_ExtSel, Dec_ALUSrcA/B, Dec_NPCOp, Dec_WDSel, Dec_ALUOp", "output", "ID 阶段生成并送入 ID/EX 流水寄存器的控制信号。"),
        ("全局控制", "PCWrite, IRWrite, InsMemRW, PipeFlushIDEX", "output", "控制前端冻结、IR 保持和 ID/EX 气泡注入。"),
        ("执行控制", "ALUSrcA, ALUSrcB, ALUOp, NPCOp", "output", "从 ID/EX 控制信号导出，用于 EX 阶段 ALU 和 NPC 计算。"),
        ("访存写回", "RFWrite, DMCtrl, WDSel, RegSel, ExtSel", "output", "驱动 RF、DM、写回选择和立即数扩展相关路径。"),
        ("前递输出", "IDForwardValue1, ForwardValueA, ForwardValueB", "output [31:0]", "分别提供 ID 阶段 jalr 预测数据和 EX 阶段 ALU 两端最终操作数。"),
        ("特殊控制", "IDJalrPredEn, WBHoldValue", "output", "前者控制 jalr 是否允许 ID 预测，后者保存后一拍写回值用于缩短 load 路径。"),
    ]
    doc.add_page_break()
    add_interface_table(doc, "表 4-1 ControlUnit 输入接口说明", rows[:11])
    doc.add_page_break()
    add_interface_table(doc, "表 4-2 ControlUnit 输出接口说明", rows[11:])


def add_pc_interface(doc):
    rows = [
        ("时钟复位", "clk, rst", "input", "驱动 PC 和 IF/ID 寄存器更新，复位时清空 PC 与 IF/ID 有效位。"),
        ("前端控制", "PCWrite", "input", "为 0 时冻结 PC 和 IF/ID，用于 load-use 或 jalr 相关停顿。"),
        ("下一地址", "NPC", "input [31:0]", "来自 NPC 模块的下一拍 PC 值，可能是 PC+4、预测目标或重定向目标。"),
        ("冲刷控制", "PipeFlush", "input", "预测失败时清空 IF/ID 中的错误路径指令。"),
        ("ID 预测", "IDPredTaken_in", "input", "ID 阶段预测跳转标志，影响 ifid_valid 和 PC 下一拍取值。"),
        ("ID 预测目标", "IDPredTarget_in", "input [31:0]", "ID 阶段预测得到的跳转目标地址。"),
        ("PC 输出", "PC", "output [31:0]", "当前取指地址，送入 IM 地址端。"),
        ("IF/ID 信息", "ifid_PC, ifid_PCA4, ifid_valid", "output", "保存进入 ID 阶段的指令 PC、PC+4 和有效位。"),
        ("预测信息", "ifid_pred_taken, ifid_pred_target", "output", "随 IF/ID 指令进入流水线的预测方向和预测目标。"),
    ]
    add_interface_table(doc, "表 5-1 PC 模块接口说明", rows)


def add_npc_interface(doc):
    rows = [
        ("基本输入", "PC, NPCOp, Offset12, Offset20, rs", "input", "支持顺序 PC+4、分支偏移、jal 偏移和 jalr 目标计算。"),
        ("写回辅助", "wb_PCA4_in", "input [31:0]", "输出 PCA4 用于写回链路，避免顶层额外连线。"),
        ("ID 指令", "IDOpcode, IDFunct3, IDPC, IDValid", "input", "ID 阶段预测所需的指令类型、PC 和有效位。"),
        ("ID jalr 数据", "IDRsValue, IDImm32, IDJalrPredEn", "input", "jalr 在 ID 阶段预测目标时使用的 rs1 值、立即数和预测使能。"),
        ("EX 指令", "idex_opcode, idex_Funct3, idex_valid", "input", "EX 阶段确认实际控制流类型和分支条件。"),
        ("EX 地址", "idex_PC, idex_PCA4, idex_Offset, idex_Offset20, idex_Imm32", "input", "EX 阶段计算实际目标地址和顺序恢复地址。"),
        ("预测寄存", "idex_pred_taken, idex_pred_target", "input", "ID/EX 中保存的预测方向和预测目标，用于与实际结果比较。"),
        ("执行数据", "zero, rs_ex", "input", "zero 用于 beq/bne 判断，rs_ex 用于 jalr 实际目标计算。"),
        ("地址输出", "PCA4, NPC", "output [31:0]", "PCA4 用于写回，NPC 用于驱动 PC 下一拍更新。"),
        ("预测输出", "PredTaken_id, PredTarget_id", "output", "ID 阶段生成的预测跳转标志和目标。"),
        ("重定向输出", "PipeRedirect", "output", "EX 阶段发现预测错误时置位，用于冲刷并修正前端。"),
    ]
    add_interface_table(doc, "表 5-2 NPC 模块接口说明", rows)


def add_decode_table(doc):
    rows = [
        ("R 型", "add/sub/and/or/xor/sll/srl/sra", "RFWrite=1, ALUOp 由 funct 决定", "ALU 运算结果写回 rd。"),
        ("I 型", "addi/ori", "RFWrite=1, ALUSrcB=Imm, ExtSel 按指令选择", "立即数参与 ALU 运算并写回。"),
        ("Load", "lw", "RFWrite=1, WDSel=FromMEM, ALUSrcB=Imm", "ALU 计算地址，DM 读出数据写回。"),
        ("Store", "sw", "DMCtrl=WR, ALUSrcB=Offset", "ALU 计算地址，RD2 或前递数据写入 DM。"),
        ("Branch", "beq/bne", "NPCOp=Offset12, ALUOp=BR", "EX 阶段比较并确认实际跳转方向。"),
        ("JAL", "jal", "NPCOp=Offset20, WDSel=FromPC, RFWrite=1", "跳转到 J 型目标，并写回 PC+4。"),
        ("JALR", "jalr", "NPCOp=rs, WDSel=FromPC, RFWrite=1", "使用 rs1+imm 计算目标，并写回 PC+4。"),
    ]
    table = doc.add_table(rows=1, cols=4)
    headers = ["指令类型", "覆盖指令", "主要控制信号", "作用"]
    for idx, h in enumerate(headers):
        set_cell_text(table.rows[0].cells[idx], h, bold=True, align="center")
        shade_cell(table.rows[0].cells[idx], "D9EAF7")
    for row in rows:
        cells = table.add_row().cells
        for idx, text in enumerate(row):
            set_cell_text(cells[idx], text, align="center" if idx < 2 else "left", size=8.8)
    style_table(table, [2.4, 4.2, 4.6, 4.1])
    add_caption(doc, "表 4-3 指令译码与主要控制信号关系")


def add_prediction_table(doc):
    rows = [
        ("普通指令", "不跳转", "PC + 4", "按顺序执行。"),
        ("jal", "预测跳转", "IDPC + J 型立即数", "无条件跳转，目标可在 ID 阶段得到。"),
        ("beq/bne 负偏移", "预测跳转", "IDPC + B 型立即数", "适合循环回跳场景。"),
        ("beq/bne 正偏移", "预测不跳转", "PC + 4", "更符合常见 if/else 跳过路径。"),
        ("jalr", "rs1 可用时预测跳转", "(IDForwardValue1 + imm) & ~1", "若存在 load 相关风险，则禁止 ID 阶段预测。"),
    ]
    table = doc.add_table(rows=1, cols=4)
    headers = ["指令类型", "预测方向", "预测目标", "说明"]
    for idx, h in enumerate(headers):
        set_cell_text(table.rows[0].cells[idx], h, bold=True, align="center")
        shade_cell(table.rows[0].cells[idx], "D9EAF7")
    for row in rows:
        cells = table.add_row().cells
        for idx, text in enumerate(row):
            set_cell_text(cells[idx], text, align="center" if idx < 3 else "left", size=8.8)
    style_table(table, [3.3, 3.2, 4.5, 4.3])
    add_caption(doc, "表 5-3 ID 阶段静态预测策略")


def build():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    doc = Document()
    style_doc(doc)

    title = doc.add_heading("核心控制模块与 PC 更新/预测重定向设计", level=1)
    title.alignment = WD_ALIGN_PARAGRAPH.LEFT

    doc.add_heading("4. 核心控制模块设计", level=1)
    doc.add_heading("4.1 ControlUnit 模块功能概述", level=2)
    add_para(
        doc,
        "ControlUnit 是本流水线处理器中最核心的控制模块，承担指令译码、控制信号生成、数据冒险判断、"
        "停顿与冲刷控制以及旁路数据选择等功能。该模块主要工作在译码阶段，但其输入覆盖 IF/ID、ID/EX、"
        "EX/MEM 和 MEM/WB 多个流水线阶段，因此能够根据全局流水线状态决定当前指令是否可以继续推进，"
        "以及执行阶段应当使用来自寄存器堆、EX/MEM、MEM/WB 还是 WBHold 的操作数。",
    )
    add_para(
        doc,
        "与单纯的组合译码模块不同，本设计中的 ControlUnit 同时包含一部分时序保持逻辑。"
        "WBHoldValue 会将写回阶段的数据再保持一拍，配合 forwarding 网络使用，从而避免 load 数据直接从同步 SRAM "
        "读出端穿过较长组合路径进入寄存器堆旁路或 ALU 输入选择。这样做牺牲了部分紧邻 load-use 场景的 CPI，"
        "但有利于改善综合后的关键路径长度，并使同步存储器宏单元的时序边界更加清晰。",
    )
    add_control_unit_interfaces(doc)

    doc.add_heading("4.2 指令译码与控制信号生成", level=2)
    add_para(
        doc,
        "ControlUnit 首先根据 IF/ID 阶段指令的 opcode、Funct3 和 Funct7 字段生成译码控制信号。"
        "这些信号以 Dec_ 前缀输出，并随当前指令一起写入 ID/EX 流水寄存器。进入后续阶段后，"
        "模块再根据 ID/EX、EX/MEM 或 MEM/WB 中保存的控制信息导出实际用于 ALU、DM、RF 和 NPC 的控制信号。"
        "这种做法保证了每条指令携带自己的控制信息向后推进，而不是始终使用当前 ID 阶段指令的控制信号。",
    )
    add_decode_table(doc)
    add_para(
        doc,
        "译码逻辑中还显式判断当前指令是否真正使用 rs1 和 rs2。R 型指令、sw 和 beq/bne 同时使用两个源寄存器；"
        "I 型运算、lw 和 jalr 使用 rs1；jal 不依赖通用寄存器。该分类用于后续冒险判断，能够避免把无意义字段错误地"
        "当作源寄存器。例如 addi 指令编码中的 rs2 位置实际上是立即数字段的一部分，如果不加区分地参与比较，"
        "可能会产生不必要的 stall。",
    )

    doc.add_heading("4.3 stall / flush / valid 控制", level=2)
    add_para(
        doc,
        "流水线控制中，stall、flush 和 valid 分别承担不同角色。stall 用于冻结前端，使 PC 和 IR 暂停更新；"
        "flush 用于清除错误路径或注入 bubble；valid 用于标记某一级流水线中的内容是否为真实有效指令。"
        "ControlUnit 通过 PCWrite、IRWrite 和 PipeFlushIDEX 三类信号协调这些行为：当发生普通数据相关停顿时，"
        "PCWrite 和 IRWrite 被拉低，IF/ID 保持当前消费者指令不变，同时 PipeFlushIDEX 置位，在 ID/EX 中注入空操作，"
        "让生产者继续向后推进。",
    )
    add_code(
        doc,
        [
            "stall = (load_use_stall || exmem_load_use_stall || jalr_id_stall) && !PipeRedirect;",
            "PCWrite      = !stall;",
            "IRWrite      = !stall;",
            "PipeFlushIDEX = stall || PipeRedirect;",
        ],
    )
    add_para(
        doc,
        "PipeRedirect 的优先级高于普通 stall。若 EX 阶段已经确认预测失败，前端必须立即被修正到实际下一条 PC，"
        "不能因为普通 stall 继续保持错误路径上的 IF/ID 指令。因此 stall 生成时与 !PipeRedirect 相与，"
        "当重定向发生时优先执行冲刷和 PC 修正。valid 位则继续在各级流水寄存器中传播，用于屏蔽 bubble 对寄存器堆和数据存储器的写入。",
    )

    doc.add_heading("4.4 forwarding 控制", level=2)
    add_para(
        doc,
        "本设计将 forwarding 的比较条件和最终数据选择均放在 ControlUnit 中完成。EX/MEM 级可前递的条件是："
        "该级指令有效、需要写回、目标寄存器不是 x0，并且写回来源不是内存读数据。最后一个条件十分关键，"
        "因为 load 指令在 EX/MEM 阶段尚不能提供稳定可用的数据。MEM/WB 级前递同样要求指令有效、需要写回、"
        "目标寄存器非 x0，且当前设计中不直接从 MEM/WB 的 load 数据做长路径前递，而是通过 WBHoldValue 进入后一拍保持路径。",
    )
    add_para(
        doc,
        "ForwardValueA 和 ForwardValueB 分别作为 ALU A、B 端口的真实操作数。若 EX/MEM 命中，优先选择 EX/MEM 中的结果；"
        "若 EX/MEM 不命中而 MEM/WB 命中，则选择当前写回值；若 WBHold 命中，则选择打一拍后的 WBHoldValue；"
        "若均不命中，则使用 ID/EX 流水寄存器中保存的 RD1_r 或 RD2_r。IDForwardValue1 是 ID 阶段专用的前递数据，"
        "主要服务于 jalr 预测目标计算，使 jalr 在 rs1 来自普通 ALU 或链接类指令时尽可能减少等待。",
    )
    add_code(
        doc,
        [
            "ForwardValueA = match_ex_rs1_exmem ? exmem_forward_value :",
            "                match_ex_rs1_memwb ? memwb_value_in      :",
            "                match_ex_rs1_wb    ? WBHoldValue         : idex_RD1_in;",
            "",
            "ForwardValueB = match_ex_rs2_exmem ? exmem_forward_value :",
            "                match_ex_rs2_memwb ? memwb_value_in      :",
            "                match_ex_rs2_wb    ? WBHoldValue         : idex_RD2_in;",
        ],
    )

    doc.add_heading("4.5 load-use 等特殊冒险处理", level=2)
    add_para(
        doc,
        "load-use 是当前设计中最特殊的数据冒险。由于数据存储器采用同步 SRAM 思路，load 的返回数据不能在同一个周期内"
        "直接穿过写回选择、寄存器堆旁路和 ALU 输入选择等多级组合逻辑。因此，当 IF/ID 中的消费者指令依赖 ID/EX "
        "阶段的 load 结果时，ControlUnit 产生 load_use_stall；当该 load 推进到 EX/MEM 后，消费者仍停留在 IF/ID，"
        "若依赖关系仍成立，则产生 exmem_load_use_stall。通过连续冻结前端并向 ID/EX 注入 bubble，消费者被推迟到数据"
        "可由后续稳定路径提供时再进入执行阶段。",
    )
    add_para(
        doc,
        "对于 load-branch 和 load-jalr，问题更加敏感。branch 的比较结果会影响 PC 方向，如果比较操作数来自尚未稳定的 load 数据，"
        "就可能造成错误分支方向；jalr 的目标地址依赖 rs1，若 rs1 来自 load，则 ID 阶段无法可靠计算预测目标。"
        "因此，id_jalr_load_hazard 会禁止 ID 阶段 jalr 预测，IDJalrPredEn 被拉低；若 rs1 来自 ID/EX 中尚未完成的普通写回指令，"
        "jalr_id_stall 则会让 jalr 等待一拍，使前递条件成熟后再预测或执行。",
    )

    doc.add_heading("4.6 ControlUnit 模块工作流程", level=2)
    add_flow(
        doc,
        "图 4-1 ControlUnit 工作流程",
        ["读取指令字段", "生成 Dec 控制", "判断 rs1/rs2 使用", "检测冒险", "生成 stall/flush", "输出前递数据"],
    )
    add_para(
        doc,
        "ControlUnit 的工作流程可以概括为六步：首先读取当前 IF/ID 指令字段并完成基本译码；其次根据 opcode 判断当前指令"
        "是否使用 rs1、rs2；然后比较当前源寄存器与 ID/EX、EX/MEM、MEM/WB、WBHold 中的目的寄存器，判断是否存在 RAW 相关；"
        "若相关可以通过旁路解决，则生成 ForwardValueA、ForwardValueB 或 IDForwardValue1；若相关来自尚不可用的 load 数据或 jalr "
        "目标尚不稳定，则产生 stall；最后，根据 stall 与 PipeRedirect 的优先级关系生成 PCWrite、IRWrite 和 PipeFlushIDEX，"
        "推动流水线正确前进或冲刷。",
    )

    doc.add_heading("5. PC 更新与分支预测设计", level=1)
    doc.add_heading("5.1 PC/NPC 模块功能概述", level=2)
    add_para(
        doc,
        "PC 与 NPC 共同完成处理器前端的取指地址维护和控制流更新。PC 模块保存当前取指地址，并维护 IF/ID 阶段的 PC、PCA4、"
        "valid 以及预测信息；NPC 模块则根据顺序执行、ID 阶段预测和 EX 阶段重定向三类来源计算下一拍 PC。"
        "由于当前 IM 为严格上升沿同步读，IF 阶段无法立即知道当前指令内容，因此预测逻辑不能放在 IF 阶段，而是在指令进入 IF/ID "
        "后由 ID 阶段完成。",
    )
    add_para(
        doc,
        "这一设计使 PC/NPC 不仅负责分支预测，还负责普通顺序执行、jal/jalr 跳转、分支方向判断、预测失败后的重定向以及错误路径冲刷。"
        "因此，本节不将其简单称为分支预测模块，而是作为完整的 PC 更新与控制流恢复机制进行说明。",
    )

    doc.add_heading("5.2 PC 模块接口说明与关键逻辑", level=2)
    add_pc_interface(doc)
    add_para(
        doc,
        "PC 模块在复位时将 PC 清零，并清空 IF/ID 相关寄存器。正常情况下，当 PCWrite 为 1 时，PC 在时钟上升沿更新为 NPC；"
        "同时 IF/ID 保存旧 PC 和 PC+4，使同步 IM 在下一拍返回的指令能够与正确的 PC 对齐。当 PCWrite 为 0 时，PC 和 IF/ID "
        "保持不变，从而实现对前端的冻结。",
    )
    add_code(
        doc,
        [
            "if (PCWrite) begin",
            "    PC <= NPC;",
            "    ifid_PC <= PC;",
            "    ifid_PCA4 <= PC + 32'd4;",
            "    ifid_valid <= !IDPredTaken_in;",
            "end",
        ],
    )
    add_para(
        doc,
        "其中 ifid_valid <= !IDPredTaken_in 是 PC 模块中最关键的预测配合逻辑。当 ID 阶段发现当前指令预测跳转时，"
        "前端已经按顺序取来的下一条指令属于可能错误路径，因此将 IF/ID valid 置为 0，禁止其作为正常指令进入流水线。"
        "若 ID 阶段未预测跳转，则顺序取来的指令保持有效。PipeFlush 输入通常由 PipeRedirect 驱动，当 EX 阶段发现预测失败时，"
        "PC 模块清空 IF/ID，防止错误路径指令继续译码。",
    )

    doc.add_heading("5.3 NPC 模块接口说明与预测策略", level=2)
    add_npc_interface(doc)
    add_para(
        doc,
        "NPC 模块同时包含 ID 阶段预测和 EX 阶段校验两部分逻辑。在 ID 阶段，NPC 通过 IDOpcode、IDFunct3、IDPC、Offset12、"
        "Offset20、IDRsValue 和 IDImm32 判断是否需要预测跳转，并给出 PredTaken_id 与 PredTarget_id。"
        "在 EX 阶段，NPC 使用 ID/EX 中保存的预测信息和实际执行结果计算 actual_target_ex、branch_taken_ex 和 PipeRedirect。"
    )
    add_prediction_table(doc)
    add_para(
        doc,
        "静态预测策略采用简单的 BTFN 思想，即 backward taken, forward not taken。负偏移分支一般对应循环回跳，预测为跳转；"
        "正偏移分支一般对应条件跳过，预测为不跳转。jal 是无条件跳转，目标可由 IDPC 与 J 型立即数直接得到，因此始终预测跳转。"
        "jalr 的目标依赖 rs1，只有当 IDJalrPredEn 允许并且 rs1 可通过 IDForwardValue1 得到时，才在 ID 阶段预测跳转目标。",
    )

    doc.add_heading("5.4 JAL / JALR / Branch 的 PC 更新", level=2)
    add_para(
        doc,
        "对于普通顺序指令，NPC 默认选择 PC + 4。对于 jal，ID 阶段计算 IDPC 加 J 型立即数得到预测目标；"
        "EX 阶段再次根据 idex_PC 和 idex_Offset20 计算实际目标，并与 ID/EX 中保存的预测目标比较。"
        "对于 beq/bne，ID 阶段只根据偏移方向做静态预测，EX 阶段再根据 ALU 的 zero 结果和 Funct3 判断实际 taken，"
        "并计算实际下一条 PC。对于 jalr，ID 阶段可在 rs1 数据可靠时进行预测，EX 阶段则使用实际 ALU/前递后的 rs_ex 与立即数计算最终目标，"
        "并按 RISC-V 规范清除最低位。",
    )
    add_code(
        doc,
        [
            "PredTaken_id = id_pred_jal_taken || id_pred_jalr_taken || id_pred_btype_taken;",
            "",
            "actual_target_ex = (NPCOp == NPC_rs)       ? ((rs_ex_value + idex_Imm32) & 32'hffff_fffe) :",
            "                   (NPCOp == NPC_Offset20) ? (idex_PC + ex_offset21) :",
            "                   (NPCOp == NPC_Offset12) ? (idex_PC + ex_offset13) : idex_PCA4;",
        ],
    )

    doc.add_heading("5.5 预测失败后的流水线冲刷与重定向", level=2)
    add_para(
        doc,
        "预测是否正确在 EX 阶段确认。NPC 根据 ID/EX 中保存的预测方向和预测目标，结合实际分支方向与实际跳转目标，"
        "分别生成 branch_mispredict、jal_mispredict 和 jalr_mispredict。三者任意为真时，PipeRedirect 置位。"
        "PipeRedirect 一方面驱动 PC 模块清空 IF/ID，另一方面作为 NPC 选择的最高优先级，使下一拍 PC 被修正为实际下一条地址。",
    )
    add_code(
        doc,
        [
            "branch_mispredict = is_btype_ex &&",
            "    ((idex_pred_taken != branch_taken_ex) ||",
            "     (branch_taken_ex && (idex_pred_target != actual_target_ex)));",
            "",
            "PipeRedirect = branch_mispredict || jal_mispredict || jalr_mispredict;",
            "NPC = PipeRedirect ? ex_recovery_pc :",
            "      PredTaken_id ? PredTarget_id : (PC + 32'd4);",
        ],
    )
    add_para(
        doc,
        "当分支预测失败且实际不跳转时，恢复 PC 为 idex_PCA4；当分支实际跳转、jal 或 jalr 目标不一致时，恢复 PC 为 actual_target_ex。"
        "这样，前端总是按照重定向、ID 预测、顺序执行的优先级选择下一条 PC，既保证预测成功时减少等待，又保证预测失败时能够及时清除错误路径。",
    )

    doc.add_heading("5.6 PC/NPC 模块工作流程", level=2)
    add_flow(
        doc,
        "图 5-1 控制冒险预测与重定向处理流程",
        ["IF 同步取指", "ID 生成预测", "更新前端 valid/PC", "ID/EX 保存预测", "EX 计算实际 PC", "比较并重定向"],
    )
    add_para(
        doc,
        "PC/NPC 的完整工作流程如下：IF 阶段由 PC 给出取指地址，同步 IM 在下一拍返回指令；PC 模块将取指 PC 和 PC+4 "
        "保存到 IF/ID；ID 阶段 NPC 根据指令类型生成预测方向和目标；若预测跳转，则 PC 下一拍转向预测目标，同时将顺序取来的指令标记为无效；"
        "指令进入 EX 后，NPC 根据真实操作数、zero 结果和立即数计算实际下一条 PC；若预测与实际一致，流水线继续推进；"
        "若不一致，则 PipeRedirect 触发前端冲刷，并把 NPC 修正为实际下一条 PC。",
    )

    doc.save(OUT)


if __name__ == "__main__":
    build()
