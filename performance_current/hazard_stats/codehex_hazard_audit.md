# code_hex 数据冒险复核

## 结论

`code_hex` 的数据相关停顿为 0 周期，结论不是由采样边沿或分支过滤造成的漏计。

## 静态序列核对

程序中有两条 `lw`：

| PC | 指令 | 后续指令 | 是否形成 load-use |
|---:|---|---|---|
| 80 | `lw x5, -8(x1)` | `sll x5, x2, x4` | 否；后续指令读取 `x2/x4`，并不读取 `x5` |
| 128 | `lw x28, 4(x29)` | 程序终止 | 否；没有后续消费者 |

`sll x5, x2, x4` 虽然与 `lw` 写入同一个目的寄存器，但这是后续写覆盖，不是 RAW 的 load-use 依赖。循环中的 `bne x3, x5` 使用的是 `sll` 产生的 `x5`，不是前一条 `lw` 的结果。

## 动态追踪

- 动态 BNE：180 次；
- 动态 JAL：1 次；
- 动态 JALR：0 次；
- `load_use_stall`：0；
- `branch_data_stall`：0；
- `exmem_load_use_stall`：0；
- `stall`：0；
- `PipeRedirect`：2 次。

关键周期示例：

- cycle 24：`lw` 位于 ID/EX，IF/ID 已经是 `sll x5,x2,x4`，三个冒险检测信号均为 0；
- cycle 27：`bne` 位于 IF/ID，`sll` 已进入 MEM/WB，NPC 通过 MEM/WB 前递得到 `x5`，三个冒险检测信号仍为 0。

## 独立采样复核

主统计器按上升沿采样，另一个监视器按下降沿采样，结果如下：

```text
cycles=575
stall=0
load_use=0
branch_data=0
exmem_load_branch=0
pcwrite_mismatch=0
```

根目录单文件 RTL 与 `rtl/` 拆分 RTL 的下降沿结果一致。`PipeRedirect` 属于控制流重定向/冲刷，不应计入数据相关停顿；因此“2 次重定向、0 次数据停顿”可以同时成立。

