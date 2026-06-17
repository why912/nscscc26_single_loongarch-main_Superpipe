$ErrorActionPreference = "Stop"

$words = @(
    0x0280040c,
    0x0280040d,
    0x15008004,
    0x02808085,
    0x0010358e,
    0x028001ac,
    0x028001cd,
    0x2980008e,
    0x02801084,
    0x5fffec85,
    0x50000000
)

$outFile = Join-Path $PSScriptRoot "user-sample.bin"
$bytes = New-Object System.Collections.Generic.List[byte]

foreach ($word in $words) {
    $bytes.Add([byte]($word -band 0xff))
    $bytes.Add([byte](($word -shr 8) -band 0xff))
    $bytes.Add([byte](($word -shr 16) -band 0xff))
    $bytes.Add([byte](($word -shr 24) -band 0xff))
}

[System.IO.File]::WriteAllBytes($outFile, $bytes.ToArray())
Write-Host "Generated $outFile ($($bytes.Count) bytes)"
