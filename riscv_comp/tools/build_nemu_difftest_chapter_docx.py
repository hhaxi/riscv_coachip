from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor
from pathlib import Path


OUT = Path("artifacts/第五章_小语言编译器与NEMU差分验证框架.docx")


def set_east_asia_font(run, font_name):
    run.font.name = font_name
    run._element.rPr.rFonts.set(qn("w:eastAsia"), font_name)


def shade_cell(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), fill)
    tc_pr.append(shd)


def set_cell_margins(cell, top=90, start=110, bottom=90, end=110):
    tc = cell._tc
    tc_pr = tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for m, v in [("top", top), ("start", start), ("bottom", bottom), ("end", end)]:
        node = tc_mar.find(qn(f"w:{m}"))
        if node is None:
            node = OxmlElement(f"w:{m}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(v))
        node.set(qn("w:type"), "dxa")


def set_cell_text(cell, text, bold=False, align="left", size=9.5):
    cell.text = ""
    p = cell.paragraphs[0]
    p.alignment = {
        "left": WD_ALIGN_PARAGRAPH.LEFT,
        "center": WD_ALIGN_PARAGRAPH.CENTER,
        "right": WD_ALIGN_PARAGRAPH.RIGHT,
    }[align]
    p.paragraph_format.line_spacing = 1.15
    run = p.add_run(text)
    run.bold = bold
    run.font.size = Pt(size)
    set_east_asia_font(run, "宋体")
    cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
    set_cell_margins(cell)


def set_table_widths(table, widths_cm):
    for row in table.rows:
        for idx, width in enumerate(widths_cm):
            row.cells[idx].width = Cm(width)


def style_table(table, widths_cm=None):
    table.style = "Table Grid"
    table.autofit = False
    if widths_cm:
        set_table_widths(table, widths_cm)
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

    heading_specs = [
        ("Heading 1", "黑体", 16, "1F4E79", 12, 8),
        ("Heading 2", "黑体", 13, "1F4E79", 10, 6),
        ("Heading 3", "黑体", 11.5, "2F6F8F", 8, 4),
    ]
    for name, font, size, color, before, after in heading_specs:
        style = styles[name]
        style.font.name = font
        style._element.rPr.rFonts.set(qn("w:eastAsia"), font)
        style.font.size = Pt(size)
        style.font.bold = True
        style.font.color.rgb = RGBColor.from_string(color)
        style.paragraph_format.space_before = Pt(before)
        style.paragraph_format.space_after = Pt(after)


def add_para(doc, text, indent=True):
    p = doc.add_paragraph()
    p.paragraph_format.line_spacing = 1.25
    p.paragraph_format.space_after = Pt(6)
    if indent:
        p.paragraph_format.first_line_indent = Pt(21)
    run = p.add_run(text)
    run.font.size = Pt(10.5)
    set_east_asia_font(run, "宋体")
    return p


def add_caption(doc, text):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(3)
    p.paragraph_format.space_after = Pt(7)
    r = p.add_run(text)
    r.font.size = Pt(9)
    r.font.color.rgb = RGBColor.from_string("5A6773")
    set_east_asia_font(r, "宋体")
    return p


def add_callout(doc, title, body):
    table = doc.add_table(rows=1, cols=1)
    style_table(table, [15.3])
    cell = table.rows[0].cells[0]
    shade_cell(cell, "EAF4F8")
    cell.text = ""
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(3)
    r = p.add_run(title)
    r.bold = True
    r.font.size = Pt(10.5)
    r.font.color.rgb = RGBColor.from_string("1F4E79")
    set_east_asia_font(r, "黑体")
    p2 = cell.add_paragraph()
    p2.paragraph_format.line_spacing = 1.18
    r2 = p2.add_run(body)
    r2.font.size = Pt(9.5)
    set_east_asia_font(r2, "宋体")
    doc.add_paragraph().paragraph_format.space_after = Pt(1)


def add_code_block(doc, lines):
    table = doc.add_table(rows=1, cols=1)
    style_table(table, [15.3])
    cell = table.rows[0].cells[0]
    shade_cell(cell, "F5F7FA")
    cell.text = ""
    p = cell.paragraphs[0]
    p.paragraph_format.line_spacing = 1.05
    text = "\n".join(lines)
    r = p.add_run(text)
    r.font.name = "Consolas"
    r._element.rPr.rFonts.set(qn("w:eastAsia"), "Consolas")
    r.font.size = Pt(8.8)
    doc.add_paragraph().paragraph_format.space_after = Pt(1)


def add_flow_box(doc, title, steps):
    table = doc.add_table(rows=1, cols=len(steps))
    style_table(table, [15.3 / len(steps)] * len(steps))
    for i, step in enumerate(steps):
        cell = table.rows[0].cells[i]
        shade_cell(cell, "EEF6FB" if i % 2 == 0 else "F7FBFD")
        set_cell_text(cell, step, bold=True, align="center", size=9)
    add_caption(doc, title)


def add_mapping_table(doc):
    data = [
        ("变量赋值", "a = 5;", "addi / ori", "将常量写入变量对应寄存器"),
        ("算术运算", "c = a + b;", "add / sub", "覆盖寄存器间 RAW 关系"),
        ("逻辑运算", "c = a & b;", "and / or / xor", "验证 ALU 逻辑功能"),
        ("移位运算", "c = a << b;", "sll / srl / sra", "验证移位和符号扩展行为"),
        ("访存写入", "store(addr, value);", "sw", "检查地址计算与写数据路径"),
        ("访存读取", "a = load(addr);", "lw", "检查 load-use 与写回路径"),
        ("条件判断", "if a == b { ... }", "beq / bne", "检查分支方向和目标 PC"),
        ("循环结构", "while a != b { ... }", "bne + jal", "构造负偏移分支和跳转回边"),
        ("程序停止", "halt;", "jal x0, 0", "形成自循环，便于仿真稳定结束"),
    ]
    doc.add_heading("5.2.3 语句到指令的映射关系", level=3)
    add_para(
        doc,
        "小语言并不追求复杂语义，而是将每类常用测试意图稳定映射到当前处理器支持的指令子集。"
        "这种映射关系使测试程序既具备较好的可读性，也能在生成后直接转化为 IM 可加载的 hex 文件。",
    )
    table = doc.add_table(rows=1, cols=4)
    headers = ["小语言操作", "示例", "典型指令", "验证意义"]
    for idx, h in enumerate(headers):
        set_cell_text(table.rows[0].cells[idx], h, bold=True, align="center")
        shade_cell(table.rows[0].cells[idx], "D9EAF7")
    for row in data:
        cells = table.add_row().cells
        for idx, text in enumerate(row):
            set_cell_text(cells[idx], text, align="center" if idx < 3 else "left", size=9.2)
    style_table(table, [3.0, 3.5, 3.1, 5.7])
    add_caption(doc, "表 5-1 小语言语句与 RISC-V 子集指令的映射关系")


def add_commit_table(doc):
    data = [
        ("commit_valid", "当前周期是否存在有效提交", "过滤 bubble、stall 和被 flush 的错误路径指令"),
        ("commit_pc", "提交指令对应的 PC", "与 NEMU PC 归一化后比较"),
        ("commit_inst", "提交指令编码", "辅助定位译码或取指异常"),
        ("commit_wen", "是否写回通用寄存器", "决定是否比较 rd/wdata"),
        ("commit_rd", "写回寄存器编号", "检查 RegSel、rd 传递和 x0 屏蔽"),
        ("commit_wdata", "写回数据", "检查 ALU、load、PCA4 和 WDSel"),
        ("store 信息", "store 地址和写入数据", "用于定位访存地址或 store 数据旁路错误"),
    ]
    table = doc.add_table(rows=1, cols=3)
    headers = ["提交字段", "含义", "在 difftest 中的作用"]
    for idx, h in enumerate(headers):
        set_cell_text(table.rows[0].cells[idx], h, bold=True, align="center")
        shade_cell(table.rows[0].cells[idx], "D9EAF7")
    for row in data:
        cells = table.add_row().cells
        for idx, text in enumerate(row):
            set_cell_text(cells[idx], text, align="center" if idx == 0 else "left", size=9.2)
    style_table(table, [3.3, 4.7, 7.3])
    add_caption(doc, "表 5-2 RTL 提交信息字段及其验证作用")


def add_test_table(doc):
    data = [
        ("单指令功能", "add/sub/and/or/xor、sll/srl/sra、addi/ori、lw/sw、beq/bne、jal/jalr", "寄存器最终值、PC 推进、x0 恒零、立即数符号扩展"),
        ("数据冒险", "ALU 结果紧邻使用、连续写同一寄存器、load 后接 ALU/store/branch/jalr", "旁路优先级、load-use 停顿、WBHold 数据来源"),
        ("控制冒险", "taken/not taken 分支、负偏移循环、jal 跳过错误路径、jalr 目标来自寄存器", "提交 PC 序列、flush 是否屏蔽错误路径指令"),
        ("访存行为", "正/负偏移 lw/sw、store 后 load、store 数据来自前递结果", "地址计算、DMCtrl、写数据通路、内存状态一致性"),
        ("综合程序", "所有指令、循环、访存、分支、跳转和 RAW 冒险混合出现", "多个机制叠加时的架构状态一致性"),
    ]
    table = doc.add_table(rows=1, cols=3)
    headers = ["测试类别", "测试内容", "重点检查项"]
    for idx, h in enumerate(headers):
        set_cell_text(table.rows[0].cells[idx], h, bold=True, align="center")
        shade_cell(table.rows[0].cells[idx], "D9EAF7")
    for row in data:
        cells = table.add_row().cells
        for idx, text in enumerate(row):
            set_cell_text(cells[idx], text, align="center" if idx == 0 else "left", size=9.2)
    style_table(table, [3.0, 6.4, 5.9])
    add_caption(doc, "表 5-3 面向 NEMU difftest 的测试覆盖设计")


def build():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    doc = Document()
    style_doc(doc)

    title = doc.add_heading("第五章  面向 NEMU 差分验证的小语言编译与测试框架设计", level=1)
    title.alignment = WD_ALIGN_PARAGRAPH.LEFT

    add_para(
        doc,
        "为了提高流水线处理器验证的自动化程度，本设计在传统 Verilog testbench 和波形分析之外，"
        "进一步构建了面向 NEMU 差分验证的小语言编译与测试框架。该框架的目标不是替代底层波形调试，"
        "而是将测试程序生成、RTL 执行和参考模型比对连接成一条可重复的验证链路。小语言编译器负责把"
        "更接近测试意图的源程序转换为当前处理器可执行的 RISC-V 子集程序，NEMU difftest 框架则以成熟"
        "指令级模拟器作为参考模型，对 RTL 每条提交指令的架构状态进行比较，从而快速发现功能错误和冒险处理错误。",
    )

    doc.add_heading("5.1 设计目标与总体框架", level=2)
    add_para(
        doc,
        "在处理器开发早期，手写机器码和手动观察波形能够帮助定位模块级问题；但随着流水线、旁路、停顿、"
        "冲刷和预测恢复等机制逐渐加入，单纯依靠人工构造 hex 文件和检查最终寄存器值会面临两个问题。"
        "第一，测试程序规模扩大后，手写机器码容易出现编码错误，维护成本较高；第二，最终状态检查只能说明"
        "程序末尾是否正确，无法直接指出错误发生在第几条提交指令。针对这两个问题，本设计将小语言编译器和"
        "NEMU lockstep difftest 放在同一验证框架中：前者提高测试程序构造效率，后者提高结果判断和错误定位能力。",
    )
    add_para(
        doc,
        "该框架围绕同一份 hex 程序展开。测试者可以先编写小语言源码，由编译器生成汇编和 hex 文件；随后，"
        "Verilator 将 RTL 顶层模块 riscv 转换为 C++ 仿真模型，C++ harness 将同一份 hex 分别加载到 RTL 指令存储器"
        "和 NEMU 参考内存中。仿真过程中，RTL 仍按周期运行，而 NEMU 按指令执行。当 RTL 流水线产生一次有效提交时，"
        "harness 调用 NEMU 执行一条指令，并立即比较两者的 PC、写回寄存器、写回数据以及必要的访存行为。"
        "因此，即使 RTL 内部经历多个 stall 或 bubble，只要提交序列与 NEMU 一致，就说明架构可见行为正确。",
    )
    add_flow_box(
        doc,
        "图 5-1 小语言编译与 NEMU 差分验证总体流程",
        ["小语言源码", "tinycc 编译", "hex 程序", "Verilator RTL", "NEMU 参考模型", "逐条差分比较"],
    )
    add_callout(
        doc,
        "设计边界",
        "本章只讨论 NEMU lockstep difftest 及其配套的小语言编译器。其他离线 trace 或自写参考模型流程不作为"
        "本章内容，以保证章节重点集中在成熟参考模型与实时差分验证框架上。",
    )

    doc.add_heading("5.2 小语言编译器设计", level=2)
    doc.add_heading("5.2.1 设计定位", level=3)
    add_para(
        doc,
        "小语言编译器位于工具链的测试程序生成层，当前实现集中在 tools/tiny_lang_compiler 目录下。"
        "它并不是完整 C 编译器，而是面向当前 16 条 RISC-V 指令子集的轻量级测试程序生成器。"
        "其输入是一段具有变量、表达式、访存、条件判断和循环结构的小语言程序，输出为可读汇编以及可由"
        " $readmemh 加载的 hex 文件。通过这一层抽象，测试编写者无需直接手写机器码，也不必反复计算分支偏移和指令编码，"
        "可以把更多精力放在测试意图本身，例如构造 RAW 冒险、load-use 冒险或控制流跳转场景。",
    )
    add_para(
        doc,
        "该语言支持的语句包括变量赋值、store(addr, value)、if 条件结构、while 循环和 halt；"
        "表达式包括整数、变量、load(addr)、加减运算、按位逻辑运算以及移位运算。编译器生成的指令严格限制在"
        "当前 CPU 支持的 16 条指令范围内，即 add、sub、and、or、xor、sll、srl、sra、addi、ori、lw、sw、beq、bne、"
        "jal 和 jalr。这样的限制保证了编译器输出程序与处理器实现能力一致，也避免引入尚未实现的系统指令或乘除法指令。",
    )

    doc.add_heading("5.2.2 编译流程", level=3)
    add_para(
        doc,
        "编译器整体流程可以划分为词法分析、语法分析、中间表示生成、寄存器分配、指令选择和机器码编码六个阶段。"
        "词法分析阶段识别变量名、常数、关键字和运算符；语法分析阶段将源码组织为赋值、访存、条件和循环等语句节点；"
        "随后，中间表示将高级语句拆解为更接近指令的基本操作。寄存器分配阶段采用确定性的 first-use 策略，将变量"
        "按首次出现顺序映射到 x5 至 x28，临时寄存器使用 x29 至 x31。最后，指令选择阶段根据中间操作生成 RISC-V 子集汇编，"
        "机器码编码阶段再将汇编指令转换为 32 位十六进制文本。",
    )
    add_flow_box(
        doc,
        "图 5-2 小语言编译器内部流程",
        ["源码", "词法/语法分析", "中间表示", "寄存器分配", "指令选择", "hex 输出"],
    )
    add_para(
        doc,
        "寄存器分配策略保持简单和可复现。变量不进行复杂活跃区间分析，而是按照 first-use 顺序分配固定寄存器。"
        "这种方式虽然不适合大型程序优化，但非常适合处理器验证场景：一方面，生成汇编与源码变量之间的关系清晰，"
        "便于看波形时对应寄存器；另一方面，确定性的分配结果可以保证同一份测试源码每次生成完全相同的机器码，"
        "方便回归测试和错误复现。若变量数量超过可分配范围，编译器直接报错，而不是隐式覆盖已有变量。",
    )
    add_mapping_table(doc)

    doc.add_heading("5.2.4 编译器输出与验证流程衔接", level=3)
    add_para(
        doc,
        "编译器通常同时输出两类文件：一类是汇编文件，用于人工检查程序语义和波形对应关系；另一类是 hex 文件，"
        "用于初始化 RTL 指令存储器以及 NEMU 参考内存。汇编文件保留变量到寄存器的映射和分支标签，适合在调试阶段"
        "确认每个 PC 地址对应的源程序含义；hex 文件则是仿真真正加载的输入。当前工具可通过 tinycc.py 的 -o 参数"
        "指定 hex 输出路径，通过 --asm 参数生成汇编版本，也可以使用 --dump-asm 在命令行直接打印汇编。",
    )
    add_code_block(
        doc,
        [
            "python tools/tiny_lang_compiler/tinycc.py \\",
            "  tools/tiny_lang_compiler/examples/basic.tiny \\",
            "  -o hex/tiny_basic.hex \\",
            "  --asm hex/tiny_basic.S",
        ],
    )
    add_para(
        doc,
        "需要注意的是，NEMU 采用统一内存模型并通常从 0x80000000 附近启动，而 RTL 采用低地址 PC 和分离的 IM/DM。"
        "因此，面向 NEMU difftest 的测试程序应遵守统一内存映射约束：纯寄存器和控制流程序可以直接运行；"
        "包含 load/store 的程序需要保证访问地址在 NEMU 可见的物理内存区域内，或在 harness 中进行合适的地址映射。"
        "本设计中的 NEMU-compatible 测试程序通过使用与 PC 基址相关的地址，避免低地址数据访问在 NEMU 中非法。",
    )

    doc.add_heading("5.3 NEMU 差分验证框架设计", level=2)
    doc.add_heading("5.3.1 NEMU 作为参考模型", level=3)
    add_para(
        doc,
        "NEMU 是一个成熟的指令级模拟器，在本设计中被用作 RISC-V 子集处理器的参考模型。"
        "与 RTL 不同，NEMU 不模拟五级流水线、旁路选择、停顿插入或分支预测过程，而只给出指令顺序执行后的"
        "架构可见状态。这一点恰好适合 difftest：RTL 内部结构可以任意优化，只要每条有效提交指令产生的 PC、"
        "寄存器写回和访存结果与 NEMU 一致，就可以认为该指令在架构层面执行正确。",
    )
    add_para(
        doc,
        "为了适配当前教学 CPU 的 16 条指令子集，NEMU 构建流程中需要保证其 RISC-V32 解码器包含 add、sub、and、or、"
        "xor、sll、srl、sra、addi、ori、lw、sw、beq、bne、jal 和 jalr 的语义。工程中的 install_nemu_wsl.sh "
        "会在 WSL/Linux 环境中安装依赖、获取 NEMU 源码、配置 riscv32 interpreter shared-object 构建，并对 NEMU "
        "解码文件进行子集指令补丁。最终得到的动态库通常位于 ~/riscv_tools/nemu/build/riscv32-nemu-interpreter-so，"
        "由 Verilator harness 在运行时加载。",
    )

    doc.add_heading("5.3.2 Verilator 联合仿真结构", level=3)
    add_para(
        doc,
        "NEMU difftest 采用 Verilator 进行联合仿真。Verilator 将 Verilog RTL 顶层 riscv 转换为 C++ 模型，"
        "并通过 --public-flat-rw 暴露必要的内部信号和存储器数组。C++ harness 负责驱动时钟、复位 RTL、加载程序、"
        "调用 NEMU 接口以及比较状态。由于该方案不要求修改 RTL 顶层端口，因此可以最大限度保持综合用 RTL 的端口结构不变，"
        "只在仿真构建时由 Verilator 暴露内部层次信号。",
    )
    add_flow_box(
        doc,
        "图 5-3 Verilator 与 NEMU lockstep 联合仿真结构",
        ["RTL Verilog", "Verilator C++ 模型", "C++ harness", "NEMU 动态库", "状态比较"],
    )
    add_para(
        doc,
        "C++ harness 运行时会加载 NEMU shared object，并解析其中的 difftest_memcpy、difftest_regcpy、difftest_exec "
        "等接口。difftest_memcpy 用于把程序写入 NEMU 参考内存，difftest_regcpy 用于初始化或读取参考寄存器状态，"
        "difftest_exec(1) 则表示让 NEMU 执行一条指令。RTL 侧仍按时钟周期推进，只有当流水线到达有效提交点时，"
        "harness 才调用 NEMU 单步执行，从而使周期级 RTL 与指令级参考模型在提交粒度上对齐。",
    )

    doc.add_heading("5.3.3 初始化与地址归一化", level=3)
    add_para(
        doc,
        "初始化阶段是 NEMU difftest 能否正确运行的关键。首先，harness 读取 hex 程序文件，并在程序后填充一定数量的 NOP，"
        "避免 RTL 顺序取指越过程序末尾时读到不确定值。随后，同一份程序被写入 RTL 的 U_IM.memory，同时通过 NEMU "
        "的 difftest_memcpy 写入参考内存。RTL 的寄存器堆和数据存储器被清零，NEMU 的通用寄存器状态也被初始化为一致状态。"
        "完成这些准备后，RTL 复位若干周期，NEMU 设置到对应起始 PC，双方进入 lockstep 比较阶段。",
    )
    add_para(
        doc,
        "当前 RTL 的 PC 从 0x00000000 开始，而 NEMU 参考模型通常从 0x80000000 开始执行。为了使二者在同一逻辑地址空间中比较，"
        "harness 引入 RTL_PC_BASE 和 REF_PC_BASE 两个参数，默认分别为 0x0 和 0x80000000。比较 PC 时，NEMU PC 会减去"
        " REF_PC_BASE 后再与 RTL PC 对比；对于 jal 和 jalr 写回的链接地址，NEMU 写回值同样需要扣除参考基址，"
        "否则即使控制流正确，链接寄存器中的返回地址也会因为基址不同而出现假 mismatch。",
    )
    add_callout(
        doc,
        "PC 归一化的意义",
        "RTL 和 NEMU 可以运行在不同物理基址下，但 difftest 比较的是同一份程序的逻辑执行序列。"
        "因此，PC 与 jal/jalr 链接值必须在比较前统一到同一地址坐标系中。",
    )

    doc.add_heading("5.3.4 RTL 提交信息提取", level=3)
    add_para(
        doc,
        "流水线 CPU 与单周期或多周期 CPU 的最大差异在于：不是每个时钟周期都有有效指令提交。"
        "当流水线发生 stall、bubble 或 flush 时，部分周期只是在移动空操作或清除错误路径指令，"
        "这些周期不能让 NEMU 执行一步，否则参考模型会比 RTL 多执行指令，导致后续比较全部错位。"
        "因此，difftest 的核心是准确提取 RTL 的提交信息，只有真正到达写回阶段并被 valid 标记为有效的指令，才作为一次 commit。",
    )
    add_commit_table(doc)
    add_para(
        doc,
        "当前工程采用方案 A，即不为 RTL 新增专门的 difftest 端口，而是在 Verilator 构建时通过 --public-flat-rw 访问内部信号。"
        "harness 主要观察 memwb_valid、memwb_PCA4、RFWrite、WR、WD、U_IM.memory、U_DM.memory 和 U_RF.register 等信号或数组。"
        "这种方式对综合 RTL 侵入较小，但也要求 C++ harness 与 Verilator 生成的内部命名保持同步。若 Verilator 版本变化导致内部名变化，"
        "需要检查 sim/nemu_obj/Vriscv___024root.h 并相应调整 sim_main.cpp。",
    )

    doc.add_heading("5.3.5 Lockstep 比较规则", level=3)
    add_para(
        doc,
        "在 lockstep 阶段，RTL 每运行一个周期，harness 都会检查是否出现有效 commit。如果没有提交，RTL 继续运行，NEMU 不动作；"
        "如果出现提交，harness 记录 RTL 提交信息，调用 NEMU 执行一条指令，然后读取 NEMU 当前状态并与 RTL 提交结果比较。"
        "比较内容包括归一化后的 PC、指令写回使能、写回寄存器编号、写回数据以及必要的访存写入行为。"
        "其中 x0 始终视为零寄存器，即使指令编码中 rd 为 x0，也不应产生有效架构写回。",
    )
    add_flow_box(
        doc,
        "图 5-4 NEMU lockstep 比较流程",
        ["RTL 跑一周期", "检测 commit", "NEMU 执行一步", "读取参考状态", "比较架构状态", "PASS/FAIL"],
    )
    add_para(
        doc,
        "当比较失败时，框架会输出出错 commit 序号、RTL PC、NEMU PC、当前指令编码、RTL 写回寄存器和值、"
        "NEMU 参考值等信息。若 PC 不一致，通常说明分支、jal、jalr 或 flush 恢复逻辑存在问题；"
        "若写回寄存器号不一致，可能是 rd 提取、RegSel 或流水寄存器传递错误；若写回数据不一致，可能来自 ALU 运算、"
        "load 数据路径、PCA4 链接值或 WDSel 选择错误；若 store 地址或数据不一致，则通常与地址计算、立即数扩展或 store 数据旁路有关。"
        "这种首个 mismatch 定位方式比只检查最终寄存器值更直接，可以把调试范围缩小到具体的提交指令附近。",
    )

    doc.add_heading("5.4 NEMU 测试内容设计", level=2)
    add_para(
        doc,
        "NEMU difftest 的测试程序不应只覆盖单条指令功能，还应覆盖流水线实现中最容易出错的时间关系。"
        "因此，本设计将测试分为单指令功能、数据冒险、控制冒险、访存行为和综合程序五类。"
        "其中单指令功能测试保证基本语义正确，冒险类测试检查旁路、停顿和冲刷，综合程序则用于验证多个机制叠加后的整体行为。",
    )
    add_test_table(doc)

    doc.add_heading("5.4.1 单指令功能测试", level=3)
    add_para(
        doc,
        "单指令测试是 difftest 的基础。算术逻辑类指令需要检查 add、sub、and、or、xor 的结果是否与参考模型一致；"
        "移位类指令需要特别关注 srl 与 sra 的差异，前者进行逻辑右移，后者进行算术右移并保留符号位；"
        "立即数指令需要检查 addi 的符号扩展和 ori 的零扩展行为；访存指令需要检查 lw/sw 地址计算、读写数据和字对齐访问；"
        "控制流指令则需要检查 beq/bne 的跳转方向、jal/jalr 的目标地址以及链接寄存器写回值。"
    )
    add_para(
        doc,
        "单指令测试还需要包含边界场景，例如向 x0 写入结果、负立即数参与运算、负偏移 load/store、分支偏移为正或负等。"
        "这些场景虽然程序规模较小，但可以有效发现译码、立即数扩展、寄存器写回屏蔽和 PC 更新中的基础错误。",
    )

    doc.add_heading("5.4.2 数据冒险测试", level=3)
    add_para(
        doc,
        "数据冒险测试主要围绕 RAW 相关展开。对于 ALU-ALU 相关，测试程序应构造前一条指令刚产生结果、后一条指令立即使用该结果的序列，"
        "从而检查 EX/MEM 到 EX 的旁路是否生效；再插入一条无关指令后使用结果，可检查 MEM/WB 到 EX 的旁路。"
        "连续写同一寄存器时，还要确保最近的生产者优先级最高，避免较旧结果覆盖较新结果。",
    )
    add_code_block(
        doc,
        [
            "addi x1, x0, 5",
            "add  x2, x1, x1   # 立即使用 x1，检查 EX/MEM 前递",
            "add  x3, x2, x1   # 连续 RAW，检查优先级",
        ],
    )
    add_para(
        doc,
        "load-use 测试是同步 SRAM 设计中的重点。由于 load 数据不能在 MEM 阶段立即穿过长组合路径送入下一条指令，"
        "测试程序应包含 lw 后紧跟 add、sw、beq 和 jalr 的序列，分别检查 load 数据作为 ALU 操作数、store 写数据、"
        "分支比较数据和 jalr 目标基址时的处理。NEMU 作为顺序参考模型不会出现停顿，但 RTL 只要在正确周期提交与 NEMU 相同的结果，"
        "就说明停顿和前递策略在架构层面正确。",
    )

    doc.add_heading("5.4.3 控制冒险测试", level=3)
    add_para(
        doc,
        "控制冒险测试重点观察提交 PC 序列。对于 beq 和 bne，需要分别构造 taken 与 not taken 场景；"
        "对于循环，应使用负偏移分支，使静态预测和实际跳转都得到覆盖；对于 jal，应检查错误路径上的若干条指令是否被跳过，"
        "同时检查链接值是否正确；对于 jalr，应构造目标地址来自普通 ALU 结果、来自写回结果以及来自 load 结果的情况，"
        "从而验证 ID 阶段预测、jalr_id_stall 和 load 相关下禁止预测的处理是否合理。",
    )
    add_para(
        doc,
        "NEMU difftest 对控制冒险尤其敏感。如果 RTL 没有正确 flush 错误路径指令，通常会出现两类现象："
        "一是 RTL 多提交了一条 NEMU 不会执行的指令，导致下一次 commit PC 直接不一致；二是 RTL 少提交或跳错目标，"
        "导致 PC 序列偏移。相比人工观察波形，difftest 可以在第一条错误提交处立即停止，直接指出控制流恢复失败的位置。",
    )

    doc.add_heading("5.4.4 访存与地址测试", level=3)
    add_para(
        doc,
        "访存测试不仅验证 DM 模块本身，也会覆盖 ALU 地址计算、立即数扩展、DMCtrl 控制、WDSel 写回选择以及 store 数据旁路。"
        "测试程序应包含正偏移和负偏移的 lw/sw、store 后立即 load、store 数据来自前一条 ALU 指令、store 数据来自 load 指令等场景。"
        "对于 NEMU 统一内存模型，还应保证测试地址落在参考模型合法内存区域中，并与 RTL 地址归一化策略一致。",
    )
    add_para(
        doc,
        "如果 store 地址不一致，通常需要检查 ALU 输入 B 是否选择了正确的符号扩展偏移；如果 store 数据不一致，"
        "则要检查 RD2 的流水寄存器值和 store 数据前递路径；如果 load 写回数据不一致，则需要检查同步 SRAM 读出时机、"
        "MEM/WB 寄存器锁存以及 WDSel_FromMEM 的选择是否正确。通过 NEMU 对 store 和 load 的顺序语义作参考，"
        "可以快速区分是地址错误、数据错误还是提交时机错误。",
    )

    doc.add_heading("5.4.5 综合程序测试", level=3)
    add_para(
        doc,
        "综合程序用于模拟真实程序中多种机制交织的情况。理想的综合测试应包含全部 16 条指令，既有算术逻辑和移位运算，"
        "也有 load/store、条件分支、循环、jal 和 jalr；同时，应有连续 RAW 冒险、load-use 冒险、load-branch 冒险、"
        "store 数据前递和控制流错误路径冲刷。综合程序的价值不在于单独证明某一条指令正确，而在于验证当多个控制信号和流水线状态"
        "同时变化时，处理器仍能保持与 NEMU 一致的提交序列。",
    )

    doc.add_heading("5.5 自动化运行流程与错误定位", level=2)
    add_para(
        doc,
        "NEMU difftest 的自动化运行主要在 WSL/Linux 环境中完成。首先构建或安装 NEMU shared object，随后通过 Makefile "
        "或 run_nemu_difftest.sh 构建 Verilator 仿真模型并运行比较。工程提供的 install_nemu_wsl.sh 会尽量自动完成依赖安装、"
        "NEMU 获取、riscv32 shared-object 配置和 16 条指令子集补丁。完成后，脚本会输出 NEMU_SO 的实际路径，用户将该路径传给"
        " difftest 运行脚本即可。",
    )
    add_code_block(
        doc,
        [
            "cd /mnt/e/riscv_comp_ini/riscv_comp",
            "bash tools/difftest_nemu/install_nemu_wsl.sh",
            "",
            "make -f tools/difftest_nemu/Makefile run \\",
            "  NEMU_SO=/home/hhx/riscv_tools/nemu/build/riscv32-nemu-interpreter-so \\",
            "  PROGRAM=hex/nemu_compatible.hex \\",
            "  CYCLES=300",
        ],
    )
    add_para(
        doc,
        "运行脚本会调用 Verilator 编译 RTL 文件，生成 sim/nemu_obj 下的 C++ 仿真工程，并链接 tools/difftest_nemu/sim_main.cpp "
        "和 nemu_ref.cpp。运行时，PROGRAM 参数指定加载的 hex 程序，CYCLES 参数限制最大仿真周期，MAX_COMMITS 可用于限制最大提交条数。"
        "若输出 PASS，说明在给定程序和周期范围内，RTL 每条提交指令均与 NEMU 参考模型一致；若输出 FAIL，框架会给出首个 mismatch 的"
        "详细信息，用户可以据此打开对应波形，在出错 PC 附近查看取指、译码、执行、访存和写回信号。",
    )
    add_para(
        doc,
        "错误定位时可以按 mismatch 类型分层排查。PC mismatch 优先检查 NPC、PC、PipeRedirect、分支实际结果和预测信息；"
        "rd mismatch 优先检查指令字段传递、RegSel 和有效位；wdata mismatch 优先检查 ALUOp、ALUSrcA/B、WDSel、load 数据锁存和"
        " WBHoldValue；store mismatch 则重点查看 DMCtrl、地址偏移、PipeWD 和 store 数据前递。由于 difftest 停在首个错误提交点，"
        "通常只需观察该 commit 前后少量周期即可定位根因。",
    )

    doc.add_heading("5.6 本章小结", level=2)
    add_para(
        doc,
        "本章围绕当前 RISC-V 流水线处理器，设计了一套以 NEMU 为参考模型的差分验证工具链。小语言编译器解决了测试程序构造困难、"
        "机器码手写易错和分支偏移维护复杂的问题，使测试者能够用更高层次的语句描述寄存器运算、访存、分支和循环；"
        "NEMU lockstep difftest 则通过 Verilator 将 RTL 接入 C++ 仿真环境，在每次有效提交时驱动 NEMU 执行一步，并比较"
        " PC、寄存器写回和访存行为。二者结合后，处理器验证从单纯依赖人工看波形和最终状态检查，扩展为可自动运行、可快速定位、"
        "可持续回归的验证流程。该框架既能覆盖 16 条指令的基本功能，也能有效检查数据冒险、控制冒险和同步存储器时序约束下的复杂程序行为。",
    )

    doc.save(OUT)


if __name__ == "__main__":
    build()
