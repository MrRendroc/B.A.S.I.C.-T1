# extract_char_bits.ps1 — Commodore 64 8x8 Character Bit Extractor
# Visualizes PETSCII / Screen code glyphs as 8x8 dot matrices ('.' and '#')

param(
    [switch]$Table,
    [int[]]$Codes = @(100, 111, 121, 98, 248, 247, 227, 160)
)

$ROM = @{
    32  = @(0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00) # Space
    46  = @(0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x18, 0x18) # .
    58  = @(0x00, 0x18, 0x18, 0x00, 0x00, 0x18, 0x18, 0x00) # :
    64  = @(0x00, 0x00, 0x00, 0xFF, 0xFF, 0x00, 0x00, 0x00) # Center Line
    97  = @(0xF0, 0xF0, 0xF0, 0xF0, 0xF0, 0xF0, 0xF0, 0xF0) # Left Half
    98  = @(0x00, 0x00, 0x00, 0x00, 0xFF, 0xFF, 0xFF, 0xFF) # Lower Half (4/8)
    99  = @(0xFF, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00) # Upper 1/8
    100 = @(0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xFF) # Lower 1/8
    102 = @(0xAA, 0x55, 0xAA, 0x55, 0xAA, 0x55, 0xAA, 0x55) # Checkerboard
    108 = @(0x00, 0x00, 0x00, 0x00, 0xF0, 0xF0, 0xF0, 0xF0) # Quadrant
    111 = @(0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xFF, 0xFF) # Lower 2/8
    114 = @(0x55, 0xAA, 0x55, 0xAA, 0x55, 0xAA, 0x55, 0xAA) # Hash
    119 = @(0xFF, 0xFF, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00) # Upper 2/8
    120 = @(0xFF, 0xFF, 0xFF, 0x00, 0x00, 0x00, 0x00, 0x00) # Upper 3/8
    121 = @(0x00, 0x00, 0x00, 0x00, 0x00, 0xFF, 0xFF, 0xFF) # Lower 3/8
}

function Get-CharBytes([int]$code) {
    $isRev = ($code -ge 128)
    $base = if ($isRev) { $code - 128 } else { $code }
    $bytes = if ($ROM.ContainsKey($base)) { $ROM[$base] } else { @(0,0,0,0,0,0,0,0) }
    if ($isRev) {
        return @($bytes | ForEach-Object { $_ -bxor 0xFF })
    }
    return $bytes
}

function Render-Grid($bytes) {
    $grid = @()
    foreach ($b in $bytes) {
        $row = ""
        for ($bit = 7; $bit -ge 0; $bit--) {
            if (($b -band (1 -shl $bit)) -ne 0) { $row += "#" } else { $row += "." }
        }
        $grid += $row
    }
    return $grid
}

if ($Table) {
    Write-Host "| Level | Code | Bits | Fill % | Visual 8x8 Grid |"
    Write-Host "| :---: | :---: | :---: | :---: | :--- |"
    for ($k = 0; $k -lt $Codes.Count; $k++) {
        $c = $Codes[$k]
        $b = Get-CharBytes $c
        $grid = Render-Grid $b
        $bits = ($grid -join "" | Select-String -Pattern "#" -AllMatches).Matches.Count
        $pct = [Math]::Round(($bits / 64.0) * 100, 1)
        $cell = ($grid | ForEach-Object { '`' + $_ + '`' }) -join '<br>'
        Write-Host "| **$k** | **`$c`** | $bits/64 | $pct% | $cell |"
    }
} else {
    Write-Host "=== C64 8x8 CHARACTER BIT EXTRACTOR ==="
    foreach ($c in $Codes) {
        $b = Get-CharBytes $c
        $grid = Render-Grid $b
        $bits = ($grid -join "" | Select-String -Pattern "#" -AllMatches).Matches.Count
        $pct = [Math]::Round(($bits / 64.0) * 100, 1)
        Write-Host ("`n--- Screen Code {0} ({1}/64 bits, {2}%) ---" -f $c, $bits, $pct)
        $grid | ForEach-Object { Write-Host "  $_" }
    }
}
