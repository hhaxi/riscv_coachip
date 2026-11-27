#!/usr/bin/env bash
set -u

echo "== WSL/Spike diagnostics =="
echo "PWD: $(pwd)"
echo "PATH: ${PATH}"
uname -a || true
echo

find_spike() {
  if command -v spike >/dev/null 2>&1; then
    command -v spike
    return 0
  fi

  for candidate in \
    /usr/local/bin/spike \
    /usr/bin/spike \
    /opt/riscv/bin/spike \
    "$HOME/.local/bin/spike"; do
    if [[ -x "${candidate}" ]]; then
      echo "${candidate}"
      return 0
    fi
  done

  return 1
}

SPIKE_BIN="$(find_spike || true)"

if [[ -z "${SPIKE_BIN}" ]]; then
  cat <<'EOF'
FAIL: spike was not found in PATH or common install locations.

If Spike was already built from riscv-isa-sim, install it with:
  cd <riscv-isa-sim-build-dir>
  sudo make install

Or add its bin directory to PATH, for example:
  export PATH=/usr/local/bin:$PATH
EOF
  exit 1
fi

echo "Spike binary: ${SPIKE_BIN}"
ls -l "${SPIKE_BIN}" || true
file "${SPIKE_BIN}" || true
echo

echo "== Dynamic libraries =="
LDD_OUT="$(ldd "${SPIKE_BIN}" 2>&1 || true)"
echo "${LDD_OUT}"
echo

if echo "${LDD_OUT}" | grep -q "not found"; then
  cat <<'EOF'
Detected missing shared libraries. This is the most common reason Spike
cannot start after source installation. The usual missing libraries are
libfesvr.so and libriscv.so under /usr/local/lib.
EOF

  if [[ -d /usr/local/lib || -d /usr/local/lib64 ]]; then
    echo
    echo "Trying loader-cache repair with sudo ldconfig..."
    if command -v sudo >/dev/null 2>&1; then
      {
        [[ -d /usr/local/lib ]] && echo /usr/local/lib
        [[ -d /usr/local/lib64 ]] && echo /usr/local/lib64
      } | sudo tee /etc/ld.so.conf.d/riscv-isa-sim-local.conf >/dev/null
      sudo ldconfig
      echo
      echo "Rechecking libraries after ldconfig:"
      ldd "${SPIKE_BIN}" || true
      echo
    else
      echo "sudo is unavailable. Try:"
      echo "  export LD_LIBRARY_PATH=/usr/local/lib:/usr/local/lib64:\$LD_LIBRARY_PATH"
    fi
  fi
fi

echo "== spike --help smoke test =="
"${SPIKE_BIN}" --help >/tmp/spike_help.out 2>/tmp/spike_help.err
STATUS=$?

if [[ ${STATUS} -eq 0 ]]; then
  head -20 /tmp/spike_help.out
  echo
  echo "PASS: Spike can start."
  exit 0
fi

echo "FAIL: spike --help exited with status ${STATUS}"
echo "--- stdout ---"
cat /tmp/spike_help.out
echo "--- stderr ---"
cat /tmp/spike_help.err
echo
if grep -qi "overlap" /tmp/spike_help.err /tmp/spike_help.out 2>/dev/null; then
  cat <<'EOF'
The error mentions overlapping devices. Do not map Spike memory at address 0.
Use the difftest script default, or set:
  export SPIKE_PC_BASE=0x80000000
  export SPIKE_MEM=0x80000000:0x10000000
EOF
fi
cat <<'EOF'
Next checks:
  1. If the error says "error while loading shared libraries", run:
       sudo ldconfig
     or:
       export LD_LIBRARY_PATH=/usr/local/lib:/usr/local/lib64:$LD_LIBRARY_PATH

  2. If the error says "Exec format error", the binary was built for the wrong
     architecture. Rebuild Spike inside this WSL distro.

  3. If spike --help works but running an ELF appears to hang, that is normally
     not a startup failure. The program has no terminating ecall. Use the
     difftest script's timeout wrapper:
       SPIKE_TIMEOUT=10s bash tools/difftest_spike/run_spike_difftest.sh '' hex/code.hex 300 auto
EOF
exit "${STATUS}"
