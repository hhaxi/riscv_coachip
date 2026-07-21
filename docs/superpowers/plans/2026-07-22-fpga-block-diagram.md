# FPGA Block Diagram Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在现有答辩 PPT 的验证章节后加入一页可编辑的 FPGA 系统结构框图，准确展示 RISC-V CPU 运行贪吃蛇程序并通过 MMIO、跨时钟域桥和 HDMI 显示链路完成板级验证。

**Architecture:** 复用现有 PPT 的标题、页脚和色彩体系，在第 24 页之后插入一页。主体按 CPU 时钟域、跨时钟域桥、视频时钟域从左到右组织，上方独立绘制时钟/复位支撑通路，并用两条并行显示支路区分图块握手 CDC 与方块属性帧首锁存。

**Tech Stack:** PowerPoint 原生图形、`@oai/artifact-tool`、Python/LibreOffice 渲染与幻灯片检查工具。

---

### Task 1: 建立可编辑幻灯片骨架

**Files:**
- Create: `tools/build_fpga_block_diagram.mjs`
- Read: `CICC1002874+叩持+PPT2_架构图可编辑版.pptx`
- Create: `CICC1002874+叩持+PPT2_FPGA框图可编辑版.pptx`

- [ ] **Step 1: 加载原 PPT 并复制与验证章节一致的版式**

保留原文件不覆盖，在第 24 页之后插入新页，沿用标题、页码、页脚和背景元素。

- [ ] **Step 2: 建立三个功能区域**

创建“CPU 时钟域”“跨时钟域桥”“视频时钟域”三个浅色区域，保证边界清晰且不形成厚重卡片堆叠。

- [ ] **Step 3: 导出初版并确认幻灯片数量**

运行生成脚本。预期输出文件包含 32 页，新页位于原第 24、25 页之间。

### Task 2: 绘制真实 FPGA 数据通路

**Files:**
- Modify: `tools/build_fpga_block_diagram.mjs`
- Reference: `fpga_ax7020_pl/rtl/fpga_top.v`
- Reference: `fpga_ax7020_pl/rtl/generated/riscv_fpga.v`
- Reference: `fpga_ax7020_pl/rtl/tile_write_cdc.v`
- Reference: `fpga_ax7020_pl/rtl/hdmi_square_demo.v`

- [ ] **Step 1: 绘制 CPU 与内部存储/MMIO**

在 `riscv_fpga` 容器中放置 RISC-V CPU、IM/贪吃蛇程序、DM 与 MMIO 地址译码；将按键、LED、Timer、LFSR、方块属性和图块接口作为 MMIO 内容展示。

- [ ] **Step 2: 绘制图块写入握手通路**

从 MMIO 图块接口连接 `tile_write_cdc`，正向标注 `we / addr / value`，外部反向只标注 `busy / status`；在 CDC 模块内部注明 request/ack toggle 握手机制，再连接像素域图块存储与渲染。

- [ ] **Step 3: 绘制方块属性帧同步支路**

从 MMIO 的 `square_x/y/rgb` 输出连接 `square_frame_sync`，明确标注“独立两级采样 + 帧首锁存”，再连接方块渲染器；`frame_start` 由视频时序的坐标产生，该路径不经过请求/应答 CDC。

- [ ] **Step 4: 绘制视频输出链**

由 `video_timing_640x480` 输出 `x/y/active` 至两个渲染器；图块与方块结果进入 RGB 合成。合成 RGB 与 `active/de` 分别进入蓝、绿、红三路 TMDS 编码器，`hsync/vsync` 仅连接蓝通道的 `c0/c1`；三条数据通道和一条 TMDS 时钟通道分别串行化后连接 HDMI 接口。

- [ ] **Step 5: 绘制时钟与复位支撑链**

将系统时钟连接 CPU 域与 `video_clock_gen`；由时钟模块产生 pixel clock、TMDS clock 和 locked，并将上电复位/锁定关系连接到 CPU、CDC 和视频域。

### Task 3: 渲染和验证

**Files:**
- Render: `CICC1002874+叩持+PPT2_FPGA框图可编辑版.pptx`
- Create: temporary slide previews and inspection reports

- [ ] **Step 1: 渲染新增幻灯片**

运行 PowerPoint 渲染工具。预期新增页可以正常显示，没有缺失字体或空白模块。

- [ ] **Step 2: 检查文字和连线**

检查所有标签不溢出、不被连线遮挡；主线横平竖直，反馈线与时钟线使用不同线型或颜色。

- [ ] **Step 3: 执行幻灯片检查**

运行布局检查工具。预期新增页无文字溢出或越界；原稿已有告警不得新增。

- [ ] **Step 4: 核对文件结构与原生可编辑性**

断言最终文件为 16:9、共 32 页、新增页为第 25 页、原第 25 页顺延为第 26 页，并检查原 31 页的顺序和内容未被改变。检查新增页核心模块均为独立的 PowerPoint shape/textbox/connector，而不是整页位图或不可拆分的组合栅格。

- [ ] **Step 5: 对照 RTL 核对拓扑**

按信号清单逐项核对：按键输入与 LED 输出；MMIO 图块 `we/addr/value` 正向和 `busy/status` 反馈；方块属性两级采样、`frame_start` 帧首锁存；`x/y/active` 到渲染器；RGB 与 `active/de` 到三路编码；`hsync/vsync` 仅到蓝通道；三数据通道及时钟通道到串行器和 HDMI。

- [ ] **Step 6: 完成结果核对**

逐页全尺寸渲染检查最终 32 页，确认所有模块、文字、颜色和连接线均为可编辑 PowerPoint 对象，并保留原始 PPT 文件。
