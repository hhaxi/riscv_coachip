# 项目任务记忆列表

> 本列表根据当前工作区中留存的设计文档、实施计划、Git 记录和交付文件整理，用于在后续对话中快速恢复上下文。
>
> 最后整理：2026-07-23

## 历史任务

- [x] **RISC-V 控制与数据通路精简**（2026-07-16）
  - 目标：精简 `riscv.v` 中冗余控制字段和流水寄存路径，同时保持现有 ISA 行为。
  - 主要内容：移除冗余 NPC/存储数据路径，ALU 控制改为直接使用 4 位操作码，合并 ALU 结果寄存器，并对流水有效位采用有效门控。
  - 记忆依据：[设计说明](docs/superpowers/specs/2026-07-16-riscv-control-refactor-design.md)；[实施计划](docs/superpowers/plans/2026-07-16-riscv-control-refactor.md)
  - 当前痕迹：相关结构测试、随机差分测试及最终验证目录仍保留在工作区。

- [x] **ControlUnit 复位同步器迁移**（2026-07-19）
  - 目标：把“两级异步置位、同步释放”复位逻辑从顶层 `riscv` 移入 `ControlUnit`，并保留既有接口兼容性。
  - 主要内容：由 `ControlUnit` 接收原始复位并输出 `rst_sync`，现有模块继续使用同步复位。
  - 记忆依据：[设计说明](docs/superpowers/specs/2026-07-19-controlunit-reset-sync-design.md)；[实施计划](docs/superpowers/plans/2026-07-19-controlunit-reset-sync.md)
  - 当前痕迹：`tb/controlunit_reset_sync_tb.v`、结构测试和复位同步随机差分验证目录仍保留。

- [x] **FPGA 系统结构框图制作**（2026-07-22）
  - 目标：依据实际 FPGA 工程生成可编辑的系统结构图，展示 RISC-V CPU、MMIO、跨时钟域桥和 HDMI 显示链路。
  - 主要内容：在原答辩 PPT 的验证章节后加入可编辑框图页，并保持原有版式与视觉风格。
  - 记忆依据：[设计说明](docs/superpowers/specs/2026-07-22-fpga-block-diagram-design.md)；[实施计划](docs/superpowers/plans/2026-07-22-fpga-block-diagram.md)
  - 当前交付：`CICC1002874+叩持+PPT2_FPGA框图可编辑版.pptx`、`fpga系统图.pptx`。

- [x] **设计报告最终修订**（2026-07-22 至 2026-07-23）
  - 目标：使报告内容与当前 RTL 和最终 FPGA 工程一致，清除重复、旧信号和明显分页问题，并保留 CPU PPA 数据。
  - 主要内容：建立报告审计、更新 RTL/FPGA 描述和技术图、用 Word 更新目录并进行 PDF 逐页检查。
  - 记忆依据：[设计说明](docs/superpowers/specs/2026-07-22-report-final-revision-design.md)；[实施计划](docs/superpowers/plans/2026-07-22-report-final-revision.md)
  - 当前交付：`CICC1002874+叩持+设计报告_最终修订版.docx`，以及报告审计、渲染和插图资源。

- [x] **SRAM 适配与低功耗补充页**（2026-07-23）
  - 目标：整理 SRAM 适配与低功耗相关内容，形成两页可编辑演示文稿。
  - 当前交付：`CICC1002874+叩持+SRAM适配与低功耗_两页可编辑版.pptx`。

- [x] **全项目指标统一核对与答辩总表**（2026-07-23）
  - 目标：统一当前 RTL 性能、冒险事件、分支预测、随机差分、FPGA 路由后资源/时序以及 ASIC/PPA 待补项的统计口径。
  - 主要结论：五组程序共 689 条动态指令、754 周期，动态加权 CPI/IPC 为 1.0943/0.9138；相对多周期基线总周期加速 3.3594 倍；条件分支预测准确率 98.095%；随机差分 20/20 PASS。
  - FPGA 最终口径：5008 LUT、7482 Register、31 BRAM、0 DSP，WNS/WHS 为 +5.925 ns/+0.085 ns，DRC 为 0 Error/22 Warning。
  - 当前交付：[项目指标总表](project_metrics_summary.md)；[机器可读指标](project_metrics_summary.csv)
  - 状态说明：ASIC 面积、功耗、200 MHz 实现、Formality 和后仿仍明确标记为待最终报告，不与当前实测指标混算。

## 当前工作区状态提醒

- 当前 Git 工作区包含尚未提交的 RTL、测试文件修改和大量新生成的交付物；后续操作应避免覆盖或清理这些内容。
- 最近可见的 Git 记录包括 FPGA 框图设计/计划、load-branch hazard 修复和 `jal` 链接刷新修复。
- 后续新增任务时，在“历史任务”中追加一项，并至少记录日期、目标、依据文件、交付物和完成状态。
