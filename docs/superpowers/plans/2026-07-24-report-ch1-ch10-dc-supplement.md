# Report Chapter 1 and Chapter 10 DC Supplement Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在现有设计报告第一章和第十章补充职责明确、数据一致且无修订痕迹的DC综合说明。

**Architecture:** 使用`python-docx`复制源文档，在指定正文段落后插入与相邻段落同样式的新内容，并替换第十章一处结果段落。生成后通过OOXML审计、章节文本检查和Microsoft Word渲染检查验证成品。

**Tech Stack:** Python 3、python-docx、OOXML/zipfile、Microsoft Word COM渲染脚本

---

### Task 1: 建立可重复的文档修改脚本

**Files:**
- Create: `E:\riscv_final\tools\supplement_report_ch1_ch10_dc.py`
- Read: `E:\riscv_final\tmp\report_dc_ch1_ch10_source.docx`
- Create: `E:\riscv_final\CICC1002874+叩持+设计报告_DC综合完善版_第一十章补充版.docx`

- [ ] **Step 1: 通过精确正文查找定位插入点**

查找第一章以“本工程采用面向物理实现的设计方法”开头的段落、第十章“已完成工作”范围内以“验证工具链包含”开头的段落，以及“设计成果”下以“本设计形成了”开头的结果段落；任何定位不唯一时停止执行。

若当前源文件在第九章末至第十章开头存在标题缺失和正文残句，则从任务开始时的快照中恢复第十章标题、“已完成工作”标题及两段开篇正文；不恢复其他被删减内容。

- [ ] **Step 2: 插入第一章目标性DC概述**

在第一章物理实现段落后插入规格文件给出的DC目标与约束口径，并复制相邻正文段落属性。

- [ ] **Step 3: 插入第十章流程性DC总结**

在第十章“验证工具链包含”段落之后插入DC全流程闭环说明。

- [ ] **Step 4: 整理第十章量化成果段**

替换“设计成果”首段，使综合流程描述和量化结果分工明确，避免两段重复。

- [ ] **Step 5: 保存生成文件**

运行：

```powershell
python E:\riscv_final\tools\supplement_report_ch1_ch10_dc.py
```

预期：输出新DOCX，源文件哈希不变。

### Task 2: 文档结构与数据审计

**Files:**
- Test: `E:\riscv_final\CICC1002874+叩持+设计报告_DC综合完善版_第一十章补充版.docx`

- [ ] **Step 1: 检查新增段落位置**

提取第一章和第十章正文，确认新增内容分别位于“设计目标”和“设计成果”之前。

- [ ] **Step 2: 检查DC数据一致性**

确认文档包含`5 ns`、`WCCOM`、`41个ICG`、`99.43%`、`216656.07`和`6.2150 mW`，且99.43%只作为门控寄存器覆盖率。

- [ ] **Step 3: 检查修订和批注**

检查DOCX包内不存在`comments.xml`，正文不存在`w:ins`、`w:del`、`w:moveFrom`或`w:moveTo`。

### Task 3: Word渲染与版式检查

**Files:**
- Render: `E:\riscv_final\doc_review_ch1_ch10_dc\`

- [ ] **Step 1: 使用Word渲染成PDF或逐页图片**

运行现有`render_with_word.ps1`或等价Word COM脚本。

- [ ] **Step 2: 检查第一章和第十章相关页面**

确认新增段落无溢出、标题未孤立、表格和题注未错位、页码连续。

- [ ] **Step 3: 将通过检查的成品复制到源文件目录**

输出：

```text
F:\hust\竞赛\2026集创赛\CICC1002874+叩持+设计报告_DC综合完善版_第一十章补充版.docx
```

保留原文件不变。
