#!/usr/bin/env bash
set -euo pipefail

ELF="${1:-}"
PROGRAM="${2:-hex/spike_compatible.hex}"
CYCLES="${3:-300}"
MAX_COMMITS="${4:-auto}"

RTL_TRACE="${RTL_TRACE:-tools/difftest_spike/rtl_commit.trace}"
SPIKE_LOG="${SPIKE_LOG:-tools/difftest_spike/spike_commit.log}"
SPIKE="${SPIKE:-spike}"
ISA="${ISA:-RV32I}"
PYTHON="${PYTHON:-python3}"
RTL_PC_BASE="${RTL_PC_BASE:-0x0}"
SPIKE_PC_BASE="${SPIKE_PC_BASE:-0x80000000}"
SPIKE_START_PC="${SPIKE_START_PC:-${SPIKE_PC_BASE}}"
SPIKE_MEM="${SPIKE_MEM:-${SPIKE_PC_BASE}:0x10000000}"
SPIKE_TIMEOUT="${SPIKE_TIMEOUT:-10s}"
PAD_WORDS="${PAD_WORDS:-4096}"

case "${SPIKE_MEM}" in
  0:*|0x0:*|0X0:*)
    echo "FAIL: Spike memory cannot start at 0 because Spike reserves low device addresses." >&2
    echo "Use: unset SPIKE_MEM; export SPIKE_PC_BASE=0x80000000" >&2
    exit 1
    ;;
esac

mkdir -p sim

iverilog -g2012 -I rtl -I rtl/includes \
  -o sim/difftest_spike.vvp \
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

vvp sim/difftest_spike.vvp "+PROGRAM=${PROGRAM}" "+TRACE=${RTL_TRACE}" "+CYCLES=${CYCLES}"

if [[ "${MAX_COMMITS}" == "auto" || "${MAX_COMMITS}" == "0" ]]; then
  MAX_COMMITS="$("${PYTHON}" tools/difftest_spike/spike_trace_compare.py \
    --rtl-trace "${RTL_TRACE}" --spike-log /dev/null --print-rtl-count)"
fi

if [[ -z "${ELF}" ]]; then
  ELF="tools/difftest_spike/program.elf"
  if [[ "${PAD_WORDS}" -lt "${MAX_COMMITS}" ]]; then
    PAD_WORDS="$((MAX_COMMITS + 64))"
  fi
  "${PYTHON}" tools/difftest_spike/hex_to_rv32elf.py "${PROGRAM}" "${ELF}" \
    --entry "${SPIKE_PC_BASE}" --vaddr "${SPIKE_PC_BASE}" --pad-words "${PAD_WORDS}"
fi

rm -f "${SPIKE_LOG}"
set +e
timeout "${SPIKE_TIMEOUT}" "${SPIKE}" "--isa=${ISA}" "-m${SPIKE_MEM}" \
  "--pc=${SPIKE_START_PC}" -l --log-commits "--log=${SPIKE_LOG}" "${ELF}"
SPIKE_STATUS=$?
set -e

if [[ ! -s "${SPIKE_LOG}" ]]; then
  echo "FAIL: Spike did not produce a commit log at ${SPIKE_LOG}" >&2
  exit 1
fi

COMPARE_ARGS=(
  tools/difftest_spike/spike_trace_compare.py
  --rtl-trace "${RTL_TRACE}"
  --spike-log "${SPIKE_LOG}"
  --max-commits "${MAX_COMMITS}"
  --rtl-pc-base "${RTL_PC_BASE}"
  --spike-pc-base "${SPIKE_PC_BASE}"
  --skip-spike-before-pc-base
)
if ! "${PYTHON}" "${COMPARE_ARGS[@]}"; then
  if [[ "${SPIKE_STATUS}" != "0" ]]; then
    echo "note: Spike exited with status ${SPIKE_STATUS}" >&2
  fi
  exit 1
fi

if [[ "${SPIKE_STATUS}" != "0" && "${SPIKE_STATUS}" != "124" ]]; then
  echo "note: Spike exited with status ${SPIKE_STATUS} after producing enough comparable commits" >&2
fi
