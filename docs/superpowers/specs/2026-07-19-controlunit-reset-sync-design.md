# ControlUnit 内嵌复位同步器设计

## 目标

顶层 `riscv` 不包含任何时序逻辑。现有两级“异步置位、同步释放”复位同步逻辑移动到 `ControlUnit` 内部，同时保留所有现有端口。

## 结构

- 顶层删除 `rst_sr` 寄存器及其 `always` 块，保留 `rst_sync` 连线。
- 顶层继续把外部 `rst` 接入 `ControlUnit.rst`。
- `ControlUnit` 保留全部现有端口并新增 `rst_sync` 输出。
- `ControlUnit` 内部新增两位 `rst_sr`：外部 `rst` 异步置位为 `2'b11`，撤销后每个时钟沿右移零，`rst_sync` 取高位。
- `ControlUnit` 自身原有的复位时序状态改用 `rst_sync`，其余子模块继续使用顶层分发的 `rst_sync`。

## 保持不变的行为

- `rst` 拉高时，`rst_sync` 不等待时钟立即拉高。
- `rst` 拉低后，第一个上升沿后仍保持复位，第二个上升沿后释放。
- CPU所有现有外部端口不变。
- `ControlUnit` 的所有现有端口均保留；只新增一个输出端口。

## 验证

- 结构测试检查顶层 `riscv` 中不存在 `always`，且同步逻辑位于 `ControlUnit`。
- 独立testbench检查异步置位和两拍同步释放。
- 编译当前RTL并运行现有结构测试和随机差分回归。
