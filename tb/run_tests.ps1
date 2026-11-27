param(
    [ValidateRange(1, 10000)]
    [int]$RandomCount = 50,
    [int]$Seed = 3001
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$output = Join-Path $root '.build'

Push-Location -LiteralPath $root
try {
    New-Item -ItemType Directory -Force -Path $output | Out-Null
    $checks = @(
        @{ Top = 'riscv_core_tb'; Success = 'PASS riscv_core_tb' },
        @{ Top = 'riscv_codehex_tb'; Success = 'CODEHEX completed at'; Arguments = @('+HEX=hex/code.hex', '+STOP_ON_DONE') },
        @{ Top = 'controlunit_reset_sync_tb'; Success = 'PASS controlunit_reset_sync_tb' },
        @{ Top = 'dm_reset_no_write_tb'; Success = 'PASS dm_reset_no_write_tb' }
    )
    foreach ($check in $checks) {
        $top = $check.Top
        $binary = Join-Path $output "$top.vvp"
        $simArgs = @()
        if ($check.Arguments) { $simArgs = $check.Arguments }
        iverilog -g2012 -s $top -o $binary "tb/$top.v" riscv.v
        if ($LASTEXITCODE -ne 0) { throw "Compile failed: $top" }
        $lines = @(vvp $binary @simArgs)
        $simExitCode = $LASTEXITCODE
        $lines | Write-Output
        if ($simExitCode -ne 0 -or !($lines -match [regex]::Escape($check.Success)) -or ($lines -match '^\s*(FAIL|FATAL|ERROR)\b')) {
            throw "Simulation failed: $top"
        }
    }
    python tb/run_randdiff.py --seed $Seed --count $RandomCount --blocks 120 --out-dir .build/randdiff
    if ($LASTEXITCODE -ne 0) { throw 'Random differential regression failed' }
}
finally {
    Pop-Location
}
