# test_step_size.ps1
$NT = 4; $MV = 99; $SV = $MV * 64; $S2 = 50; $L2 = 1000; $LR = 10
$rng = [System.Random]::new(42)

$MS = 2 * $NT * $NT
$FW = [double[]]::new($MS)
for ($k = 0; $k -lt $MS; $k++) { $FW[$k] = $rng.Next(128) + 64 }

$IN = [double[]]::new($NT); $TG = [double[]]::new($NT)
$VV = [double[]]::new($NT); $AM = [double[,]]::new($NT,$NT); $OP = [double[]]::new($NT)
$ES = [double[]]::new($NT); $EV = [double[]]::new($NT)

Write-Host "=== EXAMINING ACTUAL DW VALUES IN MAIN.BAS ==="

for ($ep = 1; $ep -le 5; $ep++) {
    for ($i = 0; $i -lt $NT; $i++) { $IN[$i] = $rng.Next($MV) }
    for ($i = 0; $i -lt $NT-1; $i++) { $TG[$i] = $IN[$i+1] }
    $TG[$NT-1] = $IN[0]

    for ($i = 0; $i -lt $NT; $i++) {
        $V = 0.0; $OF = $i
        for ($j = 0; $j -lt $NT; $j++) {
            $V += $IN[$j] * ([int][Math]::Round($FW[$NT*$NT + $OF]) - 127)
            $OF += $NT
        }
        $VV[$i] = $V / $SV
    }

    for ($i = 0; $i -lt $NT; $i++) {
        $MX = -99999.0; $OF = $i * $NT
        for ($j = 0; $j -lt $NT; $j++) {
            $AM[$i,$j] = ([int][Math]::Round($FW[$OF]) - 127) / $S2
            if ($AM[$i,$j] -gt $MX) { $MX = $AM[$i,$j] }
            $OF++
        }
        $SM = 0.0
        for ($j = 0; $j -lt $NT; $j++) {
            $AM[$i,$j] = [Math]::Exp($AM[$i,$j] - $MX); $SM += $AM[$i,$j]
        }
        for ($j = 0; $j -lt $NT; $j++) { $AM[$i,$j] /= $SM }
        $O = 0.0
        for ($j = 0; $j -lt $NT; $j++) { $O += $AM[$i,$j] * $VV[$j] }
        $OP[$i] = $O
    }

    $ER = 0.0
    for ($i = 0; $i -lt $NT; $i++) {
        $D = $OP[$i] - $TG[$i]/$MV; $ES[$i] = $D; $ER += $D*$D
    }

    Write-Host "`nEpoch ${ep}:"
    Write-Host "  Inputs:  $($IN -join ', ')"
    Write-Host "  Targets: $($TG -join ', ')"
    Write-Host "  VV:      $($VV | ForEach-Object { '{0:F3}' -f $_ } | Join-String -Separator ', ')"
    Write-Host "  OP:      $($OP | ForEach-Object { '{0:F3}' -f $_ } | Join-String -Separator ', ')"
    Write-Host "  ES:      $($ES | ForEach-Object { '{0:F3}' -f $_ } | Join-String -Separator ', ')"

    $maxDW = 0.0
    for ($j = 0; $j -lt $NT; $j++) {
        for ($i = 0; $i -lt $NT; $i++) {
            $DA = $ES[$i] * ($VV[$j] - $OP[$i])
            $DW = ($DA / $S2) * $L2
            if ([Math]::Abs($DW) -gt $maxDW) { $maxDW = [Math]::Abs($DW) }
        }
    }
    Write-Host "  Max DW = $([Math]::Round($maxDW, 3))"
}
