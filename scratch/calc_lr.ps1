$s = 50.0; $l = 1000.0
Write-Host "Current (S2=50, L2=1000):"
Write-Host "  DW for DA=0.1:      $($da = 0.1; $da / $s * $l)"
Write-Host "  Delta z (logit):    $($da * $l / ($s * $s))"

$l2_new = 4000.0
Write-Host "`nWith L2=4000:"
Write-Host "  DW for DA=0.1:      $($da / $s * $l2_new)"
Write-Host "  Delta z (logit):    $($da * $l2_new / ($s * $s))"

$s_new = 25.0; $l_new = 2500.0
Write-Host "`nWith S2=25, L2=2500:"
Write-Host "  DW for DA=0.1:      $($da / $s_new * $l_new)"
Write-Host "  Delta z (logit):    $($da * $l_new / ($s_new * $s_new))"
