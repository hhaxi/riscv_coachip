$ErrorActionPreference = "Stop"

$tests = @(
    "riscv_hazard01_dual_forward_test",
    "riscv_hazard02_same_value_forward_test",
    "riscv_hazard03_wbid_bypass_test",
    "riscv_hazard04_branch_data_test",
    "riscv_hazard05_store_data_test",
    "riscv_hazard06_store_base_test",
    "riscv_hazard07_x0_false_dep_test",
    "riscv_pipeline_forwarding_test",
    "riscv_pipeline_load_use_test",
    "riscv_codehex_test",
    "riscv_instr_test",
    "riscv_set01_logic_test",
    "riscv_set02_shift_test",
    "riscv_set03_immediate_test",
    "riscv_set04_mem_pos_test",
    "riscv_set05_mem_neg_test",
    "riscv_set06_beq_test",
    "riscv_set07_bne_test",
    "riscv_set08_jal_test",
    "riscv_set09_loop_test",
    "riscv_set10_fullmix_test"
)

$failed = @()

foreach ($test in $tests) {
    $tb = "tb/$test.v"
    $vvp = "sim/$test.vvp"
    $log = "sim/$test.log"

    Write-Host "== $test =="
    & iverilog -g2012 -I rtl -I rtl/includes -I tb -o $vvp rtl/*.v $tb
    if ($LASTEXITCODE -ne 0) {
        $failed += $test
        continue
    }

    & cmd /c "vvp .\$vvp > $log 2>&1"
    if ($LASTEXITCODE -ne 0) {
        $failed += $test
    }
}

if ($failed.Count -gt 0) {
    Write-Host ""
    Write-Host "FAILED TESTS:"
    $failed | ForEach-Object { Write-Host " - $_" }
    exit 1
}

Write-Host ""
Write-Host "ALL RISC-V TESTS PASSED"
exit 0
