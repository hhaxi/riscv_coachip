# FPGA 系统结构图更新设计

## 目标

仅更新 FPGA 系统结构图，使其准确呈现 AX7020 工程在 CPU 核心之外新增的板级、MMIO、跨时钟域和 HDMI 显示功能。CPU 保持为抽象黑盒，不展开或比较新旧 CPU 内部结构；不修改 FPGA RTL，不运行仿真、综合或实现。

## 交付物

- 一页 16:9 可编辑 PowerPoint。
- 沿用集创赛模板、科研风格配色和原生 PowerPoint 图形。
- 输出文件与原 FPGA 框图文件分开保存，避免覆盖旧版本。

## 版式

页面采用横向系统数据流，主体分为三个区域：

1. CPU 时钟域（`sys_clk = 50 MHz`）
2. 跨时钟域桥接
3. 视频输出区域；区域内再明确区分 25 MHz 像素子域与 125 MHz 串行子域，TMDS 串行器跨越两者边界

页面顶部单独放置板级时钟、上电复位、按键同步和 MMCM；底部以一条闭环语句总结 FPGA 验证路径。

## 模块与边界

### 板级与时钟复位

- AX7020 输入：`sys_clk`、`key_n`
- AX7020 输出：`led_n`、HDMI TMDS、`hdmi_oen=0`（低有效，开启 HDMI 输出）
- 16 周期上电复位移位寄存器
- 按键双触发器同步
- `video_clock_gen` 内部使用 MMCM
- 复位仅在 POR 完成且 MMCM locked 后释放

### CPU 时钟域

- RISC-V CPU：单一抽象模块，仅标注五级流水线和 RV32I
- IM / 程序存储：贪吃蛇程序
- DM + MMIO 地址译码
- MMIO 外设：
  - KEY 输入
  - LED 输出
  - Timer 计数器
  - LFSR 随机数
  - Tile 地址、数据、状态寄存器
  - Tile pending/busy 控制
  - Score 计分寄存器

### 跨时钟域

- 主通路：`tile_write_cdc`
- 显示请求通过 toggle 请求/应答握手跨域
- 地址和值在 CPU 域保持，像素域产生单周期写使能
- `tile_write_cdc.cpu_busy` 表示请求尚未收到像素域应答
- CPU/MMIO 侧另设一深度 `tile_write_pending` 缓冲；MMIO status 为 `cdc_busy || pending`
- status 供软件轮询，避免覆盖尚未处理的 pending 请求；该机制不直接停顿 CPU 流水线
- Score 使用 `digit_renderer` 内部两级采样进入像素域
- 方块属性通路作为次要兼容支路，以灰色虚线表示；先两级采样，再由 HDMI 子系统在帧首锁存

### 视频输出区域

- 25 MHz 像素子域：640×480 视频时序发生器
- 25 MHz 像素子域：Tile RAM + `tile_renderer`
- 25 MHz 像素子域：`digit_renderer`，对 Score 两级采样后渲染计分数字
- 25 MHz 像素子域：`square_renderer`，兼容/调试覆盖层，视觉上降级
- 25 MHz 像素子域：RGB 合成优先级为数字计分 > 方块覆盖 > Tile 图层
- 25 MHz 像素子域：TMDS 编码器 ×3
- 跨 25/125 MHz 边界：TMDS 串行器 ×4，同时使用 `pixel_clk/CLKDIV` 和 `tmds_clk/CLK`
- HDMI 差分输出

## 数据流

主验证路径：

`KEY → 双触发器同步 → CPU/MMIO → Tile写请求 → tile_write_cdc → Tile RAM/渲染 → RGB合成 → TMDS → HDMI`

辅助路径：

- `Timer/LFSR → CPU 软件`，提供移动节拍和食物位置随机性。
- `Score寄存器 → 2FF采样 → digit_renderer → RGB合成`，显示得分。
- `MMIO LED → 低有效反相 → 板载LED`，用于快速状态观察。
- `square x/y/rgb → 2FF采样 → 帧首锁存 → square_renderer`，作为兼容/调试覆盖层。

## 视觉规则

- 连接线先于模块绘制，统一采用横平竖直的折线。
- 主数据通路使用蓝绿色实线；CDC 握手使用紫色；复位和状态反馈使用虚线。
- 兼容方块覆盖通路使用低饱和灰色虚线，不与贪吃蛇主显示链路争夺视觉焦点。
- 文字不得覆盖连线；主体文字不低于 12 pt，模块标题优先保持 14–18 pt。
- 页面只展示与 FPGA 系统扩展相关的结构，不显示 CPU 内部流水级和冒险逻辑。

## 验收标准

- PPT 仅包含更新后的 FPGA 系统结构图页。
- 新增 Timer、LFSR、Tile pending/busy、Score 和 digit renderer。
- 正确表现 CPU 域、CDC桥、25 MHz 像素子域、125 MHz 串行子域、MMCM 频率、复位释放条件和 tile CDC 握手。
- 正确区分 CDC busy、MMIO pending 和软件轮询状态，不将其描述为 CPU 流水线背压。
- CPU 仍为抽象黑盒。
- 所有新增内容均为可编辑的 PowerPoint 形状、文字和连接线。
- 无越界、挡字、异常换行或非预期重叠。
