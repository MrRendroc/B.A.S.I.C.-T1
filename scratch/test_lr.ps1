# test_lr.ps1 — Test if separate learning rates L1 (for WV) and L2 (for WR) allow attention to learn
param(
    [double]$L1 = 100,    # LR for WV (Value)
    [double]$L2 = 2000,   # LR for WR (Routing)
    [double]$S2 = 50,
    [double]$GS = 10,
    [int]$Epochs = 200,
    [int]$Seed = 42
)

$NT = 4; $MV = 99; $SR = 1
$SV = $MV * 64
$rng = [System.Random]::new($Seed)

$MS = 2 * $NT * $NT
$FW = [double[]]::new($MS)
for ($k = 0; $k -lt $MS; $k++) { $FW[$k] = $rng.Next(256) }

$IN = [double[]]::new($NT); $TG = [double[]]::new($NT)
$VV = [double[]]::new($NT); $AM = [double[,]]::new($NT,$NT); $OP = [double[]]::new($NT)
$ES = [double[]]::new($NT); $EV = [double[]]::new($NT)

Write-Host "Testing L1 (Value LR) = $L1, L2 (Routing LR) = $L2, S2 = $S2, GS = $GS"

for ($ep = 1; $ep -le $Epochs; $ep++) {
    for ($i = 0; $i -lt $NT; $i++) { $IN[$i] = $rng.Next($MV) }
    for ($i = 0; $i -lt $NT-1; $i++) { $TG[$i] = $IN[$i+1] }
    $TG[$NT-1] = $IN[0]

    # Value projection
    for ($i = 0; $i -lt $NT; $i++) {
        $V = 0.0; $OF = $i
        for ($j = 0; $j -lt $NT; $j++) {
            $V += $IN[$j] * ([int][Math]::Round($FW[$NT*$NT + $OF]) - 127)
            $OF += $NT
        }
        $VV[$i] = $V / $SV
    }

    # Attention + softmax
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
    }

    # Output
    for ($i = 0; $i -lt $NT; $i++) {
        $O = 0.0
        for ($j = 0; $j -lt $NT; $j++) { $O += $AM[$i,$j] * $VV[$j] }
        $OP[$i] = $O
    }

    # Loss
    $ER = 0.0
    for ($i = 0; $i -lt $NT; $i++) {
        $D = $OP[$i] - $TG[$i]/$MV; $ES[$i] = $D; $ER += $D*$D
    }

    # EV
    for ($j = 0; $j -lt $NT; $j++) {
        $EV[$j] = 0.0
        for ($i = 0; $i -lt $NT; $i++) { $EV[$j] += $AM[$i,$j] * $ES[$i] }
    }

    # Updates with separate L1 and L2
    for ($j = 0; $j -lt $NT; $j++) {
        $OF = $j; $E = $EV[$j]
        for ($i = 0; $i -lt $NT; $i++) {
            $OT = $OF; $OV = $OF + $NT*$NT
            $DV = ($E * $IN[$i] / $SV) * $L1
            $FW[$OV] -= $DV
            if ($FW[$OV] -lt 0) { $FW[$OV] = 0 }
            if ($FW[$OV] -gt 255) { $FW[$OV] = 255 }

            $DA = $ES[$i] * ($VV[$j] - $OP[$i])
            $DW = ($DA / ($GS * $SR)) * $L2
            $FW[$OT] -= $DW
            if ($FW[$OT] -lt 0) { $FW[$OT] = 0 }
            if ($FW[$OT] -gt 255) { $FW[$OT] = 255 }
            $OF += $NT
        }
    }

    # Count correct attention
    $correct = 0
    for ($i = 0; $i -lt $NT; $i++) {
        $maxCol = 0; $maxVal = $AM[$i,0]
        for ($j = 1; $j -lt $NT; $j++) {
            if ($AM[$i,$j] -gt $maxVal) { $maxVal = $AM[$i,$j]; $maxCol = $j }
        }
        if ($maxCol -eq (($i + 1) % $NT)) { $correct++ }
    }

    if ($ep % 25 -eq 0 -or $ep -eq 1) {
        Write-Host ("EP {0,3}: Loss={1,7:F4}  Attn={2}/4" -f $ep, $ER, $correct)
        for ($i = 0; $i -lt $NT; $i++) {
            $row = "  "
            for ($j = 0; $j -lt $NT; $j++) { $row += "{0,4:0}" -f [int]($AM[$i,$j]*100) }
            $row += "   <- want col $((($i+1)%$NT))"
            Write-Host $row
        }
    }
}
