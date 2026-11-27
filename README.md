# RISC-V 五级流水线 CPU

主分支的 CPU 源码为 [riscv.v](riscv.v)，来自 `D:\E\riscv_final\riscv.v`。该文件的 SHA-256 为 `D60155B160AB19CB727BDF4FD47F592CA1BF59E2FF18A86B2523CC299AF3856B`，与 [SRAM 改名与复位回归记录](docs/verify_memory_rename_summary.md) 一致。

指令 SRAM 直接接收 `NPC[11:2]`，在更新 PC 的边沿同步发起下一条指令的读取。数据 SRAM 在有效 load/store 到达 EX 时使用 `ExAddr` 发起访问，MEM/WB 捕获结果。该版同时包含旁路前递、load-use 停顿、ID 级重定向、单入口 BTB 和 ControlUnit 内的两级复位同步器。功能基线为工程实现的 RV32I 子集。

## 运行验证

将 Icarus Verilog（`iverilog`、`vvp`）和 Python 3 放入 PATH，在仓库根目录执行。

```powershell
powershell -ExecutionPolicy Bypass -File .\tb\run_tests.ps1
python -m unittest discover -s tools/tiny_lang_compiler/tests -v
```

CPU 回归包含 11 项定向测试、`hex/code.hex` 程序、两项复位专项测试和 50 组随机差分（种子 3001–3050）。输出位于 `.build/`。随机差分使用仓库的退休指令记分板。历史 NEMU/Verilator、Spike 和轻量差分脚本连同各自的 RTL、测试输入保存在 `archive/comp-ini` 的 `riscv_comp/` 下。

## 工程来源

五个带 Git 的早期工作区共有 `a3b0566`，各目录后续改动大多未提交。下表依据 RTL 的控制路径、存储器接口和同目录设计计划归类。对无 Git 的目录，标签记录导入时看到的源码快照。

| 原目录 | 阶段或用途 | Git 标签 |
| --- | --- | --- |
| `riscv_comp` | 早期五级流水线，包含独立级间寄存器、冒险检测和前递模块，另有嵌套模板 | `archive/comp` |
| `riscv_comp - 副本 - 副本` | 多周期 FSM 及同步 SRAM 适配 | `archive/comp-copy-copy` |
| `riscv_comp_pipline` | 五级流水线，包含前递、停顿和冲刷 | `archive/comp-pipeline` |
| `riscv_comp_pipline_bp` | 五级流水线加静态分支预测 | `archive/comp-pipeline-bp` |
| `riscv_comp - 副本` | 静态预测流水线，包含后续 `work_riscv_comp_ini` 工作副本 | `archive/comp-copy` |
| `riscv_comp_mul` | 4 月 28 日的另一套五级流水线改造，流水状态分布在原有模块内 | `archive/comp-mul` |
| `riscv_comp_ini` | 4 月 24 日工作计划指向上述工作副本，后有静态预测、同步 SRAM、编译器与差分验证 | `archive/comp-ini` |
| `riscv_final` | 报告阶段的单文件版本进入 `main`，旧拆分 RTL、其他变体和历史验证脚本由标签归档 | `archive/final-alternates`、`archive/final-original-head` |

标签中的快照保留所发现的源码和配置。早期与最终工程已有的 Git 提交也已导入。查看快照或导出旧版时可使用以下命令。

```powershell
git tag --list "archive/*"
git show archive/comp-pipeline-bp:rtl/riscv.v
git archive --format=zip -o comp-ini-snapshot.zip archive/comp-ini
```

## 报告与历史流程

- [设计报告](docs/CICC1002874+叩持+设计报告_DC综合完善版_第一十章补充版.docx)、指标汇总和回归记录位于 `docs/`。配图位于 `report_assets/`。
- DC、Innovus 和 Yosys/断言测试脚本与原有 RTL 参考版本同存于 `archive/final-alternates`。历史 DC 端点仍引用 `U_IM/U_IM_SRAM` 等层次名，主分支实例名为 `U_IM/memory` 与 `U_DM/memory`。复跑原综合前需核对服务器输入文件、工艺库和端点约束。
- 盘上 AX7020 工程为 40×30 图块的早期板级版本，归档于 `archive/fpga-scaffold`。该工程的生成器依赖当时的 CPU 接口。报告中更晚的 FPGA 实现指标保留在历史文档。
