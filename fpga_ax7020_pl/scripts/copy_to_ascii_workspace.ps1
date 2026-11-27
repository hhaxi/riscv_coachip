param(
    [string]$Destination = "E:\fpga_techfiles\riscv"
)

$ErrorActionPreference = "Stop"

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$ScaffoldRoot = (Resolve-Path (Join-Path $ScriptRoot "..")).Path
$RepoRoot = Split-Path -Parent $ScaffoldRoot
$Destination = [System.IO.Path]::GetFullPath($Destination)
$DestScaffold = Join-Path $Destination "fpga_ax7020_pl"

New-Item -ItemType Directory -Force -Path $Destination | Out-Null
New-Item -ItemType Directory -Force -Path $DestScaffold | Out-Null

$CpuSource = Join-Path $RepoRoot "riscv.v"
if (!(Test-Path -LiteralPath $CpuSource)) {
    throw "Cannot find CPU source: $CpuSource"
}

Copy-Item -LiteralPath $CpuSource -Destination (Join-Path $Destination "riscv.v") -Force

$Items = @(
    "README.md",
    "docs",
    "rtl",
    "constraints",
    "scripts",
    "sw",
    "mem",
    "tb"
)

foreach ($Item in $Items) {
    $Source = Join-Path $ScaffoldRoot $Item
    if (Test-Path -LiteralPath $Source) {
        Copy-Item -LiteralPath $Source -Destination $DestScaffold -Recurse -Force
    }
}

Write-Host "Copied AX7020 RISC-V FPGA workspace to $Destination"
Write-Host "Next:"
Write-Host "  cd $Destination"
Write-Host "  vivado"
Write-Host "  source fpga_ax7020_pl/scripts/create_vivado_project.tcl"
