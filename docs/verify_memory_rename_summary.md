# SRAM 实例改名与 DM 复位使能移除回归报告

## 被测对象

- RTL：`E:\riscv_final\riscv.v`
- SHA-256：`D60155B160AB19CB727BDF4FD47F592CA1BF59E2FF18A86B2523CC299AF3856B`
- IM SRAM 层次：`U_IM.memory`
- DM SRAM 层次：`U_DM.memory`
- DM 写使能：`ExPipeValid && ExPipeEn && ExDMCtrl`

## 回归结果

| 检查 | 结果 | 说明 |
|---|---|---|
| Icarus Verilog 编译 | PASS | `-g2012 -Wall`，无 RTL 编译错误 |
| 定向流水线测试 | PASS | 11 项：ALU、IR、payload 保持、load-use、前递、store、branch、JAL、BTB 等 |
| code.hex 程序 | PASS | 正常到达完成指令 |
| 随机差分 | PASS | seed 3001–3050，共 50 组；每组 120 个随机块；0 失败 |
| 复位同步测试 | PASS | 异步置位、同步释放及再次异步置位均符合预期 |
| DM 复位误写专项 | PASS | store 写边沿前异步复位可撤销请求，存储器保持；释放后 store 正常恢复 |
| 五组性能程序 | PASS | 周期、退休数、指令分类、RF/DM 哈希均与原结果一致 |
| 分支统计复跑 | PASS | 210 次动态条件分支，206 次预测正确，结果未变化 |

## 五组程序复跑数据

| 程序 | 周期 | 退休指令 | CPI | RF Hash | DM Hash |
|---|---:|---:|---:|---|---|
| code_hex | 575 | 567 | 1.014 | `ea60604d` | `a468adb7` |
| sum_1_to_10 | 62 | 45 | 1.378 | `16af6cd8` | `24b4ace0` |
| memory_dependency | 16 | 8 | 2.000 | `076f6cd8` | `a468ac39` |
| branch_select_countdown | 86 | 60 | 1.433 | `17af6cd8` | `2568ace0` |
| bitwise_shift_mix | 15 | 9 | 1.667 | `2baf6cda` | `2468afe0` |

## 复位安全性的成立条件

去掉 DM `write_en` 中的 `!rst` 后，写入安全性依赖顶层协议：

1. `write_en` 必须同时满足 `ExPipeValid`、`ExPipeEn` 和 `ExDMCtrl`。
2. `ExPipeValid` 来自 ID/EX 的 valid 状态。
3. 同步复位 `rst_sync` 异步置位时，流水线 valid 会立即清零。
4. 因此复位有效期间 `write_en=0`，不会在 SRAM 时钟边沿产生写入。

这说明当前顶层连接下移除 `!rst` 不影响正确性；若未来单独复用 DM，仍需保证复位期间不会把 `ExPipeValid` 错误拉高。

## 集成注意项

1. `rtl/IM.v`、`rtl/DM.v` 仍保留旧实例名 `U_IM_SRAM/U_DM_SRAM`，且 `rtl/DM.v` 的写使能仍含 `!rst`，与当前提交单文件不同。
2. `dc_full_synthesis_constraints.tcl` 当前读取 `$PROJECT_DIR/rtl/riscv.v`，并在关键端点中引用 `U_IM/U_IM_SRAM/...`。若把当前单文件作为综合输入，需要同步为 `U_IM/memory/...`。
3. `run_dc_power_clock_gating_wlm128.tcl` 仍以 `U_IM/U_IM_SRAM` 和 `U_DM/U_DM_SRAM` 查询宏端口。
4. 主功能、性能和随机差分 testbench 已同步到新层次名；部分 formal、stress、FPGA 专用 testbench 仍引用旧层次名，应根据其实际使用的 CPU 版本分别处理。

## 结论

当前 `E:\riscv_final\riscv.v` 在本轮功能仿真、程序回归、随机差分和复位专项测试范围内未发现功能回归。SRAM 实例改名只影响层次引用；DM 去掉复位门控在现有 valid 协议下是安全的。
