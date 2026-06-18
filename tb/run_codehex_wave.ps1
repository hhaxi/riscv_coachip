param(
    [string]$Hex = "E:\riscv_comp_ini\riscv_comp\hex\code.hex",
    [int]$Cycles = 900,
    [switch]$Trace,
    [switch]$StopOnDone
)

$ErrorActionPreference = "Stop"

$tbDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Resolve-Path (Join-Path $tbDir "..\..")

$tb = Join-Path $root "riscv\tb\riscv_codehex_tb.v"
$rtl = Join-Path $root "riscv\riscv.v"
$vvp = Join-Path $root "riscv\tb\riscv_codehex_tb.vvp"
$vcd = Join-Path $root "riscv\tb\riscv_codehex_tb.vcd"
$gtkw = Join-Path $root "riscv\tb\riscv_codehex_tb.gtkw"

$hexArg = ((Resolve-Path $Hex).Path -replace "\\", "/")
$vcdArg = ($vcd -replace "\\", "/")

iverilog -g2012 -DWAVE -o $vvp $tb $rtl

$args = @("+HEX=$hexArg", "+VCD=$vcdArg", "+CYCLES=$Cycles")
if ($Trace) {
    $args += "+TRACE"
}
if ($StopOnDone) {
    $args += "+STOP_ON_DONE"
}

vvp $vvp $args

Start-Process gtkwave -ArgumentList @($vcd, $gtkw)
