#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

NEMU_SO_ARG="${1:-${NEMU_SO:-}}"
if [[ -z "${NEMU_SO_ARG}" ]]; then
  echo "FAIL: NEMU shared object is required." >&2
  echo "Usage:" >&2
  echo "  NEMU_SO=/path/to/riscv32-nemu-interpreter-so bash tools/difftest_nemu/run_suite.sh" >&2
  echo "  bash tools/difftest_nemu/run_suite.sh /path/to/riscv32-nemu-interpreter-so" >&2
  exit 1
fi

if [[ ! -f "${NEMU_SO_ARG}" ]]; then
  echo "FAIL: NEMU shared object not found: ${NEMU_SO_ARG}" >&2
  exit 1
fi

OUT_DIR="${OUT_DIR:-tools/difftest_nemu/results/$(date +%Y%m%d_%H%M%S)}"
mkdir -p "${OUT_DIR}"

SUMMARY="${OUT_DIR}/summary.csv"
echo "id,program,cycles,max_commits,result,log" > "${SUMMARY}"

TESTS=(
  "n00_full_subset_hazard|tools/difftest_nemu/programs/n00_full_subset_hazard.hex|600|0"
  "n01_alu_raw|tools/difftest_nemu/programs/n01_alu_raw.hex|220|0"
  "n02_branch_loop|tools/difftest_nemu/programs/n02_branch_loop.hex|260|0"
  "n03_jal_jalr|tools/difftest_nemu/programs/n03_jal_jalr.hex|220|0"
  "n04_load_branch|tools/difftest_nemu/programs/n04_load_branch.hex|320|0"
  "n05_load_jalr|tools/difftest_nemu/programs/n05_load_jalr.hex|260|0"
)

pass_count=0
fail_count=0

for test_entry in "${TESTS[@]}"; do
  IFS='|' read -r test_id program cycles max_commits <<< "${test_entry}"
  log_file="${OUT_DIR}/${test_id}.log"

  echo "== ${test_id} =="
  if bash tools/difftest_nemu/run_nemu_difftest.sh "${NEMU_SO_ARG}" "${program}" "${cycles}" "${max_commits}" > "${log_file}" 2>&1; then
    result="PASS"
    pass_count=$((pass_count + 1))
  else
    result="FAIL"
    fail_count=$((fail_count + 1))
  fi

  echo "${test_id},${program},${cycles},${max_commits},${result},${log_file}" >> "${SUMMARY}"
  echo "${result}: ${program}"
  tail -n 5 "${log_file}" || true
  echo
done

echo "Summary: ${pass_count} passed, ${fail_count} failed"
echo "Result CSV: ${SUMMARY}"

if [[ "${fail_count}" -ne 0 ]]; then
  exit 1
fi
