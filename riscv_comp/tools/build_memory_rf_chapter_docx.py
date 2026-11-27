from pathlib import Path

from docx import Document
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor


OUT = Path("artifacts/存储系统与寄存器堆设计.docx")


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
    p.paragraph_format.line_spacing = 1.12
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


def add_interface_table(doc, caption, rows, widths=(2.5, 3.9, 2.7, 6.2)):
    add_caption(doc, caption)
    table = doc.add_table(rows=1, cols=4)
    headers = ["接口类别", "信号", "方向/位宽", "功能说明"]
    for idx, header in enumerate(headers):
        set_cell_text(table.rows[0].cells[idx], header, bold=True, align="center")
        shade_cell(table.rows[0].cells[idx], "D9EAF7")
    for category, signal, width, desc in rows:
        cells = table.add_row().cells
        for idx, text in enumerate([category, signal, width, desc]):
            set_cell_text(cells[idx], text, align="center" if idx < 3 else "left", size=8.8)
    style_table(table, list(widths))


def add_flow(doc, caption, steps):
    table = doc.add_table(rows=1, cols=len(steps))
    style_table(table, [15.3 / len(steps)] * len(steps))
    for idx, step in enumerate(steps):
        cell = table.rows[0].cells[idx]
        shade_cell(cell, "EEF6FB" if idx % 2 == 0 else "F7FBFD")
        set_cell_text(cell, step, bold=True, align="center", size=8.8)
    add_caption(doc, caption)


def add_im_section(doc):
    doc.add_heading("3.1 IM 指令存储器", level=2)
    doc.add_heading("3.1.1 模块功能概述", level=3)
    add_para(
        doc,
        "IM 模块用于保存处理器执行的指令序列，并向前端取指阶段提供当前 PC 对应的 32 位指令。"
        "本节讨论的是非 SRAM 的行为级实现，即通过 Verilog 寄存器数组 reg [31:0] memory [0:1023] "
        "描述 1024 个 32 位指令存储单元。仿真时，测试平台通过 $readmemh 将 hex 文件加载到 dut.U_IM.memory 中，"
        "从而完成程序初始化。"
    )
    add_para(
        doc,
        "由于当前处理器前端采用严格同步取指思路，IM 不再是组合读 ROM，而是在时钟上升沿根据地址更新输出 Ins。"
        "复位时模块输出 RISC-V NOP 指令 32'h0000_0013，避免复位后前端出现未知指令。正常运行时，只有 InsMemRW 与 PCWrite "
        "同时有效才读取 memory[addr]；当流水线因 load-use 或 jalr 等情况停顿时，PCWrite 被拉低，IM 输出保持上一拍结果，"
        "与 PC/IFID 的冻结保持一致。"
    )

    rows = [
        ("时钟复位", "clk", "input", "同步读指令存储器的时钟，上升沿更新 Ins。"),
        ("时钟复位", "rst", "input", "复位时输出 NOP 指令，清除前端未知状态。"),
        ("读控制", "InsMemRW", "input", "指令存储器读使能，当前设计中正常取指时保持有效。"),
        ("前端冻结", "PCWrite", "input", "与流水线停顿控制联动；为 0 时 IM 不读取新指令，Ins 保持不变。"),
        ("地址输入", "addr[11:2]", "input [11:2]", "来自 PC[11:2] 的字地址，用于访问 1024 深度指令数组。"),
        ("指令输出", "Ins", "output reg [31:0]", "同步读出的 32 位指令，送入 IR 组合输出后进入译码。"),
    ]
    add_interface_table(doc, "表 3-1 IM 模块接口说明", rows)

    doc.add_heading("3.1.2 关键逻辑分析", level=3)
    add_code(
        doc,
        [
            "always @(posedge clk or posedge rst) begin",
            "    if (rst) begin",
            "        Ins <= 32'h0000_0013;",
            "    end",
            "    else if (InsMemRW && PCWrite) begin",
            "        Ins <= memory[addr];",
            "    end",
            "end",
        ],
    )
    add_para(
        doc,
        "上述逻辑的核心是将取指行为与前端停顿绑定。PCWrite 为 1 时，PC 在同一时钟边沿更新为 NPC，"
        "IM 根据当前地址返回指令；下一拍该指令与 IF/ID 中保存的 PC 信息对齐。PCWrite 为 0 时，"
        "PC、IF/ID 与 IM 输出都保持不变，消费者指令停留在 ID 阶段，从而为数据冒险处理争取等待周期。"
    )
    add_flow(
        doc,
        "图 3-1 IM 工作流程",
        ["复位输出 NOP", "PC 给出字地址", "PCWrite 判断", "同步读 memory", "Ins 进入译码"],
    )


def add_dm_section(doc):
    doc.add_heading("3.2 DM 数据存储器", level=2)
    doc.add_heading("3.2.1 模块功能概述", level=3)
    add_para(
        doc,
        "DM 模块用于完成 load/store 指令的数据访存。本设计中的非 SRAM 版本同样采用寄存器数组 memory[0:1023] "
        "描述数据存储空间，每个单元宽度为 32 位。与单纯的数据存储器不同，当前 DM 还承担了 MEM/WB 流水寄存器的功能："
        "EX/MEM 阶段传来的 valid、RFWrite、WR、WDSel、PCA4 和 ALUResult 会在同一个时钟边沿进入 MEM/WB，"
        "供后续写回阶段使用。"
    )
    add_para(
        doc,
        "DM 的读写均采用时序逻辑。对于 store，当 DMCtrl 有效时，在时钟上升沿将 EX/MEM 阶段保存的 PipeWD 写入 memory[Addr]。"
        "对于 load，当 PipeValid 有效且 PipeWDSel 表示写回来源为内存时，RD 在时钟上升沿采样 memory[Addr]。"
        "这种写法使数据返回天然位于 MEM/WB 边界，有利于描述同步存储器行为，也便于后续替换为 SRAM 宏单元。"
    )

    rows = [
        ("访存地址", "Addr[11:2]", "input [11:2]", "来自 EX/MEM 阶段 ALU 结果的字地址，是当前流水线实际用于读写 memory 的地址。"),
        ("写数据", "PipeWD", "input [31:0]", "store 指令写入数据，来自 EX/MEM 阶段的 store_data。"),
        ("访存控制", "DMCtrl", "input", "数据存储器写控制；有效时执行 store 写入，否则按 load 条件读取。"),
        ("读数据", "RD", "output reg [31:0]", "load 读出的数据，送往写回数据选择器。"),
        ("流水有效", "PipeValid", "input", "EX/MEM 阶段指令有效标志，用于屏蔽 bubble 对 DM/MEMWB 的影响。"),
        ("写回控制", "PipeRFWrite, PipeWR, PipeWDSel", "input", "随访存阶段传递到 MEM/WB 的寄存器写回控制信息。"),
        ("写回数据", "PipePCA4, PipeALUResult", "input [31:0]", "随流水线传递的 PC+4 与 ALU 结果，用于 WB 阶段选择。"),
        ("MEM/WB 输出", "memwb_valid, memwb_RFWrite, memwb_WR, memwb_WDSel", "output reg", "MEM/WB 阶段保存的有效位和写回控制信号。"),
        ("MEM/WB 数据", "memwb_PCA4, memwb_ALU_result", "output reg [31:0]", "MEM/WB 阶段保存的 PC+4 与 ALU 结果。"),
        ("兼容接口", "WD", "input", "保留的写数据接口；当前流水线 store 写数据路径以 PipeWD 为准。"),
    ]
    doc.add_page_break()
    add_interface_table(doc, "表 3-2 DM 模块接口说明", rows)

    doc.add_heading("3.2.2 关键逻辑分析", level=3)
    add_code(
        doc,
        [
            "always @(posedge clk or posedge rst) begin",
            "    if (rst) begin",
            "        RD <= 32'b0;",
            "        memwb_valid <= 1'b0;",
            "        ...",
            "    end",
            "    else begin",
            "        if (DMCtrl) begin",
            "            memory[Addr] <= PipeWD;",
            "        end",
            "        else if (PipeValid && (PipeWDSel == WDSel_FromMEM)) begin",
            "            RD <= memory[Addr];",
            "        end",
            "",
            "        memwb_valid <= PipeValid;",
            "        memwb_RFWrite <= PipeRFWrite;",
            "        memwb_WR <= PipeWR;",
            "        memwb_WDSel <= PipeWDSel;",
            "        memwb_PCA4 <= PipePCA4;",
            "        memwb_ALU_result <= PipeALUResult;",
            "    end",
            "end",
        ],
    )
    add_para(
        doc,
        "该实现将访存数据与写回控制同步推进。store 指令只修改 memory，不需要进入写回；load 指令则在 MEM 阶段读取 RD，"
        "并由 MEM/WB 中保存的 WDSel 控制写回选择器选取内存数据。对于 ALU 类、jal 和 jalr 指令，DM 不读取 memory，"
        "但仍将 ALUResult 或 PCA4 对应的控制信息传递到 MEM/WB。这样可以让 WB 阶段统一从 ALU、MEM、PC+4 三类来源中选择写回值。"
    )
    add_flow(
        doc,
        "图 3-2 DM 工作流程",
        ["接收 EX/MEM", "判断 store/load", "同步写或读 memory", "更新 MEM/WB", "WB 选择写回"],
    )


def add_rf_section(doc):
    doc.add_heading("3.3 Regfile 通用寄存器堆", level=2)
    doc.add_heading("3.3.1 模块功能概述", level=3)
    add_para(
        doc,
        "Regfile 模块实现 RISC-V 通用寄存器堆，共包含 32 个 32 位寄存器。寄存器 x0 按照 RISC-V 规范保持为常数 0，"
        "因此写回逻辑会屏蔽 WR=0 的写操作，读端口在 RR1 或 RR2 为 0 时直接输出 32'h0。"
        "模块采用一个同步写端口和两个组合读端口，满足典型五级流水中 ID 阶段同时读取 rs1、rs2，WB 阶段写回 rd 的需求。"
    )
    add_para(
        doc,
        "当前 RF 内部不再放置复杂的写回旁路逻辑，而是保持较简单的“上升沿写、组合读”结构。RAW 冒险所需的选择由 ControlUnit "
        "统一计算 ForwardValueA、ForwardValueB 和 IDForwardValue1 完成。这样做可以减小寄存器堆模块本身的组合逻辑深度，"
        "也让冒险处理策略集中在控制模块中描述。"
    )

    rows = [
        ("读地址", "RR1, RR2", "input [4:0]", "两个组合读端口的源寄存器编号，通常对应指令中的 rs1、rs2。"),
        ("写地址", "WR", "input [4:0]", "写回目的寄存器编号，来自 WB 阶段写回控制。"),
        ("写数据", "WD", "input [31:0]", "写回数据，由写回选择器在 ALU、MEM、PC+4 之间选择得到。"),
        ("写控制", "RFWrite", "input", "寄存器写使能；与 WR!=0 同时满足时才在上升沿写入。"),
        ("时钟", "clk", "input", "寄存器堆写入时钟，读端口不依赖时钟。"),
        ("读数据", "RD1, RD2", "output [31:0]", "组合读出的两个源操作数，送往 ID/EX 或 ID 阶段预测相关路径。"),
    ]
    add_interface_table(doc, "表 3-3 Regfile 模块接口说明", rows)

    doc.add_heading("3.3.2 关键逻辑分析", level=3)
    add_code(
        doc,
        [
            "always @(posedge clk) begin",
            "    if (RFWrite && (WR != 5'b0)) begin",
            "        register[WR] <= WD;",
            "    end",
            "end",
            "",
            "assign RD1 = (RR1 == 5'b0) ? 32'h0 : register[RR1];",
            "assign RD2 = (RR2 == 5'b0) ? 32'h0 : register[RR2];",
        ],
    )
    add_para(
        doc,
        "写端口使用非阻塞赋值在时钟上升沿更新寄存器值。组合读端口则直接根据读地址选择寄存器数组中的内容，"
        "因此 ID 阶段可以在同一周期内得到源寄存器值。由于 x0 读端口被强制为 0，即使外部错误地尝试写 x0，"
        "也不会影响后续指令观察到的 x0 值。"
    )
    add_para(
        doc,
        "在流水线环境中，RF 读出的 RD1/RD2 不一定总是最终参与 ALU 运算的最新值。若生产者指令尚未写回，"
        "ControlUnit 会根据 ID/EX、EX/MEM、MEM/WB 等阶段的目的寄存器和写回状态产生前递结果。"
        "因此 RF 模块保持简单，数据相关处理交给外部前递网络与停顿机制完成。"
    )
    add_flow(
        doc,
        "图 3-3 Regfile 工作流程",
        ["WB 写回判断", "屏蔽 x0 写入", "ID 组合读 rs1/rs2", "x0 读恒零", "前递网络修正操作数"],
    )


def add_summary(doc):
    doc.add_heading("3.4 本节小结", level=2)
    add_para(
        doc,
        "本节介绍了非 SRAM 版本下的 IM、DM 和 Regfile 设计。IM 采用同步读指令数组，并通过 PCWrite 与前端停顿机制保持一致；"
        "DM 采用同步读写数据数组，同时承担 MEM/WB 流水寄存器功能；Regfile 采用同步写和组合读结构，保证 x0 恒为 0，"
        "并将复杂 RAW 相关处理交由外部控制与前递网络完成。三者共同构成处理器中指令获取、数据访存和操作数读写的基础存储系统。"
    )


def build():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    doc = Document()
    style_doc(doc)

    doc.add_heading("3. 存储系统与寄存器堆设计", level=1)
    add_para(
        doc,
        "存储系统和通用寄存器堆是处理器数据通路中最基础的状态单元。本设计在功能仿真版本中使用行为级寄存器数组描述 "
        "IM 和 DM，便于通过 $readmemh 加载测试程序、观察存储内容并进行功能验证。与后续面向综合的 SRAM 宏单元版本不同，"
        "本章主要说明非 SRAM 版本的模块功能、接口关系、时序行为以及其在五级流水线中的作用。"
    )
    add_para(
        doc,
        "从流水线角度看，IM 服务于 IF 阶段，负责根据 PC 返回指令；DM 服务于 MEM 阶段，负责 load/store 访存并向 WB 阶段传递控制信息；"
        "Regfile 服务于 ID 与 WB 两个阶段，分别承担源操作数读取和目的寄存器写回。三者虽然功能相对独立，但都必须与 stall、flush、"
        "valid 和 forwarding 机制配合，才能保证流水线在冒险情况下仍然维持正确的指令语义。"
    )

    add_im_section(doc)
    add_dm_section(doc)
    add_rf_section(doc)
    add_summary(doc)

    doc.save(OUT)


if __name__ == "__main__":
    build()
