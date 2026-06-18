$ErrorActionPreference = "Stop"

$tbDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Resolve-Path (Join-Path $tbDir "..\..")

$tb = Join-Path $root "riscv\tb\riscv_core_tb.v"
$rtl = Join-Path $root "riscv\riscv.v"
$vvp = Join-Path $root "riscv\tb\riscv_core_tb_wave.vvp"
$vcd = Join-Path $root "riscv\tb\riscv_core_tb.vcd"
$gtkw = Join-Path $root "riscv\tb\riscv_core_tb.gtkw"

$vcdArg = ($vcd -replace "\\", "/")

iverilog -g2012 -DWAVE -o $vvp $tb $rtl
vvp $vvp "+VCD=$vcdArg"

Start-Process gtkwave -ArgumentList @($vcd, $gtkw)
