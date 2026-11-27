# RISC-V CPU 项目指标总表

更新时间：2026-07-23  
当前 CPU RTL：`E:\riscv_final\riscv.v`  
当前 RTL SHA-256：`04A97406A6BD507ABF0DB3571C5017B88ECD991559FBDA87A98D51278FAA73A0`  
FPGA 工程导入 RTL SHA-256：`04A97406A6BD507ABF0DB3571C5017B88ECD991559FBDA87A98D51278FAA73A0`

## 1. 数据等级

| 标记 | 含义 | 使用建议 |
|---|---|---|
| A：当前 RTL 实测 | 使用上述 SHA-256 对应 RTL 在本机重新编译、仿真得到 | 可直接用于报告和答辩 |
| B：当前 FPGA 实现 | 来自最终 FPGA 工程的 Vivado 2022.2 路由后报告 | 可用于 FPGA 原型章节 |
| C：阶段性分析 | 来自 SpyGlass 或阶段性设计报告，未对最终 RTL 重跑 | 可说明方法和阶段结果，必须注明口径 |
| D：目标或约束 | 赛题目标或脚本配置，不是实现结果 | 只能写“目标/约束为” |
| E：旧值或暂缺 | 无当前原始报告支撑，或最终流程尚未完成 | 不应作为最终结论 |

## 2. 一页核心指标

| 类别 | 指标 | 结果 | 等级 |
|---|---|---:|---|
| 架构 | 指令集 | RV32I 子集，共 16 条指令 | A |
| 架构 | 流水线 | 单发射五级流水线 IF/ID/EX/MEM/WB | A |
| 五组性能程序 | 动态退休指令 | 689 条 | A |
| 五组性能程序 | 流水线总周期 | 754 周期 | A |
| 五组性能程序 | 动态加权 CPI | **1.0943** | A |
| 五组性能程序 | 动态加权 IPC | **0.9138** | A |
| 多周期基线 | 动态加权 CPI | 3.6763 | 沿用基线 |
| 性能提升 | 按总周期计算加速比 | **3.3594×** | A + 基线 |
| 性能提升 | 总周期减少率 | **70.23%** | A + 基线 |
| 分支预测 | 210 次 BEQ/BNE 的方向准确率 | **98.095%** | A |
| 冒险压力测试 | 前端实际保持 | 14 周期 | A |
| 冒险压力测试 | 非跳转重定向/冲刷 | 6 次 | A |
| 冒险压力测试 | JAL/JALR 重定向 | 5 次 | A |
| 随机差分 | 随机种子通过率 | **20/20，100%** | A |
| FPGA | LUT / Register | 5008 / 7482 | B |
| FPGA | BRAM Tile / DSP | 31 / 0 | B |
| FPGA | 建立时间 WNS/TNS | +5.925 ns / 0 | B |
| FPGA | 保持时间 WHS/THS | +0.085 ns / 0 | B |
| FPGA | DRC | 0 Error / 22 Warning | B |
| FPGA | Bitstream | 已生成，4,045,668 Byte | B |
| ASIC | 最终频率、面积、功耗、PPA | **待最终 DC/后端报告** | E |

## 3. 五组程序性能

统计公式：

- `CPI = cycles / retired`
- `IPC = retired / cycles`
- `加速比 = 多周期周期 / 流水线周期`
- `周期减少率 = 1 - 流水线周期 / 多周期周期`

| 程序 | 动态退休 | 流水线周期 | 流水线 CPI | 流水线 IPC | 多周期周期 | 多周期 CPI | 加速比 | 周期减少 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| code_hex | 567 | 575 | 1.014 | 0.986 | 2089 | 3.684 | 3.633× | 72.5% |
| sum_1_to_10 | 45 | 62 | 1.378 | 0.726 | 162 | 3.600 | 2.613× | 61.7% |
| memory_dependency | 8 | 16 | 2.000 | 0.500 | 37 | 4.625 | 2.312× | 56.8% |
| branch_select_countdown | 60 | 86 | 1.433 | 0.698 | 206 | 3.433 | 2.395× | 58.3% |
| bitwise_shift_mix | 9 | 15 | 1.667 | 0.600 | 39 | 4.333 | 2.600× | 61.5% |
| **动态加权合计** | **689** | **754** | **1.0943** | **0.9138** | **2533** | **3.6763** | **3.3594×** | **70.23%** |

补充口径：

- 五个程序 CPI 的等权算术平均为 1.4984；它与按 689 条动态指令加权得到的 1.0943 不是同一指标。
- 五个程序加速比的等权算术平均为 2.7108×；按总周期得到的总体加速比为 3.3594×。
- 答辩主表推荐使用“动态加权 CPI=1.094、总体加速比=3.359×”，同时明确总样本为 689 条动态指令。

### 3.1 动态指令构成

| 类型 | 动态条数 | 占比 |
|---|---:|---:|
| ALU/立即数 | 436 | 63.280% |
| load | 4 | 0.581% |
| store | 10 | 1.451% |
| branch | 210 | 30.479% |
| jump | 29 | 4.209% |
| **合计** | **689** | **100%** |

条件分支与跳转合计 239 条，占动态指令的 34.688%。因此，本组负载对控制流性能较敏感。

### 3.2 架构状态一致性

| 程序 | RF hash | DM hash | 结果 |
|---|---|---|---|
| code_hex | `ea60604d` | `a468adb7` | 一致 |
| sum_1_to_10 | `16af6cd8` | `24b4ace0` | 一致 |
| memory_dependency | `076f6cd8` | `a468ac39` | 一致 |
| branch_select_countdown | `17af6cd8` | `2568ace0` | 一致 |
| bitwise_shift_mix | `2baf6cda` | `2468afe0` | 一致 |

五组程序已经针对当前 RTL 重新编译复跑，周期数、指令分类及 RF/DM 哈希均与归档表一致。

## 4. 停顿、重定向与冲刷

当前 RTL 的定向冒险压力程序包含 119 个静态指令字，运行 138 周期并通过最终寄存器与存储器检查。

| 动态事件 | 数量 | 说明 |
|---|---:|---|
| 前端保持 `stall_hold_count` | 14 周期 | PC、IF/ID 保持，ID/EX 注入气泡 |
| ID/EX load-use 条件 | 7 周期 | 最近一级 load 相关 |
| EX/MEM load 相关条件 | 2 周期 | 与其他停顿条件可能重合 |
| 控制流数据相关停顿 | 7 周期 | branch/jalr 操作数未就绪 |
| 非 jump 重定向并冲刷 | 6 次 | 条件分支恢复等 |
| jump 重定向 | 5 次 | JAL/JALR 控制流改变 |

三个停顿子计数不是互斥分类，不能相加得到总停顿；总前端保持应使用 14 周期。重定向次数也不能直接等同于“损失周期”，因为恢复级别和被清除的有效载荷数量不同。

## 5. 分支预测汇总

当前测试只统计 ID 级操作数已经就绪并完成方向判断的 BEQ/BNE，不包含 JAL/JALR；`BranchStall` 保持期间不会重复计数。

| 动态条件分支 | 正确 | 误预测 | 准确率 | 误预测率 | 后向分支准确率 | 前向分支准确率 |
|---:|---:|---:|---:|---:|---:|---:|
| 210 | 206 | 4 | **98.095%** | 1.905% | 98.889% | 93.333% |

该结果是按动态分支次数加权的工作负载结果，`code_hex` 占 180/210 次分支。答辩时不应将其表述为通用基准上的平均预测率。

## 6. 验证覆盖指标

| 验证层级 | 指标 | 结果 | 等级 |
|---|---|---|---|
| 五组性能回归 | 程序通过 | 5/5 | A |
| 状态一致性 | RF/DM 哈希一致 | 5/5 | A |
| 定向冒险测试 | 119 指令字压力程序 | PASS | A |
| 约束随机差分 | 种子数/生成块数 | 20 个种子，80 块/种子 | A |
| 约束随机差分 | 总动态退休/总周期 | 4494 / 6160 | A |
| 约束随机差分 | 通过率 | 20/20，0 failure | A |
| 约束随机差分 | 加权 CPI | 1.3707 | A，仅作回归负载描述 |
| NEMU Difftest | 报告中的定向程序 | 6/6 PASS | 历史证据，未对当前 RTL 重跑 |
| FPGA DM/MMIO | 定向检查 | 42 项 PASS | B |
| FPGA 冷启动 | 无后门初始化 | 17518 周期 PASS | B |
| FPGA 端到端 | CPU→MMIO→CDC→渲染 | PASS | B |
| FPGA 视频/CDC | 渲染、时序与单次事件传输 | PASS | B |

随机差分的 CPI 反映随机回归程序自身的控制流与相关密度，不应与五组性能程序的 CPI 混用。

FPGA 仿真结果目前属于“报告级 PASS 证据”：工程内存在对应 testbench 和 VVP 产物，但没有找到覆盖全部项目的独立运行日志、波形归档或覆盖率数据库。

## 7. FPGA 最终工程指标

数据源为：

- `E:\fpga_codes\fpga_ax7020_pl_final\fpga_ax7020_pl\build\reports\utilization.rpt`
- `E:\fpga_codes\fpga_ax7020_pl_final\fpga_ax7020_pl\build\reports\timing_summary.rpt`
- `E:\fpga_codes\fpga_ax7020_pl_final\fpga_ax7020_pl\build\reports\drc.rpt`

实现环境：Vivado 2022.2，器件 `xc7z020clg400-2`，设计状态为 Fully Routed。

### 7.1 时钟与时序

| 时钟域 | 频率 | 周期 |
|---|---:|---:|
| CPU / sys_clk | 50 MHz | 20 ns |
| pixel_clk | 25 MHz | 40 ns |
| TMDS 串行域 | 125 MHz | 8 ns |

| 指标 | 结果 |
|---|---:|
| WNS | +5.925 ns |
| TNS | 0 ns |
| Setup failing endpoints | 0 / 23956 |
| WHS | +0.085 ns |
| THS | 0 ns |
| Hold failing endpoints | 0 / 23956 |
| WPWS | +6.408 ns |
| TPWS | 0 ns |

Vivado 报告判定全部用户时序约束满足。与此同时，`check_timing` 仍提示 4 个输入端口没有 input delay、8 个输出端口没有 output delay；因此适合表述为“当前用户约束全部满足”，不宜表述为“所有板级 I/O 时序已经完整 signoff”。

### 7.2 资源利用率

| 资源 | 已用 | 总量 | 利用率 |
|---|---:|---:|---:|
| Slice LUT | 5008 | 53200 | 9.41% |
| LUT as Logic | 4964 | 53200 | 9.33% |
| LUT as Memory | 44 | — | — |
| Slice Register | 7482 | 106400 | 7.03% |
| Slice | 2854 | 13300 | 21.46% |
| Block RAM Tile | 31 | 140 | 22.14% |
| RAMB18 等效数量 | 62 | — | — |
| DSP | 0 | 220 | 0% |
| Bonded IOB | 18 | 125 | 14.40% |
| BUFGCTRL | 4 | 32 | 12.50% |
| MMCM | 1 | 4 | 25.00% |

综合后与布线后资源对比：

| 资源 | 综合后 | 布线后 | 变化 |
|---|---:|---:|---:|
| Slice LUT | 5393 | 5008 | -385（-7.14%） |
| LUT as Logic | 5345 | 4964 | -381 |
| LUT as Memory | 48 | 44 | -4 |
| Slice Register | 7514 | 7482 | -32 |
| BRAM Tile | 31 | 31 | 不变 |

### 7.3 实现完整性

| 指标 | 结果 |
|---|---|
| DRC Error | 0 |
| DRC Warning | 22 |
| RAMB18 异步控制 Warning | 20 |
| 规则数量提示 Warning | 1 |
| 纯 PL 未实例化 PS7 Warning | 1 |
| Bitstream | 已生成，4,045,668 Byte |
| JTAG | 设计报告称已下载；现存日志不足以独立复核 |

FPGA 系统采用 53×30 图块网格、12×16 逻辑像素单元，输出 640×480 视频；贪吃蛇程序用于验证 CPU、MMIO、跨时钟域传输、图块存储与视频渲染的完整软硬件链路。

20 条 `REQP-1840` 涉及 RAMB18 异步控制检查。它们不影响“DRC 0 Error”这一事实，但报告说明异步控制可能带来 RAM 内容风险，且默认 STA 不覆盖该问题，因此答辩时不应简单归为“完全可忽略”。

## 8. ASIC、静态检查与 PPA 状态

### 8.1 目标与综合约束

| 指标 | 当前配置 | 等级 |
|---|---:|---|
| 赛题频率目标 | 200 MHz | D |
| DC 脚本时钟周期 | 4.8 ns（208.33 MHz） | D |
| 时钟不确定度 | 0.30 ns | D |
| 输入/输出延迟 | 0.50 ns / 0.50 ns | D |
| 输出负载 | 0.05（库单位） | D |
| 工艺/标准单元库 | TSMC 65 nm `tcbn65lpwcz0d9` | D |
| SRAM corner | `ss1p08v125c` | D |
| SRAM 读出延迟参考 | 约 3.3 ns | C |

4.8 ns 是综合脚本的约束目标，不等于当前 RTL 已达到 208.33 MHz。

### 8.2 阶段性 SpyGlass 结果

| 指标 | 阶段结果 | 说明 |
|---|---:|---|
| 分析 RTL 文件 | 14 | 阶段性报告 |
| lint Error | 0 | 阶段性报告 |
| lint Warning | 45 | 需对最终 RTL 重跑 |
| 带 enable 寄存器 | 2078 / 2078 | power_audit 结构识别 |
| enable 覆盖率 | 100% | 不等于已经插入物理 ICG |
| 对照 enable 覆盖率 | 51.1% | 阶段报告中的对照口径 |
| 覆盖率提升 | 48.9 个百分点 | 不是功耗降低百分比 |

### 8.3 旧 PPT 中的 PPA 数字

以下数值没有在当前工作区找到匹配的原始 DC 报告，而且不是当前 RTL 的最终综合结果，只能作为历史参考：

| 指标 | 多周期 | 流水线 | 相对变化 | 等级 |
|---|---:|---:|---:|---|
| 综合面积值 | 214763 | 220720 | +2.774% | E |
| 综合估算功耗 | 11.0256 mW | 11.4511 mW | +3.859% | E |

在最终 DC 结果完成前，不应据此计算或宣称最终 `Performance/Area`、`Performance/Watt` 或能耗/指令。

### 8.4 当前暂缺的最终指标

- 当前 RTL 的 DC 最差建立/保持裕量、关键路径和实际可达频率；
- 当前 RTL 的总组合面积、时序单元面积、宏单元面积及总面积；
- 当前 RTL 基于统一活动率或 SAIF/VCD 的动态功耗、漏电功耗与总功耗；
- 当前 RTL 的 Performance/Area、Performance/Watt、能量/指令；
- Formality 等价检查结果；
- ASIC 门级后仿与 SDF 回标结果；
- ASIC Innovus 布局布线后的 core area、利用率、拥塞、CTS、DRC、功耗和 signoff 时序。
- 当前 FPGA 的 `report_power` 结果及基于活动率的 FPGA 功耗。

现有 Innovus 脚本中的 60% core utilization 是规划参数，不是已经实现的布局利用率。现有 Yosys formal 脚本是深度 30 的有界断言检查，但没有保存 PASS 日志，也不能替代 Formality 等价检查。

## 9. 不应继续引用的混杂指标

- “平均 CPI=1.328”：无法由当前五组数据的动态加权或等权口径得到。
- “平均加速比=2.774×”：当前五组程序等权平均为 2.7108×，总周期口径为 3.3594×。
- 旧 PPT 中 `Performance/Area=2.754×/2.366×`、`Performance/Power≥2.418×`：缺少同版本原始 PPA 报告，暂不引用。
- “ASIC 已达到 200 MHz”：目前 200 MHz 是赛题目标；必须等当前 RTL 的最终 DC/后端时序报告后再写成实现结果。
- README 中 LUT=5146、Register=7514，以及中间日志中的 WNS=6.363/6.353 ns：均不是最新路由后口径；最新值分别为 5008、7482 和 5.925 ns。

## 10. 可复现方法

### 10.1 核对 RTL 版本

```powershell
Get-FileHash -Algorithm SHA256 E:\riscv_final\riscv.v
Get-FileHash -Algorithm SHA256 E:\fpga_codes\fpga_ax7020_pl_final\fpga_ax7020_pl\rtl\upstream\riscv.v
```

两个哈希都应为：

```text
04A97406A6BD507ABF0DB3571C5017B88ECD991559FBDA87A98D51278FAA73A0
```

### 10.2 五组 CPI/IPC 复跑

```powershell
$out = Join-Path $env:TEMP 'riscv_perf_current.vvp'
iverilog -g2012 -s perf_current_tb -o $out `
  E:\riscv_final\performance_current\tb\perf_current_tb.v `
  E:\riscv_final\riscv.v `
  E:\riscv_final\riscv_splited\TS1N65LPLL2048X64M8.v

$base = 'E:\riscv_comp_ini\riscv_comp\artifacts\perf_compare\programs'
$tests = @(
  @('code_hex', 32, 0),
  @('sum_1_to_10', 8, 1),
  @('memory_dependency', 8, 1),
  @('branch_select_countdown', 12, 1),
  @('bitwise_shift_mix', 9, 1)
)
foreach ($t in $tests) {
  vvp $out "+PROGRAM=$base\$($t[0]).hex" "+STOP_WORD=$($t[1])" "+HAS_HALT=$($t[2])" +MAX_CYCLES=200000
}
```

### 10.3 冒险事件复跑

```powershell
$out = Join-Path $env:TEMP 'riscv_hazard_current.vvp'
iverilog -g2012 -I E:\riscv_final\stress_test -s tb_riscv_hazard -o $out `
  E:\riscv_final\stress_test\hazard_test\tb_riscv_hazard.v `
  E:\riscv_final\riscv.v
vvp $out `
  +HEX=E:\riscv_final\stress_test\hazard_test\hazard_code.hex `
  "+RESULT=$(Join-Path $env:TEMP 'riscv_hazard_result.txt')" `
  "+LOG=$(Join-Path $env:TEMP 'riscv_hazard.log')"
```

### 10.4 随机差分复跑

```powershell
python E:\riscv_final\tb\run_randdiff.py `
  --seed 1 --count 20 --blocks 80 `
  --max-cycles 200000 `
  --out-dir E:\riscv_final\verify_randdiff_reproduce
```

### 10.5 FPGA 报告复核

直接查看最终路由后报告中的 `Design State`、资源表、`Design Timing Summary` 和 `REPORT SUMMARY`：

```text
E:\fpga_codes\fpga_ax7020_pl_final\fpga_ax7020_pl\build\reports\utilization.rpt
E:\fpga_codes\fpga_ax7020_pl_final\fpga_ax7020_pl\build\reports\timing_summary.rpt
E:\fpga_codes\fpga_ax7020_pl_final\fpga_ax7020_pl\build\reports\drc.rpt
```

## 11. 最终答辩口径

推荐主表述：

> 本设计实现了支持16条RV32I子集指令的单发射五级流水线处理器。在五组程序、689条动态指令上，当前RTL的动态加权CPI为1.094、IPC为0.914；与多周期基线相比，总执行周期由2533降至754，按总周期计算获得3.359倍加速，周期减少70.23%。单表项BTB在本组210次动态条件分支上取得98.10%的方向预测准确率。当前RTL通过20个随机种子、4494条动态提交的差分回归，并在AX7020上完成CPU、MMIO、CDC和HDMI贪吃蛇系统验证。FPGA路由后LUT和寄存器利用率分别为9.41%和7.03%，三个时钟域均满足当前用户约束，DRC为0 Error。

PPA 被追问时的严谨表述：

> 当前脚本按TSMC 65 nm工艺和4.8 ns周期进行最终综合约束，最终ASIC面积、功耗和时序数据仍以正在完成的DC及后端报告为准。现阶段不将旧PPT中的面积、功耗估计与当前RTL性能数据混合计算。
