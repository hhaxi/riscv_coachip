$ErrorActionPreference = "Stop"

$topPath = "rtl/riscv.v"
$topAlways = Select-String -Path $topPath -Pattern '^\s*always\b'
if ($topAlways) {
    Write-Host "FAILED STRUCTURAL CHECK:"
    Write-Host " - rtl/riscv.v must not contain always blocks"
    exit 1
}

$tests = @(
    "riscv_codehex_test",
    "riscv_full_program_wave_test",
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
    "riscv_set11_jalr_test",
    "riscv_set12_im_sync_test",
    "riscv_set13_ir_comb_test",
    "riscv_set14_contest_sram_hook_test",
    "riscv_set15_load_ctrl_stall_test"
)

$failed = @()

foreach ($test in $tests) {
    $tb = "tb/$test.v"
    $vvp = "sim/$test.vvp"
    $log = "sim/$test.log"

    Write-Host "== $test =="
    if ($test -eq "riscv_set14_contest_sram_hook_test") {
        & iverilog -g2012 -D USE_CONTEST_SRAM -I rtl -I rtl/includes -I tb -o $vvp rtl/*.v $tb
    }
    else {
        & iverilog -g2012 -I rtl -I rtl/includes -I tb -o $vvp rtl/*.v $tb
    }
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
