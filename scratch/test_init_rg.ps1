# test_init_rg.ps1
param(
    [double]$LR = 10,
    [double]$L2 = 1000,
    [double]$S2 = 50,
    [int]$RG = 1,
    [int]$Epochs = 20,
    [int]$Seed = 42
)

$NT = 4; $MV = 99; $SV = $MV * 64
$rng = [System.Random]::new($Seed)
$MS = 2 * $NT * $NT
$FW = [double[]]::new($MS)

# Centered initialization for WR: 127 +/- 16
for ($k = 0; $k -lt $NT*$NT; $k++) {
    $FW[$k] = 127 + $rng.Next(-16, 17)
}
# Random WV:
for ($k = $NT*$NT; $k -lt $MS; $k++) {
    $FW[$k] = $rng.Next(256)
}

$IN = [double[]]::new($NT); $TG = [double[]]::new($NT)
$VV = [double[]]::new($NT); $AM = [double[,]]::new($NT,$NT); $OP = [double[]]::new($NT)
$ES = [double[]]::new($NT); $EV = [double[]]::new($NT)

Write-Host "Simulating Centered Init (127 +/- 16) with RG=$RG"

for ($ep = 1; $ep -le $Epochs; $ep++) {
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

    for ($j = 0; $j -lt $NT; $j++) {
        $EV[$j] = 0.0
        for ($i = 0; $i -lt $NT; $i++) { $EV[$j] += $AM[$i,$j] * $ES[$i] }
    }

    for ($j = 0; $j -lt $NT; $j++) {
        $OF = $j; $E = $EV[$j]
        for ($i = 0; $i -lt $NT; $i++) {
            $OT = $OF; $OV = $OF + $NT*$NT
            $DV = ($E * $IN[$i] / $SV) * $LR
            if ($RG -eq 1 -and $DV -gt 15) { $DV = 15 }
            if ($RG -eq 1 -and $DV -lt -15) { $DV = -15 }
            $FW[$OV] -= $DV
            if ($FW[$OV] -lt 0) { $FW[$OV] = 0 }
            if ($FW[$OV] -gt 255) { $FW[$OV] = 255 }

            $DA = $ES[$i] * ($VV[$j] - $OP[$i])
            $DW = ($DA / $S2) * $L2
            if ($RG -eq 1 -and $DW -gt 15) { $DW = 15 }
            if ($RG -eq 1 -and $DW -lt -15) { $DW = -15 }
            $FW[$OT] -= $DW
            if ($FW[$OT] -lt 0) { $FW[$OT] = 0 }
            if ($FW[$OT] -gt 255) { $FW[$OT] = 255 }
            $OF += $NT
        }
    }

    if ($ep -le 5 -or $ep -eq 10 -or $ep -eq 20) {
        Write-Host "Epoch $ep (Loss=$([Math]::Round($ER,3))):"
        for ($i = 0; $i -lt $NT; $i++) {
            $r = "  Row ${i}: "
            for ($j = 0; $j -lt $NT; $j++) {
                $pct = [int][Math]::Floor($AM[$i,$j] * 100)
                $r += "{0,4}" -f $pct
            }
            Write-Host $r
        }
    }
}
