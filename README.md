# RISC-V 五级流水线 CPU

面向同步 SRAM 的 32 位 RISC-V 处理器。工程采用 Verilog，实现 IF、ID、EX、MEM、WB 五级流水线和 16 条 RV32I 子集指令。主分支的 [riscv.v](riscv.v) 是竞赛报告对应的单文件 RTL，配套回归可用 Icarus Verilog 运行。

![五级流水线架构图，展示 NPC 预取、EX 级数据 SRAM 访问及旁路前递](report_assets/architecture_current_cropped.png)

## 设计要点

- **同步 SRAM 预读取**：指令 SRAM 使用 `NPC[11:2]` 作为地址，在 PC 更新的边沿发起下一次取指。有效的 load/store 在 EX 级使用 `ExAddr` 发起数据 SRAM 访问，与后续 MEM/WB 的结果采集对齐。
- **数据冒险处理**：旁路网络向 EX 运算和 ID 分支判断提供操作数。load 结果尚未就绪时，流水线按依赖关系停顿。
- **控制流恢复**：单入口 BTB 提供取指预测，ID 级判断分支并在需要时重定向和冲刷。
- **复位与有效位**：ControlUnit 内含两级异步置位、同步释放的复位同步器。流水线用有效位标记气泡，保留的载荷不会提交副作用。

支持的指令：

| 类别 | 指令 |
| --- | --- |
| 寄存器运算 | `add`、`sub`、`and`、`or`、`xor`、`sll`、`srl`、`sra` |
| 立即数运算 | `addi`、`ori` |
| 字访存 | `lw`、`sw` |
| 分支与跳转 | `beq`、`bne`、`jal`、`jalr` |

## 快速开始

在 Windows 上准备 Git、PowerShell、Icarus Verilog（`iverilog` 和 `vvp`）以及 Python 3.10 或更新版本。确保这些命令位于 PATH 中。

```powershell
git clone https://github.com/hhaxi/riscv_coachip.git
cd riscv_coachip
powershell -ExecutionPolicy Bypass -File .\tb\run_tests.ps1
python -m unittest discover -s tools/tiny_lang_compiler/tests -v
```

CPU 回归包含 11 项定向用例、`code.hex` 程序、两项复位专项和 50 组随机差分（种子 3001–3050）。随机差分使用仓库内的退休指令记分板。输出写入 `.build/`，可在 `.build/randdiff/summary.txt` 查看随机测试汇总。

也可以手动运行定向测试。测试平台自带 SRAM 行为模型。

```sh
iverilog -g2012 -s riscv_core_tb -o core.vvp riscv.v tb/riscv_core_tb.v
vvp core.vvp
```

预期输出为 `PASS riscv_core_tb`。程序映像的指令与波形信号参见 [code.hex 指令表](tb/codehex_instruction_map.md)，自定义测试程序可使用 [小语言编译器](tools/tiny_lang_compiler/README.md) 生成。

## 目录与结果

| 路径 | 内容 |
| --- | --- |
| [`riscv.v`](riscv.v) | CPU 顶层与所有 RTL 子模块 |
| [`tb/`](tb/) | 定向仿真、复位测试、随机差分及运行脚本 |
| [`hex/`](hex/) | 回归程序映像 |
| [`performance_current/`](performance_current/) | 五组性能程序、统计测试平台和历史结果 |
| [`stress_test/`](stress_test/) | 压力测试与冒险测试的生成器、映像和预期数据 |
| [`tools/tiny_lang_compiler/`](tools/tiny_lang_compiler/) | 测试程序编译器、示例和单元测试 |
| [`docs/`](docs/) · [`report_assets/`](report_assets/) | 竞赛报告、核对记录和配图 |

独立性能测试台对 `code_hex` 记录了 575 周期、567 条退休指令，CPI 为 1.014。该计数口径从内部同步复位释放后开始，并单独统计在 ID 完成的分支。完整口径参见 [性能结果](performance_current/tables/performance_summary.md)。最终 RTL 的版本指纹与复跑记录参见 [SRAM 改名与复位回归报告](docs/verify_memory_rename_summary.md)。

## 历史版本

`main` 保留报告对应的 CPU 版本。早期工程的已有 Git 历史和未提交源码快照可通过 `archive/*` 标签查看。标签反映有据可查的工程来源和分支实验。

| 原目录 | 设计阶段 | 标签 |
| --- | --- | --- |
| `riscv_comp` | 早期流水线，使用独立的级间寄存器、冒险检测和前递模块 | `archive/comp` |
| `riscv_comp - 副本 - 副本` | 多周期 FSM 与同步 SRAM 适配 | `archive/comp-copy-copy` |
| `riscv_comp_pipline` | 五级流水线，含前递、停顿和冲刷 | `archive/comp-pipeline` |
| `riscv_comp_pipline_bp` | 增加静态分支预测 | `archive/comp-pipeline-bp` |
| `riscv_comp - 副本` | 静态预测流水线和 `work_riscv_comp_ini` 工作副本 | `archive/comp-copy` |
| `riscv_comp_mul` | 将流水状态分布在原有模块内的另一套五级流水线 | `archive/comp-mul` |
| `riscv_comp_ini` | 同步 SRAM、编译器与历史差分验证框架 | `archive/comp-ini` |
| `riscv_final` | 报告阶段的拆分 RTL 和其他实现快照 | `archive/final-alternates`、`archive/final-original-head` |

```sh
git tag --list "archive/*"
git show archive/comp-pipeline-bp:rtl/riscv.v
git archive --format=zip -o comp-ini-snapshot.zip archive/comp-ini
```

历史 NEMU/Verilator、Spike 和轻量差分脚本位于 `archive/comp-ini` 的 `riscv_comp/`。DC、Innovus 和 Yosys/断言检查位于 `archive/final-alternates`。AX7020 的早期 FPGA 工程位于 `archive/fpga-scaffold`。这些流程各自绑定当时的 RTL 层次和工具依赖，复跑时使用对应标签下的文件。ASIC 综合指标与板级实验记录见 [设计报告](docs/CICC1002874+叩持+设计报告_DC综合完善版_第一十章补充版.docx)。
