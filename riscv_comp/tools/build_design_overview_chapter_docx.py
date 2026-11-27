from pathlib import Path

from docx import Document
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor


OUT = Path("artifacts/设计概述章节.docx")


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


def set_cell_margins(cell, top=90, start=120, bottom=90, end=120):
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
    run = p.add_run(text)
    set_font(run, "宋体", size, bold=bold)
    cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
    set_cell_margins(cell)


def set_widths(table, widths):
    table.autofit = False
    for row in table.rows:
        for idx, width in enumerate(widths):
            row.cells[idx].width = Cm(width)


def style_table(table, widths):
    table.style = "Table Grid"
    set_widths(table, widths)
    for row in table.rows:
        for cell in row.cells:
            set_cell_margins(cell)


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

    configs = [
        ("Title", 18, "1F4E79", "黑体", True, 0, 10),
        ("Heading 1", 16, "1F4E79", "黑体", True, 12, 8),
        ("Heading 2", 13, "1F4E79", "黑体", True, 10, 6),
        ("Heading 3", 11.5, "2F6F8F", "黑体", True, 8, 4),
    ]
    for name, size, color, font, bold, before, after in configs:
        st = doc.styles[name]
        st.font.name = font
        st._element.rPr.rFonts.set(qn("w:eastAsia"), font)
        st.font.size = Pt(size)
        st.font.bold = bold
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


def add_table(doc, caption, headers, rows, widths, center_cols=None):
    add_caption(doc, caption)
    table = doc.add_table(rows=1, cols=len(headers))
    for idx, header in enumerate(headers):
        set_cell_text(table.rows[0].cells[idx], header, bold=True, align="center", size=9.2)
        shade_cell(table.rows[0].cells[idx], "D9EAF7")
    center_cols = set(center_cols or [])
    for row in rows:
        cells = table.add_row().cells
        for idx, text in enumerate(row):
            align = "center" if idx in center_cols else "left"
            set_cell_text(cells[idx], text, align=align, size=8.8)
    style_table(table, widths)
    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_after = Pt(6)


def build():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    doc = Document()
    style_doc(doc)

    title = doc.add_paragraph(style="Title")
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    title.add_run("一、设计概述")

    add_note_box(
        doc,
        "章节定位",
        "本章用于说明本设计的来源、目标、指令支持范围、关键技术难点、当前完成情况以及整体性能特征，为后续处理器结构、模块实现、仿真验证和综合优化章节提供背景。",
    )

    doc.add_heading("1.1 设计背景", level=2)
    add_para(
        doc,
        "RISC-V 是一种开放、精简且模块化的指令集架构，具有指令编码规则清晰、软硬件生态开放、教学与工程实现门槛较低等特点。"
        "相比复杂指令集处理器，RISC-V 更适合作为处理器组成原理、流水线结构、冒险处理、存储系统和综合时序优化的实践对象。"
        "本设计以 RV32I 指令集中的一个典型子集为基础，在原有多周期 CPU 框架之上改造出五级流水线处理器，从而在有限指令范围内完整覆盖取指、译码、执行、访存和写回等基本处理器行为。",
    )
    add_para(
        doc,
        "在多周期 CPU 中，一条指令通常需要依次复用同一套数据通路资源，控制逻辑以状态机方式安排各阶段动作。"
        "这种结构便于理解单条指令的执行过程，但指令吞吐率较低，且难以体现真实处理器中多条指令并行推进的工作方式。"
        "因此，本设计进一步引入流水线寄存器、阶段有效位、数据旁路、暂停、冲刷和静态分支预测机制，使处理器能够在稳定运行时接近每个周期完成一条指令的执行效果。",
    )
    add_para(
        doc,
        "同时，本工程并不只停留在功能仿真层面，还考虑了后端综合和 SRAM 宏单元替换后的实现约束。"
        "指令存储器和数据存储器在行为级仿真版本中采用寄存器数组描述，在综合适配版本中提供 IM_new 与 DM_new，用于对接同步 SRAM 宏单元。"
        "这使得本设计既可以用于教学仿真，也可以进一步进入静态检查、时序分析和综合优化流程。",
    )

    doc.add_heading("1.2 设计目标", level=2)
    add_para(
        doc,
        "本设计的总体目标是在保持原工程接口和模块组织基本稳定的前提下，将原有处理器改造成支持典型 RV32I 子集的五级流水线 CPU。"
        "设计既要保证各类指令的功能正确，也要保证数据冒险、控制冒险和存储访问时序在流水线环境下能够被正确处理。",
    )
    add_table(
        doc,
        "表 1-1 设计目标说明",
        ["目标类型", "具体目标", "实现要点"],
        [
            ("功能目标", "正确执行 16 条 RISC-V 子集指令", "覆盖算术逻辑、移位、立即数、访存、条件分支和无条件跳转等基本程序行为。"),
            ("结构目标", "实现五级流水线处理器", "划分 IF、ID、EX、MEM、WB 五个阶段，并使用流水线寄存器保存阶段间数据和控制信息。"),
            ("冒险处理目标", "保证 RAW、load-use、load-branch、跳转与分支重定向正确", "通过 forwarding、stall、flush、valid 位和预测失败恢复机制共同完成。"),
            ("时序目标", "适应同步 IM/DM 与 SRAM 宏单元", "将存储访问按严格上升沿同步方式建模，并避免过长的 SRAM 输出到寄存器堆组合路径。"),
            ("工程目标", "保持模块边界清晰，便于测试、报告和综合", "尽量将新增控制逻辑下放到子模块中，保留原有核心模块关系，建立自动化回归测试。"),
        ],
        [2.6, 5.1, 7.4],
    )
    add_para(
        doc,
        "从功能角度看，处理器需要能运行由测试程序或小型编译器生成的 hex 指令序列，并在仿真结束后得到预期的寄存器和数据存储器结果。"
        "从结构角度看，处理器需要体现流水线 CPU 的基本特征，即多条指令同时分布在不同阶段执行，并通过阶段寄存器传递 PC、立即数、寄存器号、控制信号和有效位。"
        "从工程角度看，设计还需要支持 Icarus Verilog 回归、波形观察、轻量级测试以及与 NEMU 参考模型对接的差分验证流程。",
    )

    doc.add_heading("1.3 支持的指令集与功能范围", level=2)
    add_para(
        doc,
        "当前处理器支持 RV32I 中常用的 16 条指令，指令均按 32 位定长编码执行。"
        "这些指令覆盖了 R 型寄存器运算、I 型立即数运算、访存指令、条件分支指令以及跳转指令，足以构造包含循环、数组访问、条件判断和函数式跳转雏形的基础程序。",
    )
    add_table(
        doc,
        "表 1-2 支持的 16 条指令",
        ["类别", "指令", "功能说明"],
        [
            ("R 型算术逻辑", "add", "寄存器加法，rd = rs1 + rs2。"),
            ("R 型算术逻辑", "sub", "寄存器减法，rd = rs1 - rs2。"),
            ("R 型算术逻辑", "and", "按位与运算。"),
            ("R 型算术逻辑", "or", "按位或运算。"),
            ("R 型算术逻辑", "xor", "按位异或运算。"),
            ("R 型移位", "sll", "逻辑左移。"),
            ("R 型移位", "srl", "逻辑右移。"),
            ("R 型移位", "sra", "算术右移。"),
            ("I 型运算", "addi", "立即数加法。"),
            ("I 型运算", "ori", "立即数按位或。"),
            ("访存", "lw", "从数据存储器读取 32 位字并写回寄存器。"),
            ("访存", "sw", "将寄存器中的 32 位字写入数据存储器。"),
            ("条件分支", "beq", "两个源寄存器相等时跳转。"),
            ("条件分支", "bne", "两个源寄存器不相等时跳转。"),
            ("无条件跳转", "jal", "PC 相对跳转，同时将返回地址写入 rd。"),
            ("寄存器间接跳转", "jalr", "以 rs1 + imm 为目标地址跳转，同时写入返回地址。"),
        ],
        [2.7, 2.7, 9.7],
        center_cols=[0, 1],
    )
    add_para(
        doc,
        "在功能范围上，本设计重点验证整数流水线的核心机制，暂不支持乘除法、CSR、异常中断、压缩指令、字节/半字访存以及完整操作系统启动环境。"
        "数据存储器访问按字寻址测试，指令存储器通过 hex 文件初始化。"
        "因此，本设计更适合作为一个面向教学实验和处理器前端/流水线控制验证的精简 CPU，而不是完整通用 RISC-V 处理器。",
    )

    doc.add_heading("1.4 设计难点", level=2)
    add_para(
        doc,
        "将多周期 CPU 改造为流水线 CPU 的难点不只在于增加阶段寄存器，更在于保证每一拍进入下一阶段的数据、控制信号和有效位严格对应。"
        "一旦某个阶段发生暂停或冲刷，相关指令的 PC、寄存器号、写回选择、访存控制和预测信息都必须同步处理，否则会出现错误写回、错误访存或错误路径指令继续执行等问题。",
    )
    add_table(
        doc,
        "表 1-3 关键设计难点与处理方法",
        ["难点", "问题表现", "处理方法"],
        [
            ("同步取指带来的预测位置变化", "严格同步 IM 在 IF 阶段不能立即获得当前指令内容，无法直接在 IF 阶段完成基于指令类型的预测。", "将静态预测逻辑放在 ID 阶段，由 NPC 根据 IF/ID 中的指令、PC、立即数和必要操作数计算 PredTaken_id 与 PredTarget_id。"),
            ("数据冒险处理", "后一条指令可能在寄存器写回前就需要使用前一条指令结果，尤其 load 数据要等同步存储器输出稳定后才能使用。", "对普通 ALU 相关采用 forwarding，对 load-use 等路径插入必要 stall，并用 valid 位避免气泡被错误提交。"),
            ("控制冒险处理", "beq、bne、jal、jalr 改变 PC 后，顺序取来的指令可能位于错误路径。", "采用静态预测加 EX 阶段确认；预测失败时产生 PipeRedirect，冲刷错误路径并把 PC 修正到实际下一条地址。"),
            ("顶层结构约束", "原工程已有模块端口和连线关系，若在顶层堆叠大量组合逻辑，会影响结构清晰度和后续报告表达。", "尽量将控制、预测、流水寄存和旁路选择逻辑下放到 ControlUnit、NPC、PC、Flopr、DM、MUX 等子模块中。"),
            ("综合与时序压力", "SRAM Q 输出到旁路、寄存器堆和 ID/EX 的组合路径容易形成关键路径，影响目标频率。", "通过减少 MEM 阶段组合选择、调整 load-use 停顿策略、保留阶段寄存器边界和 SRAM 版本接口适配来缩短关键路径。"),
            ("验证覆盖复杂", "流水线错误常常只在特定指令间隔、分支方向或 load 后消费者位置下出现。", "构造分组指令测试、综合冒险测试、控制冒险测试和差分验证框架，并通过波形观察定位阶段级行为。"),
        ],
        [3.0, 5.5, 6.3],
    )
    add_para(
        doc,
        "其中，load 相关冒险和控制重定向是本设计中最容易引发连锁问题的部分。"
        "load 指令的数据来自同步 DM，若过早将该数据送入 MEM 阶段组合选择器或寄存器堆旁路，就会形成 SRAM 到 RF/IDEX 的长组合路径；若停顿不足，则消费者指令会读取到旧值或未知值。"
        "因此，本设计在保证功能正确的前提下，采用更稳妥的停顿和写回节奏来换取时序可控性。",
    )
    add_para(
        doc,
        "对于控制冒险，由于预测在 ID 阶段完成，预测跳转时顺序取来的下一条指令需要被标记为无效；若预测失败，则在 EX 阶段根据实际比较结果和实际目标地址进行重定向。"
        "该设计会引入一定气泡，但逻辑清晰，便于与同步 IM 的取指时序配合，也便于在波形中观察预测、确认和恢复过程。",
    )

    doc.add_page_break()
    doc.add_heading("1.5 当前实现进度", level=2)
    add_para(
        doc,
        "截至当前版本，处理器主体 RTL 已完成五级流水线改造，并建立了较完整的仿真测试体系。"
        "核心模块包括 PC、NPC、IR、ControlUnit、RF、ALU、EXT、DM、IM、Flopr 以及若干 MUX 模块；其中 IM_new 和 DM_new 用于 SRAM 宏单元适配，原行为级 IM/DM 版本保留用于功能仿真。",
    )
    add_table(
        doc,
        "表 1-4 当前实现进度",
        ["模块/任务", "完成情况", "说明"],
        [
            ("五级流水线数据通路", "已完成", "完成 IF、ID、EX、MEM、WB 阶段划分和阶段间信息传递。"),
            ("16 条指令译码与执行", "已完成", "覆盖 R 型、I 型、load/store、branch、jal、jalr。"),
            ("数据冒险处理", "已完成", "支持 ALU forwarding、load-use 停顿及 load 相关特殊冒险处理。"),
            ("控制冒险处理", "已完成", "支持 ID 阶段静态预测、EX 阶段确认、预测失败重定向和流水线冲刷。"),
            ("同步 IM/DM 适配", "已完成", "行为级 IM/DM 采用同步读写模型，另提供 SRAM 版本备份模块。"),
            ("自动化仿真回归", "已完成", "sim/run_all_riscv_tests.ps1 覆盖指令、访存、控制流和冒险场景。"),
            ("NEMU 差分验证框架", "已搭建", "可通过 Verilator 与 NEMU 参考模型进行实时提交级比对，主要用于子集程序验证。"),
            ("小语言编译器", "已搭建", "可将精简语言程序转换为当前 16 条指令子集可执行的汇编/hex 流程。"),
            ("综合适配与静态检查", "进行中", "已考虑 SRAM 宏单元、SpyGlass 静态检查和关键路径优化，最终频率仍需以后端报告为准。"),
        ],
        [3.5, 2.4, 8.8],
        center_cols=[1],
    )
    add_para(
        doc,
        "功能测试方面，当前回归脚本包含指令单元测试、分组指令测试、同步 IM 测试、load 路径测试、ALU 前递测试、控制流冒险测试、综合冒险覆盖测试和 hazard timing 测试。"
        "这些测试覆盖了寄存器写回、数据存储器读写、分支跳转、jal/jalr、RAW、load-use、load-branch 等场景，能够较好地保证当前 RTL 在功能仿真层面的稳定性。",
    )

    doc.add_page_break()
    doc.add_heading("1.6 功能实现与性能概述", level=2)
    add_para(
        doc,
        "从功能实现看，当前处理器已经具备完整的取指、译码、执行、访存和写回路径。"
        "PC 模块负责顺序取指、预测跳转和重定向后的 PC 更新；NPC 模块负责 PC+4、分支目标、jal 目标和 jalr 目标计算；ControlUnit 负责指令译码、控制信号生成、stall/flush/valid 控制和 forwarding 控制；"
        "ALU 完成整数运算和分支比较；DM 与 RF 分别承担数据存储访问和通用寄存器读写。",
    )
    add_para(
        doc,
        "从流水线性能看，在没有冒险和分支重定向的理想情况下，五级流水线在填满后可以达到接近 CPI=1 的指令吞吐率，即每个周期完成一条指令的写回。"
        "当出现 RAW 相关时，ALU 结果通常可通过前递网络减少停顿；当出现 load-use、load-branch 或 jalr 依赖 load 结果等情况时，需要插入额外气泡等待数据稳定；当分支预测失败或跳转目标需要修正时，需要冲刷错误路径指令。"
        "因此，实际 CPI 取决于程序中的访存密度、分支密度、数据相关距离以及静态预测命中率。",
    )
    add_table(
        doc,
        "表 1-5 功能与性能特征概述",
        ["项目", "当前特征", "影响"],
        [
            ("流水线深度", "五级流水线", "提高指令吞吐率，但需要处理结构、数据和控制冒险。"),
            ("理想吞吐率", "流水线填满后接近每周期提交一条指令", "相比多周期逐条执行，循环和连续算术程序的吞吐率明显提升。"),
            ("数据相关处理", "ALU 前递 + load 相关停顿", "减少普通 RAW 的等待，但同步 load 后消费者仍可能产生气泡。"),
            ("控制流处理", "ID 阶段静态预测 + EX 阶段确认", "负偏移循环分支通常受益，预测失败时通过 flush 和 redirect 恢复。"),
            ("存储器模型", "行为级同步 IM/DM，另有 SRAM 适配版本", "仿真与综合约束更接近真实同步存储器。"),
            ("验证状态", "自动化回归已覆盖主要功能和冒险场景", "当前版本功能正确性具有较充分的仿真支撑。"),
        ],
        [3.0, 5.6, 6.2],
    )
    add_para(
        doc,
        "综合而言，本设计已经从一个以状态机控制为主的多周期处理器，扩展为具备基本现代处理器特征的五级流水线 CPU。"
        "它在有限指令子集内实现了较完整的数据通路、控制通路、冒险处理和验证流程，同时保留了继续扩展指令、优化预测策略、接入更完整 difftest 和推进综合时序收敛的空间。",
    )

    doc.save(OUT)
    print(OUT)


if __name__ == "__main__":
    build()
