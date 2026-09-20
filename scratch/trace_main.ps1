# trace_main.ps1 — Exact simulation of current main.bas
param(
    [double]$LR = 10,
    [double]$L2 = 1000,
    [double]$S2 = 50,
    [int]$Epochs = 20,
    [int]$Seed = 42
)

$NT = 4; $MV = 99; $SV = $MV * 64
$rng = [System.Random]::new($Seed)
$MS = 2 * $NT * $NT
$FW = [double[]]::new($MS)
# Initialize weights randomly (0 to 255)
for ($k = 0; $k -lt $MS; $k++) { $FW[$k] = $rng.Next(256) }

$IN = [double[]]::new($NT); $TG = [double[]]::new($NT)
$VV = [double[]]::new($NT); $AM = [double[,]]::new($NT,$NT); $OP = [double[]]::new($NT)
$ES = [double[]]::new($NT); $EV = [double[]]::new($NT)

Write-Host "Simulating main.bas with LR=$LR, L2=$L2, S2=$S2"

for ($ep = 1; $ep -le $Epochs; $ep++) {
    for ($i = 0; $i -lt $NT; $i++) { $IN[$i] = $rng.Next($MV) }
    for ($i = 0; $i -lt $NT-1; $i++) { $TG[$i] = $IN[$i+1] }
    $TG[$NT-1] = $IN[0]

    # Module 4000: Value Projection
    for ($i = 0; $i -lt $NT; $i++) {
        $V = 0.0; $OF = $i
        for ($j = 0; $j -lt $NT; $j++) {
            $W3 = [int][Math]::Round($FW[$NT*$NT + $OF]) - 127
            $V += $IN[$j] * $W3
            $OF += $NT
        }
        $VV[$i] = $V / $SV
    }

    # Module 5000: Attention + Softmax
    for ($i = 0; $i -lt $NT; $i++) {
        $MX = -99999.0; $OF = $i * $NT
        for ($j = 0; $j -lt $NT; $j++) {
            $W1 = [int][Math]::Round($FW[$OF]) - 127
            $AM[$i,$j] = $W1 / $S2
            if ($AM[$i,$j] -gt $MX) { $MX = $AM[$i,$j] }
            $OF++
        }
        $SM = 0.0
        for ($j = 0; $j -lt $NT; $j++) {
            $AM[$i,$j] = [Math]::Exp($AM[$i,$j] - $MX)
            $SM += $AM[$i,$j]
        }
        for ($j = 0; $j -lt $NT; $j++) {
            $AM[$i,$j] = $AM[$i,$j] / $SM
        }

        $O = 0.0
        for ($j = 0; $j -lt $NT; $j++) {
            $O += $AM[$i,$j] * $VV[$j]
        }
        $OP[$i] = $O
    }

    # Module 6000: Loss
    $ER = 0.0
    for ($i = 0; $i -lt $NT; $i++) {
        $T1 = $TG[$i] / $MV
        $D = $OP[$i] - $T1
        $ES[$i] = $D
        $ER += $D * $D
    }

    # Module 7000: Backprop
    for ($j = 0; $j -lt $NT; $j++) {
        $EV[$j] = 0.0
        for ($i = 0; $i -lt $NT; $i++) {
            $EV[$j] += $AM[$i,$j] * $ES[$i]
        }
    }

    $XV = 0.0; $XR = 0.0
    for ($j = 0; $j -lt $NT; $j++) {
        $OF = $j
        $E = $EV[$j]
        for ($i = 0; $i -lt $NT; $i++) {
            $OT = $OF
            $OV = $OF + $NT * $NT

            $DV = ($E * $IN[$i] / $SV) * $LR
            if ([Math]::Abs($DV) -gt $XV) { $XV = [Math]::Abs($DV) }
            $FW[$OV] -= $DV
            if ($FW[$OV] -lt 0) { $FW[$OV] = 0 }
            if ($FW[$OV] -gt 255) { $FW[$OV] = 255 }

            $DA = $ES[$i] * ($VV[$j] - $OP[$i])
            $DW = ($DA / $S2) * $L2
            if ([Math]::Abs($DW) -gt $XR) { $XR = [Math]::Abs($DW) }
            $FW[$OT] -= $DW
            if ($FW[$OT] -lt 0) { $FW[$OT] = 0 }
            if ($FW[$OT] -gt 255) { $FW[$OT] = 255 }

            $OF += $NT
        }
    }

    Write-Host ("`nEpoch {0}: Loss={1:F4}  XR={2:F2}  XV={3:F2}" -f $ep, $ER, $XR, $XV)
    Write-Host "Raw WR weights (PEEK - 127):"
    for ($i = 0; $i -lt $NT; $i++) {
        $r = "  Row ${i}: "
        for ($j = 0; $j -lt $NT; $j++) {
            $w = [int][Math]::Round($FW[$i*$NT + $j]) - 127
            $r += "{0,5}" -f $w
        }
        Write-Host $r
    }
    Write-Host "Attention AM (percentage displayed on C64):"
    for ($i = 0; $i -lt $NT; $i++) {
        $r = "  Row ${i}: "
        for ($j = 0; $j -lt $NT; $j++) {
            $pct = [int][Math]::Floor($AM[$i,$j] * 100)
            $r += "{0,4}" -f $pct
        }
        Write-Host $r
    }
}
