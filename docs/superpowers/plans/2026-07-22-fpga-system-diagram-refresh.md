# FPGA System Diagram Refresh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 生成一页与 AX7020 FPGA 系统新增外设和显示链路一致、CPU 内核保持抽象、可在 PowerPoint 中继续编辑的系统结构图。

**Architecture:** 从现有集创赛 PPT 的第 25 页复制模板页，仅保留背景、Logo、标题和标题下划线，再用原生 PowerPoint 图形重建系统级数据流。页面按 CPU 50 MHz 域、CDC 桥、25 MHz 像素子域和 125 MHz 串行子域组织，突出 Timer/LFSR、Tile pending/status、Score/digit renderer 与 HDMI 输出。

**Tech Stack:** Node.js、`@oai/artifact-tool`、PowerPoint 原生形状与连接线、presentation template-following QA 工具。

**Communication job:** 汇报结束时，评委应能看清贪吃蛇并非额外硬连线逻辑，而是 CPU 通过 MMIO、CDC 和视频输出链路完成的软硬件协同验证。

**Fixed paths:**

- Source PPTX: `E:\riscv_final\CICC1002874+叩持+PPT2_FPGA框图可编辑版.pptx`
- Scratch root: `C:\Users\11210\AppData\Local\Temp\codex-presentations\019f6af3-1c20-7040-9a9e-5bbb4fd2301e\fpga-system-diagram-refresh\tmp`
- Final PPTX: `E:\riscv_final\CICC1002874+叩持+FPGA系统结构图_更新可编辑版.pptx`
- Presentation skill dir: `C:\Users\11210\.codex\plugins\cache\openai-primary-runtime\presentations\26.715.12143\skills\presentations`
- Bundled Node: `C:\Users\11210\.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe`
- Bundled Python: `C:\Users\11210\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe`

**Execution guardrails:** `E:\fpga_codes\fpga_ax7020_pl_final\fpga_ax7020_pl\rtl` 与其工程文件全程只读；不得修改 RTL，不得运行仿真、综合、布局布线或位流生成。最终只允许修改本分支中的 PPT 生成/QA脚本、规格与计划，并在 `E:\riscv_final` 写入独立 PPTX。

---

### Task 1: 准备单页模板起始稿

**Files:**
- Create: scratch `template-frame-map.json`
- Create: scratch `template-audit.txt`
- Create: scratch `deviation-log.txt`
- Create: scratch `template-starter.pptx`

- [ ] **Step 1: 读取演示文稿规则并初始化 scratch**

完整读取 `content-rules.md`、`template-following.md`、`API_QUICK_START.md` 与 `API_DOCS.md`；创建固定 scratch root。所有模板中间文件只能写入 scratch。然后运行：

```powershell
<bundled-node> <presentation-skill-dir>\container_tools\setup_artifact_tool_workspace.mjs --workspace <scratch-root>
```

所有 presentation helper 均通过 `<bundled-node> <presentation-skill-dir>\...` 的绝对路径执行，工作目录统一为 `<scratch-root>`。

- [ ] **Step 2: 审计现有可编辑PPT**

运行：

```powershell
<bundled-node> <presentation-skill-dir>\template_following_scripts\inspect_template_deck.mjs --workspace <scratch-root> --pptx "E:\riscv_final\CICC1002874+叩持+PPT2_FPGA框图可编辑版.pptx" --out-dir <scratch-root>\template-inspect --scale 1
```

预期：识别 32 页，生成 1280×720 页面预览并输出全部布局；第 25 页标题为“FPGA软硬件协同验证架构”。

- [ ] **Step 3: 记录模板审计与建立单页映射**

创建 `template-audit.txt`、`deviation-log.txt` 和 `template-frame-map.json`。将输出第 1 页映射到源第 25 页；用源检查结果中的稳定 shape IDs 标记标题改写与旧正文删除，背景、Logo、标题下划线保留。`deviation-log.txt` 记录“旧系统图正文被新的系统级结构替换，模板品牌与标题体系保持”。

- [ ] **Step 4: 验证模板映射**

```powershell
<bundled-node> <presentation-skill-dir>\template_following_scripts\validate_template_plan.mjs --workspace <scratch-root> --map <scratch-root>\template-frame-map.json --inspect <scratch-root>\template-inspect\template-inspect.ndjson --source-slide-count 32
```

预期：模板计划检查通过，未解析 edit target 为 0。

- [ ] **Step 5: 生成模板起始稿和旧图基线fixture**

```powershell
<bundled-node> <presentation-skill-dir>\template_following_scripts\prepare_template_starter_deck.mjs --workspace <scratch-root> --pptx "E:\riscv_final\CICC1002874+叩持+PPT2_FPGA框图可编辑版.pptx" --map <scratch-root>\template-frame-map.json --out <scratch-root>\template-starter.pptx --preview-dir <scratch-root>\template-starter-preview --layout-dir <scratch-root>\template-starter-layout --contact-sheet <scratch-root>\template-starter-contact-sheet.png --scale 1
```

预期：起始稿只有一页，背景、Logo、标题体系与源模板一致；该单页同时作为旧图 baseline fixture，避免 QA 仅因源文件有 32 页而失败。

### Task 2: 建立结构与内容验收检查

**Files:**
- Create: `tools/qa_fpga_system_diagram_refresh.mjs`

- [ ] **Step 1: 写结构检查脚本**

检查以下条件：

- 仅一页且 PPT 页面比例为 16:9；最终预览证据单独断言为 1280×720；
- 标题为“FPGA软硬件协同验证架构”；
- QA脚本从 starter 内部自动识别并生成背景和 Logo 图片 allowlist；最终 PPTX 经 artifact-tool 重导入后，图片/image-fill 必须是该 allowlist 的子集，禁止新增位图图解；
- 必须存在 CPU、MMIO、Timer、LFSR、Tile pending/status、Score、tile_write_cdc、tile renderer、digit renderer、RGB 合成、TMDS 编码/串行化和 HDMI 节点；
- 必须存在 `sys_clk`、`key_n`、`led_n`、`hdmi_oen=0`、16周期POR、`video_clock_gen/MMCM`、POR完成且locked后释放复位、IM/程序存储、DM+MMIO地址译码、640×480时序发生器和 `square_renderer`；
- CPU 域、25 MHz 像素子域、125 MHz 串行子域标签存在；
- 通过固定对象名检查关键边：`tile_write_cdc → Tile RAM → tile_renderer`、busy/ack反馈、Score 2FF通路、方块2FF+帧首锁存通路、RGB合成到TMDS；
- CDC固定标签必须包含 `req/ack toggle`、`addr/value hold until ack`、`pixel_we one cycle` 和 `cpu_busy = request outstanding`；
- 固定标签必须包含 `status = cdc_busy || pending`、`LED低有效反相`、`数字 > 方块 > Tile`、`TMDS编码×3`、`串行化×4`；
- 禁止出现“暂停CPU流水线”“CPU pipeline backpressure”等错误表述；
- 所有新增正文对象必须属于 shape/textbox/connector；
- 所有对象均位于画布内，文本缩放比例不得低于 0.85，正文有效字号不低于 12 pt，模块标题为 14–18 pt；
- 导出逐对象 intersection 报告；容器包含和连接线端点接触列入白名单，文字/形状遮挡、连线压字和 masking overlay 计为失败；
- 检查文本框 clipping、overflow、异常换行和单行标题换行。

- [ ] **Step 2: 对单页旧图fixture运行内容检查并确认失败**

输入 `<scratch-root>\template-starter.pptx`，分别断言缺少 Timer/LFSR 独立节点、Score/digit renderer、25/125 MHz 子域区分和关键边；预期以内容错误码失败，而不是以页数错误失败。

### Task 3: 绘制更新后的可编辑系统结构图

**Files:**
- Create: `tools/build_fpga_system_diagram_refresh.mjs`
- Output: `E:\riscv_final\CICC1002874+叩持+FPGA系统结构图_更新可编辑版.pptx`

- [ ] **Step 1: 导入模板起始稿并清理旧正文**

使用 artifact-tool 导入单页起始稿，保留背景、Logo、标题和下划线；标题保持“FPGA软硬件协同验证架构”。

- [ ] **Step 2: 先绘制连接线和时钟域边界**

连接线统一横平竖直并位于节点后方：

- KEY → 2FF → CPU/MMIO；
- CPU/MMIO → 低有效反相 → `led_n`；
- Timer/LFSR → CPU 软件；
- Tile 地址/数据/写请求 → 一深度 pending 缓冲 → tile_write_cdc → Tile RAM → tile_renderer；
- `tile_write_cdc` 使用 req/ack toggle 握手；地址和值在 CPU 域保持到应答，像素域产生单周期 `pixel_we`；`cpu_busy` 表示请求尚未收到像素域应答；
- CDC busy/ack 与 pending 经 OR 形成 `MMIO status = cdc_busy || pending`，供软件轮询；明确标注“不暂停CPU流水线”；
- Score → 2FF → digit renderer；
- 可选方块属性 → 2FF + frame latch → square renderer；
- 三路像素源 → `数字计分 > 方块覆盖 > Tile图层` RGB合成 → TMDS编码×3 → 串行化×4 → HDMI。

线型与配色固定为：主数据通路使用蓝绿色实线，CDC请求/应答使用紫色实线，复位和status/busy反馈使用虚线，兼容方块支路使用低饱和灰色虚线。所有连接线必须横平竖直，并在节点之前创建。

- [ ] **Step 3: 绘制实体节点**

CPU 核心只保留黑盒标签“五级流水线 / RV32I”；绘制 IM/程序存储和 DM+MMIO地址译码。MMIO 内部或邻接节点完整呈现 Timer、LFSR、Tile地址/数据、pending、status、Score。将方块兼容支路设为低饱和灰色虚线，Tile 和 Score 作为主视觉通路。

- [ ] **Step 4: 绘制时钟复位支持带**

标明 16 周期 POR 移位寄存器、按键2FF同步、`sys_clk=50 MHz`、MMCM、`pixel_clk=25 MHz`、`tmds_clk=125 MHz`、POR完成且MMCM locked后的复位释放条件，以及 `hdmi_oen=0`。视频域增加 640×480 时序发生器；TMDS串行器跨25/125 MHz边界并标注 `pixel_clk/CLKDIV + tmds_clk/CLK`。

- [ ] **Step 5: 添加验证闭环页脚**

页脚固定文案：`按键控制 → CPU执行贪吃蛇程序 → MMIO更新图块与分数 → CDC/像素渲染 → HDMI实时显示`。

- [ ] **Step 6: 导出PPT、PNG、布局JSON和检查快照**

预期：输出一页可编辑 PPT；所有新增模块均为 shape/textbox/connector；预览输出精确为 1280×720。

### Task 4: 视觉与模板一致性复核

**Files:**
- Inspect: scratch preview PNG
- Inspect: scratch layout JSON
- Inspect: final PPTX

- [ ] **Step 1: 全尺寸检查页面**

确认主阅读顺序为“板级/时钟 → CPU/MMIO → CDC → 视频合成 → HDMI”，文字不挡线，主次路径清晰。

- [ ] **Step 2: 运行结构、交叠和可编辑性QA**

运行：

```powershell
<bundled-node> E:\riscv_final\.worktrees\fpga-block-diagram\tools\qa_fpga_system_diagram_refresh.mjs <scratch-root>\template-starter.pptx "E:\riscv_final\CICC1002874+叩持+FPGA系统结构图_更新可编辑版.pptx" <scratch-root>\template-starter-layout\slide-01.layout.json <scratch-root>\layout\final\slide-01.layout.json
```

QA脚本内部通过 Artifact Tool 重导入 starter 与 final PPTX，生成对象 inventory；以模板审计产生的背景/Logo allowlist 检查无新增图片/image-fill，并检查新增对象类型。生成逐对象 intersection、字体、换行和 clipping 报告。预期：`status=pass`、`issueCount=0`。

- [ ] **Step 3: 运行模板一致性检查**

运行：

```powershell
<bundled-node> <presentation-skill-dir>\template_following_scripts\check_template_fidelity.mjs --workspace <scratch-root> --final-pptx "E:\riscv_final\CICC1002874+叩持+FPGA系统结构图_更新可编辑版.pptx" --map <scratch-root>\template-frame-map.json --starter-pptx <scratch-root>\template-starter.pptx --starter-layout-dir <scratch-root>\template-starter-layout --final-layout-dir <scratch-root>\layout\final --edit-dir E:\riscv_final\.worktrees\fpga-block-diagram\tools
```

结合 `deviation-log.txt` 与第25页/starter基线，预期：`status=pass`、零新增模板问题、零 unresolved placeholder、零 masking overlay。

- [ ] **Step 4: 运行画布溢出检查**

运行：

```powershell
<bundled-python> <presentation-skill-dir>\container_tools\slides_test.py "E:\riscv_final\CICC1002874+叩持+FPGA系统结构图_更新可编辑版.pptx"
```

预期：`Test passed. No overflow detected.`

- [ ] **Step 5: 提交生成与QA脚本**

提交：

- `tools/build_fpga_system_diagram_refresh.mjs`
- `tools/qa_fpga_system_diagram_refresh.mjs`

提交信息：`feat: refresh editable FPGA system diagram`

- [ ] **Step 6: 检查只读工程未发生变化**

对 FPGA 工程运行只读文件状态/时间戳核对；确认没有 RTL、仿真、综合、布局布线或位流产物变化。

### Task 5: 最终交付

**Files:**
- Deliver: `E:\riscv_final\CICC1002874+叩持+FPGA系统结构图_更新可编辑版.pptx`

- [ ] **Step 1: 重导入最终PPTX**

使用 artifact-tool 重新打开 `E:\riscv_final\CICC1002874+叩持+FPGA系统结构图_更新可编辑版.pptx`，检查文件非空、仅一页、标题正确、对象可解析，并将最终重导入预览写入 `<scratch-root>\reimport-preview\slide-01.png`。

- [ ] **Step 2: 返回交付链接**

返回独立 PPTX 的 Markdown 链接；声明该文件仅含更新后的 FPGA 系统结构图，源 PPT 与 FPGA RTL 未修改，也未运行仿真或综合。
