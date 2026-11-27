param(
    [string]$Elf = "",
    [string]$Program = "hex/spike_compatible.hex",
    [string]$RtlTrace = "tools/difftest_spike/rtl_commit.trace",
    [string]$SpikeLog = "tools/difftest_spike/spike_commit.log",
    [int]$Cycles = 300,
    [int]$MaxCommits = 0,
    [string]$Spike = "spike",
    [string]$Isa = "RV32I",
    [string]$RtlPcBase = "0x0",
    [string]$SpikePcBase = "0x80000000",
    [string]$SpikeStartPc = "",
    [string]$SpikeMem = "",
    [int]$TimeoutSec = 10,
    [int]$PadWords = 4096
)

$ErrorActionPreference = "Stop"

if (($Elf -ne "") -and !(Test-Path $Elf)) {
    throw "ELF not found: $Elf"
}

if (!(Get-Command $Spike -ErrorAction SilentlyContinue)) {
    throw "Spike executable not found: $Spike"
}

if ($SpikeMem -eq "") {
    $SpikeMem = "${SpikePcBase}:0x10000000"
}
if ($SpikeStartPc -eq "") {
    $SpikeStartPc = $SpikePcBase
}
if (($SpikeMem -match "^0:") -or ($SpikeMem -match "^0x0:") -or ($SpikeMem -match "^0X0:")) {
    throw "Spike memory cannot start at 0 because Spike reserves low device addresses. Use -SpikePcBase 0x80000000 and leave -SpikeMem empty."
}

New-Item -ItemType Directory -Force sim | Out-Null

$rtl = @(
    "rtl/alu.v",
    "rtl/ControlUnit.v",
    "rtl/DM.v",
    "rtl/EXT.v",
    "rtl/Flopr.v",
    "rtl/IM.v",
    "rtl/IR.v",
    "rtl/MUX_2to1_A.v",
    "rtl/MUX_3to1_B.v",
    "rtl/MUX_3to1.v",
    "rtl/MUX_3to1_LMD.v",
    "rtl/NPC.v",
    "rtl/PC.v",
    "rtl/RF.v",
    "rtl/riscv.v"
)

iverilog -g2012 -I rtl -I rtl/includes -o sim/difftest_spike.vvp tools/difftest_lite/riscv_difftest_trace.v $rtl
vvp sim/difftest_spike.vvp "+PROGRAM=$Program" "+TRACE=$RtlTrace" "+CYCLES=$Cycles"

if ($MaxCommits -le 0) {
    $MaxCommits = [int](python tools/difftest_spike/spike_trace_compare.py --rtl-trace $RtlTrace --spike-log NUL --print-rtl-count)
}

if ($Elf -eq "") {
    $Elf = "tools/difftest_spike/program.elf"
    if ($PadWords -lt $MaxCommits) {
        $PadWords = $MaxCommits + 64
    }
    python tools/difftest_spike/hex_to_rv32elf.py $Program $Elf --entry $SpikePcBase --vaddr $SpikePcBase --pad-words $PadWords
}

if (Test-Path $SpikeLog) {
    Remove-Item -LiteralPath $SpikeLog -Force
}

$spikeArgs = @("--isa=$Isa", "-m$SpikeMem", "--pc=$SpikeStartPc", "-l", "--log-commits", "--log=$SpikeLog", $Elf)
$spikeProcess = Start-Process -FilePath $Spike -ArgumentList $spikeArgs -NoNewWindow -PassThru
$spikeStatus = 0
if (-not $spikeProcess.WaitFor($TimeoutSec * 1000)) {
    $spikeProcess.Kill()
    $spikeStatus = 124
}
else {
    $spikeStatus = $spikeProcess.ExitCode
}

if (!(Test-Path $SpikeLog) -or ((Get-Item $SpikeLog).Length -eq 0)) {
    throw "Spike did not produce a commit log at $SpikeLog"
}

$compareArgs = @(
    "tools/difftest_spike/spike_trace_compare.py",
    "--rtl-trace", $RtlTrace,
    "--spike-log", $SpikeLog,
    "--max-commits", "$MaxCommits",
    "--rtl-pc-base", $RtlPcBase,
    "--spike-pc-base", $SpikePcBase,
    "--skip-spike-before-pc-base"
)

python @compareArgs
$compareStatus = $LASTEXITCODE
if ($compareStatus -ne 0) {
    if ($spikeStatus -ne 0) {
        Write-Warning "Spike exited with status $spikeStatus"
    }
    exit $compareStatus
}
if (($spikeStatus -ne 0) -and ($spikeStatus -ne 124)) {
    Write-Warning "Spike exited with status $spikeStatus after producing enough comparable commits"
}
