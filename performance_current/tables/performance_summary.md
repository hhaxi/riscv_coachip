# 当前 RTL 五组性能程序结果

被测 RTL：`E:\riscv_final\riscv.v`  
SHA-256：`19C304F3E4040BFF264C67FE97B9BC872A67B5E4D036F2BB0E06BCA66E90C3D1`

统计口径：处理器内部同步复位释放后开始计数，终止指令不计入退休数；普通指令在 MEM/WB 级计数，分支指令在 ID 级实际接收并完成方向判定时计数。该口径覆盖当前 RTL 中在 ID 级完成、可能不形成独立 MEM/WB 事件的分支。CPI = cycles / retired。多周期数据保持原基线不变。

## 性能汇总

| 程序 | 状态一致 | 动态退休 | 当前 RTL 周期 | 当前 RTL CPI | 多周期周期 | 多周期 CPI | 周期加速比 | 周期减少 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| code_hex | 是 | 567 | 575 | 1.014 | 2089 | 3.684 | 3.633 | 72.5% |
| sum_1_to_10 | 是 | 45 | 62 | 1.378 | 162 | 3.600 | 2.613 | 61.7% |
| memory_dependency | 是 | 8 | 16 | 2.000 | 37 | 4.625 | 2.312 | 56.8% |
| branch_select_countdown | 是 | 60 | 86 | 1.433 | 206 | 3.433 | 2.395 | 58.3% |
| bitwise_shift_mix | 是 | 9 | 15 | 1.667 | 39 | 4.333 | 2.600 | 61.5% |

## 动态指令类别

| 程序 | 动态退休 | ALU/I | load | store | branch | jump |
|---|---:|---:|---:|---:|---:|---:|
| code_hex | 567 | 380 | 2 | 4 | 180 | 1 |
| sum_1_to_10 | 45 | 23 | 0 | 1 | 11 | 10 |
| memory_dependency | 8 | 3 | 2 | 3 | 0 | 0 |
| branch_select_countdown | 60 | 22 | 0 | 1 | 19 | 18 |
| bitwise_shift_mix | 9 | 8 | 0 | 1 | 0 | 0 |

## 结果一致性依据

| 程序 | RF hash | DM hash |
|---|---|---|
| code_hex | `ea60604d` | `a468adb7` |
| sum_1_to_10 | `16af6cd8` | `24b4ace0` |
| memory_dependency | `076f6cd8` | `a468ac39` |
| branch_select_countdown | `17af6cd8` | `2568ace0` |
| bitwise_shift_mix | `2baf6cda` | `2468afe0` |

五组 RF/DM 哈希均与原性能比较中的参考结果一致。仿真测试平台为 `performance_current/tb/perf_current_tb.v`。
