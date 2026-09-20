1..10 | ForEach-Object {
    $seed = $_
    $rng = [System.Random]::new($seed)
    for ($r = 0; $r -lt 4; $r++) {
        $w = @(for ($c = 0; $c -lt 4; $c++) { $rng.Next(256) - 127 })
        $mx = ($w | Measure-Object -Maximum).Maximum / 50.0
        $exp = $w | ForEach-Object { [Math]::Exp($_ / 50.0 - $mx) }
        $sum = ($exp | Measure-Object -Sum).Sum
        $pct = $exp | ForEach-Object { [int][Math]::Floor(($_ / $sum) * 100) }
        if ($pct -contains 0) {
            Write-Host "Seed $seed Row ${r}: $($pct -join ' ')  (signed weights: $($w -join ', '))"
        }
    }
}
