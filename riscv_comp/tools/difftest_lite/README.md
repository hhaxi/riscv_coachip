# Lightweight difftest

This directory contains a lightweight commit-trace difftest flow for the
current 16-instruction RISC-V subset.

The flow is intentionally simple:

1. Simulate the RTL.
2. Dump one commit line when a valid instruction reaches WB.
3. Run a Python reference model on the same committed instruction stream.
4. Compare committed PC and register writeback.

Trace format:

```text
cycle pc inst rf_wen rf_waddr rf_wdata
```

Example:

```powershell
powershell -ExecutionPolicy Bypass -File tools\difftest_lite\run_difftest.ps1
```

Linux example:

```sh
bash tools/difftest_lite/run_difftest.sh
```

Current scope:

- register writeback difftest
- committed PC difftest
- 16-instruction subset reference model

Not yet included:

- strict store-event difftest
- exception/interrupt difftest
- full RV32I support

