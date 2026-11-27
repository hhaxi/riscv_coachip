#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
case "${ROOT_DIR}" in
  /mnt/*)
    DEFAULT_NEMU_DIR="${HOME}/riscv_tools/nemu"
    ;;
  *)
    DEFAULT_NEMU_DIR="${ROOT_DIR}/tools/third_party/nemu"
    ;;
esac
NEMU_DIR="${NEMU_DIR:-${DEFAULT_NEMU_DIR}}"
NEMU_REPO="${NEMU_REPO:-https://github.com/NJU-ProjectN/nemu.git}"

echo "== NEMU install for RTL lockstep difftest =="
echo "repo root : ${ROOT_DIR}"
echo "NEMU dir  : ${NEMU_DIR}"
echo "NEMU repo : ${NEMU_REPO}"
if [[ "${ROOT_DIR}" == /mnt/* ]]; then
  echo "note      : repo is on /mnt; cloning NEMU into Linux filesystem to avoid chmod/filemode errors"
fi
echo

if command -v apt-get >/dev/null 2>&1; then
  echo "== Installing Ubuntu build dependencies =="
  sudo apt-get update
  sudo apt-get install -y \
    build-essential \
    git \
    bison \
    flex \
    libreadline-dev \
    libsdl2-dev \
    zlib1g-dev \
    libzstd-dev \
    pkg-config
fi

mkdir -p "$(dirname "${NEMU_DIR}")"
if [[ ! -d "${NEMU_DIR}/.git" ]]; then
  echo "== Cloning NEMU =="
  git clone --depth=1 "${NEMU_REPO}" "${NEMU_DIR}"
else
  if [[ "${NEMU_SKIP_FETCH:-0}" == "1" ]]; then
    echo "== NEMU already exists, skipping fetch =="
  else
    echo "== NEMU already exists, fetching latest shallow state =="
    if ! git -C "${NEMU_DIR}" fetch --depth=1 origin; then
      echo "warning: NEMU fetch failed; continuing with the existing local checkout" >&2
      echo "warning: set NEMU_SKIP_FETCH=1 to skip this network step explicitly" >&2
    fi
  fi
fi

cd "${NEMU_DIR}"
export NEMU_HOME="${NEMU_DIR}"
echo "NEMU commit: $(git rev-parse --short HEAD)"
echo

echo "== Configuring riscv32 interpreter =="
CONFIGURED=0
for target in \
  riscv32-nemu-interpreter-so_defconfig \
  riscv32-nemu-interpreter_defconfig \
  riscv32_defconfig \
  defconfig; do
  if [[ -f "configs/${target}" ]]; then
    echo "Using config target: ${target}"
    make "${target}"
    CONFIGURED=1
    break
  fi
done

if [[ "${CONFIGURED}" == "0" ]]; then
  echo "No suitable riscv32 defconfig was found; creating a fallback defconfig."
  mkdir -p configs
  cat > configs/riscv32-nemu-interpreter-so_defconfig <<'EOF'
CONFIG_ISA_riscv32=y
CONFIG_ISA="riscv32"
# CONFIG_RV64 is not set
# CONFIG_RVE is not set
CONFIG_ENGINE_INTERPRETER=y
CONFIG_ENGINE="interpreter"
CONFIG_MODE_SYSTEM=y
CONFIG_TARGET_SHARE=y
CONFIG_CC_GCC=y
CONFIG_CC="gcc"
CONFIG_CC_O2=y
CONFIG_CC_OPT="-O2"
CONFIG_MBASE=0x80000000
CONFIG_MSIZE=0x8000000
CONFIG_PC_RESET_OFFSET=0x0
CONFIG_PMEM_MALLOC=y
CONFIG_TIMER_GETTIMEOFDAY=y
EOF
  make riscv32-nemu-interpreter-so_defconfig
  CONFIGURED=1
fi

echo
echo "== Patching NEMU RV32 subset for RTL difftest =="
python3 "${ROOT_DIR}/tools/difftest_nemu/patch_nemu_rv32_subset.py" "${NEMU_DIR}"
grep -q "RTL_DIFFTEST_RV32_SUBSET_BEGIN" src/isa/riscv32/inst.c
grep -q ", ori" src/isa/riscv32/inst.c

echo
echo "== Installing RTL difftest wrapper into NEMU =="
mkdir -p src/cpu/difftest
cat > src/cpu/difftest/rtl_ref.c <<'EOF'
#include <common.h>
#include <isa.h>
#include <cpu/cpu.h>
#include <memory/paddr.h>
#include <string.h>

extern CPU_state cpu;

__attribute__((visibility("default")))
void rtl_difftest_memcpy(paddr_t addr, void *buf, size_t n, bool direction) {
  if (direction) {
    memcpy(guest_to_host(addr), buf, n);
  } else {
    memcpy(buf, guest_to_host(addr), n);
  }
}

__attribute__((visibility("default")))
void rtl_difftest_regcpy(void *dut, bool direction) {
  if (direction) {
    memcpy(&cpu, dut, sizeof(cpu));
  } else {
    memcpy(dut, &cpu, sizeof(cpu));
  }
}

__attribute__((visibility("default")))
void rtl_difftest_exec(uint64_t n) {
  cpu_exec(n);
}
EOF

echo
echo "== Building NEMU shared object =="
if [[ "${NEMU_FORCE_REBUILD:-1}" == "1" ]]; then
  make clean || true
fi
make SHARE=1 -B -j"$(nproc)"

SO_PATH="$(find "${NEMU_DIR}/build" -maxdepth 1 -type f -name '*riscv32*nemu*so*' | head -1 || true)"
if [[ -z "${SO_PATH}" ]]; then
  SO_PATH="$(find "${NEMU_DIR}/build" -maxdepth 1 -type f -name '*nemu*so*' | head -1 || true)"
fi

if [[ -z "${SO_PATH}" ]]; then
  echo "FAIL: build finished, but no NEMU shared object was found under ${NEMU_DIR}/build" >&2
  find "${NEMU_DIR}/build" -maxdepth 2 -type f | sort >&2 || true
  exit 1
fi

cat <<EOF

== NEMU shared object ready ==
${SO_PATH}

Run RTL lockstep difftest:
  cd ${ROOT_DIR}
  NEMU_SO=${SO_PATH} bash tools/difftest_nemu/run_nemu_difftest.sh

Or:
  cd ${ROOT_DIR}
  make -f tools/difftest_nemu/Makefile run NEMU_SO=${SO_PATH}
EOF
