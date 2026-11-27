from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor


OUT = "artifacts/冒险处理机制设计章节.docx"


def set_cell_shading(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), fill)
    tc_pr.append(shd)


def set_cell_text(cell, text, bold=False):
    cell.text = ""
    p = cell.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER if bold else WD_ALIGN_PARAGRAPH.LEFT
    run = p.add_run(text)
    run.bold = bold
    run.font.name = "宋体"
    run._element.rPr.rFonts.set(qn("w:eastAsia"), "宋体")
    run.font.size = Pt(9.5)
    cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER


def style_doc(doc):
    sec = doc.sections[0]
    sec.top_margin = Cm(2.2)
    sec.bottom_margin = Cm(2.0)
    sec.left_margin = Cm(2.4)
    sec.right_margin = Cm(2.2)

    styles = doc.styles
    normal = styles["Normal"]
    normal.font.name = "宋体"
    normal._element.rPr.rFonts.set(qn("w:eastAsia"), "宋体")
    normal.font.size = Pt(10.5)
    normal.paragraph_format.line_spacing = 1.25
    normal.paragraph_format.space_after = Pt(6)

    for name, size, color in [("Heading 1", 16, "1F4E79"), ("Heading 2", 12.5, "1F4E79")]:
        st = styles[name]
        st.font.name = "黑体"
        st._element.rPr.rFonts.set(qn("w:eastAsia"), "黑体")
        st.font.size = Pt(size)
        st.font.bold = True
        st.font.color.rgb = RGBColor.from_string(color)
        st.paragraph_format.space_before = Pt(10)
        st.paragraph_format.space_after = Pt(6)


def add_para(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.first_line_indent = Pt(21)
    p.paragraph_format.line_spacing = 1.25
    r = p.add_run(text)
    r.font.name = "宋体"
    r._element.rPr.rFonts.set(qn("w:eastAsia"), "宋体")
    r.font.size = Pt(10.5)
    return p


def add_heading(doc, text):
    doc.add_heading(text, level=2)


def build():
    doc = Document()
    style_doc(doc)

    title = doc.add_heading("冒险处理机制设计", level=1)
    title.alignment = WD_ALIGN_PARAGRAPH.LEFT

    add_heading(doc, "数据相关冒险的判定")
    add_para(
        doc,
        "本设计采用五级流水线结构，指令在取指、译码、执行、访存和写回阶段之间并行推进。"
        "由于后一条指令可能在译码或执行阶段使用前一条指令尚未写回的寄存器结果，"
        "因此控制单元需要持续比较流水线中各级指令的目的寄存器和当前指令的源寄存器，"
        "并根据数据是否已经可用选择前递或停顿。冒险判定以 IF/ID、ID/EX、EX/MEM、"
        "MEM/WB 等流水线寄存器中的有效位和写回控制信号为基础，只有当生产者指令有效、"
        "需要写回寄存器、目的寄存器不是 x0，且目的寄存器号与消费者源寄存器号相等时，"
        "才认为存在真实的数据相关。"
    )
    add_para(
        doc,
        "译码阶段首先根据 opcode 判断当前指令是否使用 rs1 和 rs2。R 型指令、sw、"
        "beq/bne 同时使用两个源寄存器，I 型运算、lw、jalr 使用 rs1，jal 不依赖通用寄存器。"
        "这种分类可以避免对无关字段进行误判，例如 addi 的 rs2 字段并不是源操作数，"
        "不能因为它与前序目的寄存器相等就引入不必要的气泡。控制单元中的 id_uses_rs1、"
        "id_uses_rs2 即承担这一作用，它们与各级 WR、RFWrite、WDSel 共同组成冒险检测条件。"
    )

    add_heading(doc, "旁路前递网络")
    add_para(
        doc,
        "对于 ALU 类指令、jal/jalr 的链接地址以及其他已经在 EX/MEM 或 MEM/WB 阶段形成稳定结果的指令，"
        "本设计优先通过旁路前递解决 RAW 冒险，而不是等待结果写回寄存器堆。EX/MEM 级能够前递的条件是："
        "流水线级有效、指令需要写回、目的寄存器不是 x0，并且写回来源不是内存读数据。"
        "当满足条件且目的寄存器与 ID/EX 阶段的 rs1 或 rs2 相等时，ForwardSelA 或 ForwardSelB "
        "选择 EX/MEM 级结果；若 EX/MEM 不匹配，则继续检查 MEM/WB 级和 WBHold 级。"
    )
    add_para(
        doc,
        "前递数据本身在控制单元内与选择信号一同生成，ForwardValueA 和 ForwardValueB 分别作为 ALU "
        "两个输入端的候选操作数。这样做的目的不是改变处理器功能，而是减少顶层和 MUX 模块内部过深的组合选择链，"
        "使综合工具更容易将比较逻辑、写回来源选择和 ALU 输入选择优化在同一局部范围内。"
        "对于 EX/MEM 级，前递值在 ALU 结果和 PCA4 之间选择；对于 MEM/WB 级，使用当前写回值；"
        "对于再后一拍的 WBHold 级，使用锁存的写回数据。若上述条件均不满足，则 ALU 输入保持 ID/EX "
        "流水寄存器中保存的 RD1_r 或 RD2_r。"
    )
    add_para(
        doc,
        "ID 阶段还存在一条专门服务于控制流预测的前递路径 IDForwardValue1。该信号主要用于 jalr "
        "在译码阶段计算预测目标地址。由于 jalr 的目标地址依赖 rs1，若 rs1 正由前序 ALU 或链接类指令产生，"
        "则可以从 EX/MEM、MEM/WB 或 WBHold 中取得最新值参与目标地址计算。该路径只对 ID 阶段控制流判断生效，"
        "不替代 EX 阶段 ALU 输入的主旁路网络。"
    )

    add_heading(doc, "Load-use 冒险与同步存储器约束")
    add_para(
        doc,
        "load 指令与普通 ALU 指令不同，其真正的写回数据来自数据存储器。当前实现面向同步 SRAM 和综合时序进行约束，"
        "不把 SRAM 的 Q 端数据在同一周期直接穿过多级选择器送入寄存器堆旁路网络。这样可以避免形成"
        "“SRAM Q -> 写回选择 -> 寄存器堆/旁路比较 -> ALU 输入寄存器”的长组合路径。"
        "因此，当 load 的消费者紧随其后时，单纯依赖 EX/MEM 前递是不正确的，因为此时数据尚未稳定可用。"
    )
    add_para(
        doc,
        "控制单元设置了两级 load-use 停顿检测。第一种情况是 load 位于 ID/EX 阶段，消费者仍在 IF/ID 阶段，"
        "此时 load_use_stall 置位；第二种情况是 load 推进到 EX/MEM 阶段，而消费者仍然等待在 IF/ID，"
        "此时 exmem_load_use_stall 置位。停顿期间 PCWrite 和 IRWrite 被拉低，PC 与 IF/ID 指令保持不变，"
        "同时 PipeFlushIDEX 置位，在 ID/EX 级注入一个空泡。经过两个周期后，load 数据进入更靠后的写回保持路径，"
        "消费者再进入执行阶段时可通过 WBHoldValue 前递获得正确操作数。"
    )
    add_para(
        doc,
        "这种处理方式牺牲了连续 load-use 序列中的部分 CPI，但换取了更清晰的时序边界。"
        "尤其在使用 SRAM 宏单元后，数据存储器读出延时往往占据较大比例，如果继续将 load 数据放在 MEM "
        "阶段直接参与后续多路选择，会显著拉长关键路径。将 load 消费者延后到数据可由寄存后的 WBHoldValue "
        "提供，能够把存储器读延时与后续 ALU 输入选择解耦，更符合综合和时序收敛需求。"
    )

    add_heading(doc, "控制冒险、预测与重定向")
    add_para(
        doc,
        "控制冒险主要来自 beq、bne、jal 和 jalr。由于严格同步 IM 在 IF 阶段无法立即获得当前指令内容，"
        "预测逻辑被放在 ID 阶段完成。NPC 模块根据 IF/ID 中的指令、PC、立即数和必要的寄存器值产生"
        "PredTaken_id 与 PredTarget_id。对于 jal，目标地址由 ID 阶段 PC 和 J 型立即数直接得到，"
        "因此预测为跳转；对于分支指令，采用简单静态预测策略：负偏移分支预测跳转，正偏移分支预测不跳转，"
        "该策略适合循环回跳场景；对于 jalr，若源寄存器值可通过 IDForwardValue1 得到并且不存在 load 相关风险，"
        "则在 ID 阶段计算预测目标。"
    )
    add_para(
        doc,
        "PC 模块在接收到 IDPredTaken_in 时，会把下一拍 PC 更新为预测目标，同时将 ifid_valid 置为"
        " !IDPredTaken_in。该设计表示：当 ID 阶段发现当前指令预测跳转时，顺序取来的下一条指令并不一定有效，"
        "因此不能继续作为正常指令流进入流水线；若没有预测跳转，则顺序指令保持有效。这样可以避免在预测跳转后，"
        "错误路径上的指令被当作有效指令译码。"
    )
    add_para(
        doc,
        "预测是否正确在 EX 阶段确认。NPC 模块根据 ID/EX 阶段保存的 opcode、funct3、预测信息、"
        "ALU zero 结果和实际操作数计算 actual_target_ex 与 branch_taken_ex。若分支实际跳转方向与预测方向不同，"
        "或实际跳转目标与预测目标不同，则 branch_mispredict 置位；jal 和 jalr 也分别比较预测目标与实际目标，"
        "产生 jal_mispredict 和 jalr_mispredict。三者任意为真时生成 PipeRedirect，NPC 被修正为实际下一条 PC："
        "分支未跳转时恢复为 idex_PCA4，分支跳转、jal 或 jalr 则恢复为实际目标地址。"
    )

    add_heading(doc, "停顿、冲刷与优先级")
    add_para(
        doc,
        "流水线控制中停顿和重定向可能在相近周期出现。当前设计规定 PipeRedirect 的优先级高于普通 stall，"
        "ControlUnit 中 stall 信号在生成时与 !PipeRedirect 相与，即当预测失败需要修正 PC 时，"
        "优先执行冲刷和重定向，而不是继续保持错误路径上的 IF/ID 指令。PipeFlushIDEX 由 stall 或 PipeRedirect "
        "共同产生：stall 时向 ID/EX 注入气泡以等待数据，Redirect 时清除错误路径指令并让 PC 跳转到正确目标。"
    )
    add_para(
        doc,
        "PCWrite 与 IRWrite 是保持流水线前端的两个核心控制信号。当 load-use 或 jalr_id_stall 发生时，"
        "PCWrite=0 使 PC 不更新，IRWrite=0 使 IR 保持当前指令，从而让消费者继续停留在 IF/ID 阶段。"
        "与此同时，ID/EX 级被 flush 成空操作，使生产者可以继续向后推进。这个策略本质上是“冻结消费者，"
        "放行生产者”，可以保证等待的数据最终进入可前递或可写回的位置。"
    )
    add_para(
        doc,
        "jalr 还设置了额外的 jalr_id_stall 和 IDJalrPredEn 控制。jalr 的预测目标依赖 rs1，"
        "如果 rs1 正由 ID/EX 阶段指令产生，则 ID 阶段无法可靠得到目标地址，需要停顿一个周期等待前递条件成熟。"
        "如果 rs1 来自 load 且数据仍未脱离存储器时序敏感区，id_jalr_load_hazard 会禁止 ID 阶段 jalr 预测，"
        "避免使用不稳定或错误的 rs1 值计算跳转目标。这样 jalr 在普通 ALU 相关下尽量使用前递减少气泡，"
        "在 load 相关下则保守等待，以保证跳转路径正确。"
    )

    doc.add_page_break()
    add_heading(doc, "主要冒险处理策略汇总")
    table = doc.add_table(rows=1, cols=4)
    table.style = "Table Grid"
    headers = ["冒险类型", "判定条件", "处理方式", "设计效果"]
    for i, h in enumerate(headers):
        set_cell_text(table.rows[0].cells[i], h, True)
        set_cell_shading(table.rows[0].cells[i], "D9EAF7")

    rows = [
        [
            "ALU-ALU RAW",
            "EX/MEM 或 MEM/WB 的 WR 与 ID/EX 的 rs1/rs2 相等，且生产者可写回",
            "通过 ForwardValueA/B 选择 EX/MEM、MEM/WB 或 WBHold 数据",
            "通常不产生气泡，保持 ALU 指令连续执行",
        ],
        [
            "Load-use RAW",
            "load 位于 ID/EX 或 EX/MEM，消费者在 IF/ID 需要同一寄存器",
            "冻结 PC 与 IR，flush ID/EX，等待数据进入写回保持路径",
            "避免 SRAM Q 端长组合路径，保证同步存储器读数据稳定",
        ],
        [
            "Store 数据相关",
            "sw 的 rs2 依赖前序指令结果",
            "通过 B 口前递形成 StoreData_ex，再送入 EX/MEM 保存",
            "保证写入 DM 的数据为最新值",
        ],
        [
            "分支控制冒险",
            "EX 阶段发现预测方向或目标与实际结果不一致",
            "PipeRedirect 修正 NPC，并 flush 错误路径",
            "保证错误路径指令不会提交",
        ],
        [
            "jal/jalr 控制冒险",
            "预测目标与 EX 阶段实际目标不同，或 jalr 源寄存器尚不可用",
            "jal 在 ID 阶段预测，jalr 根据 IDForwardValue1 预测；必要时停顿或重定向",
            "减少无条件跳转开销，同时保持间接跳转正确性",
        ],
    ]

    for row in rows:
        cells = table.add_row().cells
        for i, text in enumerate(row):
            set_cell_text(cells[i], text)

    add_heading(doc, "正确性与时序约束的配合")
    add_para(
        doc,
        "冒险处理机制的目标不仅是得到正确的寄存器值，还要避免为了功能正确而引入难以收敛的时序路径。"
        "因此，本设计没有简单地让所有可能的新值都直接穿过寄存器堆或顶层多级 MUX，而是将可前递的数据按阶段分类："
        "EX/MEM 只前递 ALU 结果或 PCA4，MEM/WB 前递非 load 的写回结果，load 数据则在进一步寄存后通过"
        " WBHoldValue 参与选择。这样的分层使控制逻辑能清楚地区分“功能上需要最新值”和“物理时序上已经稳定可用”"
        "这两个条件。"
    )
    add_para(
        doc,
        "整体来看，该机制对常见 ALU 相关采用旁路优先，对同步存储器相关采用停顿优先，对控制流相关采用"
        "ID 阶段预测和 EX 阶段校验相结合的方式。PCWrite、IRWrite、PipeFlushIDEX、PipeRedirect、"
        "ForwardSelA/B 和 IDForwardValue1 共同构成了流水线的协同控制接口。通过这些信号，流水线能够在多数情况下"
        "维持连续执行，在必须等待时只冻结前端和插入必要气泡，并在预测失败时及时清除错误路径，从而同时满足功能正确性、"
        "冒险覆盖完整性和综合时序可实现性。"
    )

    doc.save(OUT)


if __name__ == "__main__":
    build()
