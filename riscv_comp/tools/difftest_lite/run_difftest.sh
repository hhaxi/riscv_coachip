#!/usr/bin/env bash
set -euo pipefail

PROGRAM="${1:-hex/code.hex}"
TRACE="${2:-tools/difftest_lite/commit.trace}"
CYCLES="${3:-300}"
PYTHON="${PYTHON:-python3}"

mkdir -p sim

iverilog -g2012 -I rtl -I rtl/includes \
  -o sim/difftest_lite.vvp \
  tools/difftest_lite/riscv_difftest_trace.v \
  rtl/alu.v \
  rtl/ControlUnit.v \
  rtl/DM.v \
  rtl/EXT.v \
  rtl/Flopr.v \
  rtl/IM.v \
  rtl/IR.v \
  rtl/MUX_2to1_A.v \
  rtl/MUX_3to1_B.v \
  rtl/MUX_3to1.v \
  rtl/MUX_3to1_LMD.v \
  rtl/NPC.v \
  rtl/PC.v \
  rtl/RF.v \
  rtl/riscv.v

vvp sim/difftest_lite.vvp "+PROGRAM=${PROGRAM}" "+TRACE=${TRACE}" "+CYCLES=${CYCLES}"
"${PYTHON}" tools/difftest_lite/trace_compare.py --program "${PROGRAM}" --trace "${TRACE}"

