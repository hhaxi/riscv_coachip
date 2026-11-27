param(
    [string]$Program = "hex/code.hex",
    [string]$Trace = "tools/difftest_lite/commit.trace",
    [int]$Cycles = 300
)

$ErrorActionPreference = "Stop"

New-Item -ItemType Directory -Force sim | Out-Null

$rtl = @(
    "rtl/alu.v",
    "rtl/ControlUnit.v",
    "rtl/DM.v",
    "rtl/EXT.v",
    "rtl/Flopr.v",
    "rtl/IM.v",
    "rtl/IR.v",
    "rtl/MUX_2to1_A.v",
    "rtl/MUX_3to1_B.v",
    "rtl/MUX_3to1.v",
    "rtl/MUX_3to1_LMD.v",
    "rtl/NPC.v",
    "rtl/PC.v",
    "rtl/RF.v",
    "rtl/riscv.v"
)

iverilog -g2012 -I rtl -I rtl/includes -o sim/difftest_lite.vvp tools/difftest_lite/riscv_difftest_trace.v $rtl
vvp sim/difftest_lite.vvp "+PROGRAM=$Program" "+TRACE=$Trace" "+CYCLES=$Cycles"
python tools/difftest_lite/trace_compare.py --program $Program --trace $Trace

