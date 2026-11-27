$ErrorActionPreference = "Stop"

$top = Get-Content "rtl/riscv.v" -Raw
$forbiddenTopGlue = @(
    "assign\s+fetch_ins\s*=",
    "assign\s+im_read_enable\s*=",
    "assign\s+ifid_pred_taken\s*=",
    "assign\s+ifid_pred_is_branch\s*=",
    "assign\s+ifid_pred_is_jal\s*=",
    "assign\s+ifid_pred_target\s*="
)

foreach ($pattern in $forbiddenTopGlue) {
    if ($top -match $pattern) {
        Write-Host "FORBIDDEN TOP-LEVEL FETCH GLUE: $pattern"
        exit 1
    }
}

$rtl = (Get-ChildItem "rtl" -Filter "*.v" | ForEach-Object { Get-Content $_.FullName -Raw }) -join "`n"
$forbiddenRedundantPredictSignals = @(
    "\bFetchIns\b",
    "\bFetchPC\b",
    "\bFetchValid\b",
    "\bPredTaken_if\b",
    "\bPredTarget_if\b",
    "\bPredIsBranch",
    "\bPredIsJal",
    "\bifid_pred_is_branch\b",
    "\bifid_pred_is_jal\b",
    "\bidex_pred_is_branch\b",
    "\bidex_pred_is_jal\b",
    "\bA_pred_is_branch",
    "\bA_pred_is_jal"
)

foreach ($pattern in $forbiddenRedundantPredictSignals) {
    if ($rtl -match $pattern) {
        Write-Host "FORBIDDEN REDUNDANT PREDICT SIGNAL: $pattern"
        exit 1
    }
}

$tests = @(
    "im_sync_test",
    "if_sync_latency_test",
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
    "riscv_set10_fullmix_test",
    "riscv_load_path_timing_test",
    "riscv_alu_forward_timing_test",
    "riscv_control_flow_hazard_test",
    "riscv_full_coverage_hazard_test",
    "riscv_hazard_timing_test"
)

$rtlFiles = Get-ChildItem "rtl" -Filter "*.v" |
    Where-Object { $_.Name -notin @("IM_new.v", "DM_new.v") } |
    ForEach-Object { $_.FullName }

$failed = @()

foreach ($test in $tests) {
    $tb = "tb/$test.v"
    $vvp = "sim/$test.vvp"
    $log = "sim/$test.log"

    Write-Host "== $test =="
    & iverilog -g2012 -I rtl -I rtl/includes -I tb -o $vvp $rtlFiles $tb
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
