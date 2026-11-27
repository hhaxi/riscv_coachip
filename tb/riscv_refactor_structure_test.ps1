param(
    [string]$Rtl = (Join-Path (Split-Path -Parent $PSScriptRoot) "riscv.v")
)

$ErrorActionPreference = "Stop"
$text = Get-Content -Raw $Rtl
$errors = [System.Collections.Generic.List[string]]::new()

$topMatch = [regex]::Match(
    $text,
    '(?s)\bmodule\s+riscv\s*\([^;]*\);(.*?)\bendmodule\b'
)
$controlMatch = [regex]::Match(
    $text,
    '(?s)\bmodule\s+ControlUnit\s*\([^;]*\);(.*?)\bendmodule\b'
)

if (-not $topMatch.Success) {
    $errors.Add("cannot locate top-level riscv module")
}
else {
    $topBody = $topMatch.Groups[1].Value
    if ($topBody -match '\balways\s*@') {
        $errors.Add("top-level riscv contains sequential/combinational always logic")
    }
    if ($topBody -match '\brst_sr\b') {
        $errors.Add("top-level riscv still owns rst_sr")
    }
    if ($topBody -notmatch '(?s)ControlUnit\s+U_ControlUnit\s*\(.*?\.rst\s*\(\s*rst\s*\).*?\.rst_sync\s*\(\s*rst_sync\s*\)') {
        $errors.Add("top-level ControlUnit instance does not connect raw rst and rst_sync output")
    }
}

if (-not $controlMatch.Success) {
    $errors.Add("cannot locate ControlUnit module")
}
else {
    $controlText = $controlMatch.Value
    $controlBody = $controlMatch.Groups[1].Value
    if ($controlText -notmatch '\boutput\s+(?:wire\s+)?rst_sync\b') {
        $errors.Add("ControlUnit does not expose rst_sync")
    }
    if ($controlBody -notmatch '\breg\s*\[\s*1\s*:\s*0\s*\]\s+rst_sr\b') {
        $errors.Add("ControlUnit does not own the two-bit reset pipeline")
    }
    if ($controlBody -notmatch "(?s)always\s*@\s*\(\s*posedge\s+clk\s+or\s+posedge\s+rst\s*\).*?rst_sr\s*<=\s*2'b11") {
        $errors.Add("ControlUnit reset pipeline is not asynchronously asserted")
    }
    if ($controlBody -notmatch '\bassign\s+rst_sync\s*=\s*rst_sr\s*\[\s*1\s*\]\s*;') {
        $errors.Add("ControlUnit rst_sync is not driven by rst_sr[1]")
    }
}

$forbiddenIdentifiers = @(
    "Dec_NPCOp",
    "idex_NPCOp",
    "exmem_store_data",
    "ALUOp_BR",
    "ALUCtrl",
    "ALU_result_dm_r",
    "out_data_dup"
)

foreach ($identifier in $forbiddenIdentifiers) {
    if ($text -match ("\b" + [regex]::Escape($identifier) + "\b")) {
        $errors.Add("forbidden identifier remains: $identifier")
    }
}

$requiredPatterns = [ordered]@{
    "binary ALU selection" = "case\s*\(\s*ALUOp\s*\)"
    "payload-valid port" = "input\s+PayloadValidIn"
    "payload valid gating" = "!PipeFlush\s*&&\s*PipeEn\s*&&\s*PayloadValidIn"
    "MEM/WB valid-gated payload" = "if\s*\(\s*PipeValid\s*\)"
    "WBHold valid-gated payload" = "if\s*\(\s*memwb_valid\s*\)"
}

foreach ($entry in $requiredPatterns.GetEnumerator()) {
    if ($text -notmatch $entry.Value) {
        $errors.Add("missing structure: $($entry.Key)")
    }
}

if ($errors.Count -ne 0) {
    Write-Host "FAIL riscv_refactor_structure_test"
    foreach ($errorMessage in $errors) {
        Write-Host "  $errorMessage"
    }
    exit 1
}

Write-Host "PASS riscv_refactor_structure_test"
exit 0
