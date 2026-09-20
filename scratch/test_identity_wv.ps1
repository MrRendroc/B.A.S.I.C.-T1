# test_identity_wv.ps1
param(
    [double]$L1 = 0,      # Value LR
    [double]$L2 = 1000,   # Routing LR
    [double]$S2 = 50,
    [double]$GS = 10,
    [int]$Epochs = 100,
    [int]$Seed = 42
)

$NT = 4; $MV = 99; $SR = 1
$SV = $MV * 64
$rng = [System.Random]::new($Seed)

$MS = 2 * $NT * $NT
$FW = [double[]]::new($MS)

# Random WR (routing)
for ($k = 0; $k -lt $NT*$NT; $k++) { $FW[$k] = $rng.Next(256) }

# IDENTITY WV (Value): W3 = 64 on diagonal (since SV = MV*64, (IN * 64) / (MV*64) = IN/MV)
# PEEK = 127 + 64 = 191 on diagonal, 127 (signed 0) off-diagonal
for ($i = 0; $i -lt $NT; $i++) {
    for ($j = 0; $j -lt $NT; $j++) {
        $idx = $NT*$NT + $j*$NT + $i
        if ($i -eq $j) {
            $FW[$idx] = 127 + 64  # 191
        } else {
            $FW[$idx] = 127       # 0
        }
    }
}

$IN = [double[]]::new($NT); $TG = [double[]]::new($NT)
$VV = [double[]]::new($NT); $AM = [double[,]]::new($NT,$NT); $OP = [double[]]::new($NT)
$ES = [double[]]::new($NT); $EV = [double[]]::new($NT)

Write-Host "=== TEST WITH IDENTITY WV ==="
Write-Host "L1=$L1 (Value LR), L2=$L2 (Routing LR), S2=$S2, GS=$GS"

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

    # Updates
    for ($j = 0; $j -lt $NT; $j++) {
        $OF = $j; $E = $EV[$j]
        for ($i = 0; $i -lt $NT; $i++) {
            $OT = $OF; $OV = $OF + $NT*$NT
            $DV = ($E * $IN[$i] / $SV) * $L1
            $FW[$OV] -= $DV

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

    if ($ep % 10 -eq 0 -or $ep -eq 1) {
        Write-Host ("EP {0,3}: Loss={1,7:F4}  Attn={2}/4" -f $ep, $ER, $correct)
        for ($i = 0; $i -lt $NT; $i++) {
            $row = "  "
            for ($j = 0; $j -lt $NT; $j++) { $row += "{0,4:0}" -f [int]($AM[$i,$j]*100) }
            $row += "   <- want col $((($i+1)%$NT))"
            Write-Host $row
        }
    }
}
