param(
    [string]$OutputDir = ".\submission_package"
)

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$output = Join-Path $root $OutputDir

if (Test-Path $output) {
    Remove-Item -Recurse -Force $output
}

New-Item -ItemType Directory -Path $output | Out-Null

$items = @(
    "asm",
    "thinpad_top.srcs",
    ".ci-scripts",
    ".gitlab-ci.yml",
    "thinpad_top.xpr",
    "README_CPU.md",
    "design_report.md",
    "THIRD_PARTY_NOTICES.md",
    "TODO_STATUS.md",
    "check_environment.ps1"
)

foreach ($item in $items) {
    $source = Join-Path $root $item
    if (Test-Path $source) {
        Copy-Item -Recurse -Force $source $output
    } else {
        Write-Warning "Skip missing item: $item"
    }
}

$todoFile = Get-ChildItem -LiteralPath $root -Filter "*TODO*.md" | Where-Object {
    $_.Name -ne "TODO_STATUS.md"
} | Select-Object -First 1

if ($todoFile) {
    Copy-Item -LiteralPath $todoFile.FullName -Destination $output -Force
} else {
    Write-Warning "Skip missing project TODO markdown"
}

Write-Host "Submission package prepared at $output"
