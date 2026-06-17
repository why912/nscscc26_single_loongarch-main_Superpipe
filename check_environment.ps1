$ErrorActionPreference = "Continue"

function Test-Tool {
    param([string]$Name)
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if ($cmd) {
        Write-Host "[OK] tool found: $Name -> $($cmd.Source)"
    } else {
        Write-Host "[MISS] tool not found: $Name"
    }
}

Write-Host "== Tools =="
Test-Tool "vivado"
Test-Tool "verilator"
Test-Tool "iverilog"
Test-Tool "loongarch32r-linux-gnusf-gcc"

Write-Host ""
Write-Host "== Files =="
$files = @(
    ".\thinpad_top.xpr",
    ".\thinpad_top.srcs\sources_1\new\thinpad_top.v",
    ".\thinpad_top.srcs\sources_1\new\mycpu_top.v",
    ".\thinpad_top.srcs\sources_1\new\interconnect.v",
    ".\thinpad_top.srcs\sources_1\new\cpu_defs.vh",
    ".\thinpad_top.srcs\sources_1\ip\pll_example\pll_example_stub.v",
    ".\thinpad_top.srcs\sim_1\new\tb.sv",
    ".\asm\user-sample.s"
)

foreach ($file in $files) {
    if (Test-Path $file) {
        Write-Host "[OK] $file"
    } else {
        Write-Host "[MISS] $file"
    }
}

Write-Host ""
Write-Host "== Notes =="
if (Test-Path ".\asm\user-sample.bin") {
    Write-Host "[OK] asm/user-sample.bin exists"
} else {
    Write-Host "[INFO] asm/user-sample.bin not found; run '.\\asm\\generate_user_sample_bin.ps1' or 'make -C asm' in a toolchain-ready environment"
}
