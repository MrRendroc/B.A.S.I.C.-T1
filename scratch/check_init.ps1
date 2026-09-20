$rng = [System.Random]::new(42)
for ($row = 0; $row -lt 4; $row++) {
    $w = @(for ($c = 0; $c -lt 4; $c++) { $rng.Next(256) - 127 })
    $mx = ($w | Measure-Object -Maximum).Maximum / 50.0
    $exp = $w | ForEach-Object { [Math]::Exp($_ / 50.0 - $mx) }
    $sum = ($exp | Measure-Object -Sum).Sum
    $pct = $exp | ForEach-Object { [int][Math]::Floor(($_ / $sum) * 100) }
    Write-Host "Init Row ${row} signed weights: $($w -join ', ') -> Attn: $($pct -join ' ')"
}
