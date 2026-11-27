# 设计报告最终修订 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 以 E 盘生成版 DOCX 为底稿，交付一份内容与当前 RTL、最终 FPGA 工程一致，且无重复、无旧信号、无明显分页缺陷的最终修订版报告。

**Architecture:** 用只读审计脚本先固化失败条件和 CPU PPA 快照；用一次性的语义定位脚本按标题和文本替换内容，不依赖段落编号；技术框图作为独立可复用资源生成并替换；最后由 Microsoft Word 更新目录、导出 PDF，并逐页渲染检查。所有输出写入新文件，源报告不覆盖。

**Tech Stack:** Python 3、python-docx、lxml/OOXML、PowerShell + Microsoft Word/PowerPoint COM、Poppler、Pillow。

---

### Task 1: 建立报告回归审计与基线快照

**Files:**
- Create: `E:\riscv_final\tools\final_report_audit.py`
- Create: `E:\riscv_final\tmp\report-final\baseline.json`
- Test: `E:\riscv_final\CICC1002874+叩持+设计报告_生成版.docx`

- [ ] **Step 1: 定义失败检查**

  审计脚本检查：章节唯一性、Heading 长度、旧信号与旧实现术语、完全重复正文、相邻字符 n-gram 相似度、图表编号、Caption 样式、目录书签错误、批注/修订 XML、FPGA 关键词与最终实现数据、CPU PPA 文本快照。

  采用以下确定阈值：Heading 正文归类异常为去空白后长度大于 80；重复候选为非代码正文长度至少 45、相距不超过 12 个段落、2～4 字符 n-gram 余弦相似度至少 0.62。

- [ ] **Step 2: 在旧底稿上运行并验证失败**

  Run: bundled Python `final_report_audit.py --docx ...设计报告_生成版.docx --write-baseline ...baseline.json`

  Expected: non-zero；至少报告 `jalr_id_stall`、`IDPredTaken_in`、`IDForwardValue1`、表格/图注问题和 FPGA 最终字段缺失。

- [ ] **Step 3: 固化 PPA 快照**

  保存第 7 章及现有 PPA/综合相关表格文本哈希，最终审计必须逐项相同；FPGA 第 8 章的新实现数据不属于该快照。

### Task 2: 准备三张准确的技术图

**Files:**
- Create: `E:\riscv_final\report_assets\controlunit_flow_current.svg`
- Create: `E:\riscv_final\report_assets\hazard_detection_current.svg`
- Create: `E:\riscv_final\report_assets\fpga_system_final.png`
- Create: `E:\riscv_final\tools\export_fpga_report_figure.ps1`

- [ ] **Step 1: 生成当前 ControlUnit 流程图**

  内容限定为：译码与 rs1/rs2 使用分类 → 各级 RAW 比较 → 可用数据前递 → load/控制流相关停顿 → `PipeRedirect > stall > normal` 优先级 → `PCWrite`、`PipeFlushIDEX`、`BranchStall`、`ForwardValueA/B`、级间使能。不得出现 `IDForwardValue1`。

- [ ] **Step 2: 生成当前冒险检测图**

  三条并行路径：普通 RAW 前递；`load_use_stall`/`exmem_load_use_stall` 两级同步 load 等待；`branch_data_stall`/`BranchStall` 保护 ID 级 BEQ/BNE/JALR 操作数。重定向路径用 `PipeRedirect` 表示最高优先级。

- [ ] **Step 3: 从最终 FPGA 图导出报告图片**

  PowerPoint 只读打开 `...FPGA系统结构图_更新可编辑版.pptx`，在内存中将 CPU 框第三行替换为“16条指令子集”，以至少 3000 px 宽度导出 PNG，关闭时不保存源 PPTX。

- [ ] **Step 4: 视觉检查三张图**

  检查文字无遮挡、正交连线不穿过节点、信号名准确、缩放到 A4 正文宽度后仍可读。

### Task 3: 编写语义定位的最终修订器

**Files:**
- Create: `E:\riscv_final\tools\finalize_report.py`
- Read: `E:\riscv_final\riscv.v`
- Read: `E:\riscv_final\rtl\ControlUnit.v`
- Read: `E:\riscv_final\rtl\IM.v`
- Read: `E:\riscv_final\rtl\DM.v`
- Read: `E:\riscv_final\rtl\PC.v`

- [ ] **Step 1: 实现标题/文本定位工具**

  提供 `find_paragraph_exact(text, style)`、`find_heading_block(start, next_same_level)`、`replace_paragraph_text_preserve_style`、`replace_block`、`insert_picture_before`、`insert_table_before`。每个定位必须要求唯一命中，否则终止且不保存输出。

- [ ] **Step 2: 清除旧 RTL 内容**

  修正 DM 的 `memory` 描述、stall 代码、PC 代码、随机/控制冒险测试段落、IM 复位过强承诺；替换两张旧框图。内容以当前 RTL 原文核对，不根据旧报告推断。

- [ ] **Step 3: 修正图表与正文格式**

  删除第 1 章冗余元叙述；统一 Caption；更正第 5/6 章图表编号、缺失图注、“1.7 ns”和“图6-7上半部分”；调整表 3-14 列宽；所有表格首行重复、所有行禁止跨页拆分；代码框保持同页；一级标题统一分页；AI 章显示“十、AI使用说明”。

- [ ] **Step 4: 整体替换 FPGA 第八章**

  删除现有 FPGA Heading 1 与“总结与展望”之间全部内容，再插入 8.1～8.5、最终系统图、MMIO 地址表、四层验证表、资源/时序/DRC 表。仅陈述已有证据：仿真通过、实现满足时序、DRC 0 Error/22 Warning、JTAG 下载成功；不写实物画面验证完成。

- [ ] **Step 5: 保存新文件**

  Output: `E:\riscv_final\CICC1002874+叩持+设计报告_最终修订版.docx`

### Task 4: 运行结构回归并修复失败

**Files:**
- Test: `E:\riscv_final\CICC1002874+叩持+设计报告_最终修订版.docx`
- Modify if needed: `E:\riscv_final\tools\finalize_report.py`

- [ ] **Step 1: 运行完整审计**

  Expected: 章节唯一、旧信号 0、长 Heading 0、修订/批注 0、目录错误书签 0、FPGA 必需字段齐全、CPU PPA 快照一致。

- [ ] **Step 2: 人工复核高相似候选**

  对相似度达到 0.62 的候选逐条判断；属于概述/细节合理复现的记录保留理由，属于新旧方案并存的删除旧段。

- [ ] **Step 3: 检查 OOXML 可重新打开**

  用 python-docx 和 Microsoft Word 分别打开输出；Word 无修复提示。

### Task 5: Word 更新目录并完成逐页视觉 QA

**Files:**
- Modify: `E:\riscv_final\CICC1002874+叩持+设计报告_最终修订版.docx`
- Create QA only: `E:\riscv_final\tmp\report-final\final.pdf`
- Create QA only: `E:\riscv_final\tmp\report-final\pages\page-*.png`

- [ ] **Step 1: 使用 Word 更新字段并保存**

  更新全部 fields、目录和页码；再次保存为最终 DOCX。

- [ ] **Step 2: 导出 PDF 并渲染逐页 PNG**

  使用 Word COM 导出 PDF；Poppler 以 120～150 dpi 渲染所有页面。

- [ ] **Step 3: 逐页检查并迭代**

  重点检查目录、页 11 孤行、表 3-14/3-15、代码框、两张新冒险图、图表编号、第 8 章 FPGA 和第 9/10 章分页。发现任何裁切、跨页残片、异常留白、图题分离或字体问题就修改并重新执行 Steps 1～3。

- [ ] **Step 4: 最终重新运行审计**

  只在 Word 最终保存后重新运行结构审计；Expected: 全部 PASS。

### Task 6: 交付

**Files:**
- Deliver: `E:\riscv_final\CICC1002874+叩持+设计报告_最终修订版.docx`

- [ ] **Step 1: 核对源文件未被覆盖**

  比较生成版底稿和 F 盘修改版的大小/时间/哈希，确认均未改变。

- [ ] **Step 2: 只向用户交付 DOCX**

  QA PDF、PNG、脚本和审计日志不作为交付附件；说明 FPGA 章节已按最终工程更新，但未把 JTAG 下载夸大为实物画面验证。
