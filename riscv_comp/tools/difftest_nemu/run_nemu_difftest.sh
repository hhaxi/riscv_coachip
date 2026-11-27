#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

NEMU_SO_ARG="${1:-}"
PROGRAM="${2:-hex/spike_compatible.hex}"
CYCLES="${3:-300}"
MAX_COMMITS="${4:-0}"

NEMU_SO="${NEMU_SO_ARG:-${NEMU_SO:-}}"
PAD_WORDS="${PAD_WORDS:-4096}"
RTL_PC_BASE="${RTL_PC_BASE:-0x0}"
REF_PC_BASE="${REF_PC_BASE:-0x80000000}"
OBJ_DIR="${OBJ_DIR:-sim/nemu_obj}"
BIN="${OBJ_DIR}/nemu_difftest"

if [[ -z "${NEMU_SO}" ]]; then
  echo "FAIL: NEMU shared object is required." >&2
  echo "Usage: NEMU_SO=/path/to/riscv32-nemu-interpreter-so bash tools/difftest_nemu/run_nemu_difftest.sh" >&2
  echo "   or: bash tools/difftest_nemu/run_nemu_difftest.sh /path/to/riscv32-nemu-interpreter-so" >&2
  exit 1
fi

if [[ ! -f "${NEMU_SO}" ]]; then
  echo "FAIL: NEMU shared object not found: ${NEMU_SO}" >&2
  exit 1
fi

mkdir -p "${OBJ_DIR}"

verilator -Wall -Wno-fatal --cc --exe --build \
  --top-module riscv \
  --public-flat-rw \
  --Mdir "${OBJ_DIR}" \
  -I"${ROOT_DIR}/rtl" -I"${ROOT_DIR}/rtl/includes" \
  -CFLAGS "-std=c++17 -O2 -I${ROOT_DIR}/tools/difftest_nemu" \
  -LDFLAGS "-ldl -lreadline -lhistory -lncurses" \
  -o nemu_difftest \
  "${ROOT_DIR}/tools/difftest_nemu/sim_main.cpp" \
  "${ROOT_DIR}/tools/difftest_nemu/nemu_ref.cpp" \
  "${ROOT_DIR}/rtl/alu.v" \
  "${ROOT_DIR}/rtl/ControlUnit.v" \
  "${ROOT_DIR}/rtl/DM.v" \
  "${ROOT_DIR}/rtl/EXT.v" \
  "${ROOT_DIR}/rtl/Flopr.v" \
  "${ROOT_DIR}/rtl/IM.v" \
  "${ROOT_DIR}/rtl/IR.v" \
  "${ROOT_DIR}/rtl/MUX_2to1_A.v" \
  "${ROOT_DIR}/rtl/MUX_3to1_B.v" \
  "${ROOT_DIR}/rtl/MUX_3to1.v" \
  "${ROOT_DIR}/rtl/MUX_3to1_LMD.v" \
  "${ROOT_DIR}/rtl/NPC.v" \
  "${ROOT_DIR}/rtl/PC.v" \
  "${ROOT_DIR}/rtl/RF.v" \
  "${ROOT_DIR}/rtl/riscv.v"

"${BIN}" \
  "+NEMU_SO=${NEMU_SO}" \
  "+PROGRAM=${PROGRAM}" \
  "+CYCLES=${CYCLES}" \
  "+MAX_COMMITS=${MAX_COMMITS}" \
  "+PAD_WORDS=${PAD_WORDS}" \
  "+RTL_PC_BASE=${RTL_PC_BASE}" \
  "+REF_PC_BASE=${REF_PC_BASE}"
