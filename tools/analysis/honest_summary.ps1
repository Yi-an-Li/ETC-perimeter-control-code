$ErrorActionPreference = 'Continue'
$root = if($PSScriptRoot){$PSScriptRoot}else{(Get-Location).Path}
while($root -and -not (Test-Path (Join-Path $root 'setup_project_paths.m'))){$parent=Split-Path -Parent $root; if($parent -eq $root){break}; $root=$parent}
$o = Join-Path $root 'output'
$outcsv = Join-Path $o 'honest_summary_0624.csv'

# Classify each scenario dir by which batch index lists it (tag gives attack/config/bin).
# This avoids timestamp-based misclassification (intermittent / old experiments).
$batches = @{
    '1random'      = 'rebatch_0624_index.csv'
    '2adversarial' = 'adv_0624_index.csv'
    '3adp_random'  = 'adpeval_0624_index.csv'
}
$rows = foreach($bk in $batches.Keys){
    $idx = Join-Path $o $batches[$bk]
    if(-not (Test-Path $idx)){ continue }
    foreach($e in (Import-Csv $idx)){
        $tag = $e.tag; $dir = $e.dir
        if($tag -match '^BASE_'){ continue }
        if($tag -notmatch '^(A\d)_(.+)_bin(\d+)_([\d.]+)-([\d.]+)$'){ continue }
        $atk = $matches[1]; $cfg = $matches[2]; $intensity = [double]$matches[5]
        if(-not (Test-Path $dir)){ continue }
        $metas = Get-ChildItem $dir -Filter '*_meta.json' | Where-Object { $_.Name -match '^\d+_meta\.json$' }
        if(-not $metas){ continue }
        $costs=@(); $rls=@(); $nc=0
        foreach($mf in $metas){
            try { $m = Get-Content $mf.FullName -Raw | ConvertFrom-Json } catch { continue }
            if([int]$m.converged_flag -eq 1){ $nc++; $costs+=[double]$m.cost_tot_all; if($null -ne $m.Rloss_all -and $m.Rloss_all -ne 'NaN'){ $rls+=[double]$m.Rloss_all } }
        }
        $n=$metas.Count
        [pscustomobject]@{
            batch=$bk; attack=$(if($atk -eq 'A1'){'A1_InfoLoss'}else{'A2_Cyber'}); cfg=$cfg; intensity=$intensity;
            n=$n; n_conv=$nc; conv_rate=[math]::Round($nc/$n,3);
            cost_conv = if($nc){[math]::Round(($costs|Measure-Object -Average).Average)}else{$null};
            Rloss_conv = if($rls.Count){[math]::Round(($rls|Measure-Object -Average).Average)}else{$null};
            status = if($nc -eq 0){'GRIDLOCK'} elseif($nc -lt $n){'partial'} else{'ok'}
        }
    }
}
$rows = $rows | Sort-Object attack, cfg, batch, intensity
$rows | Export-Csv -LiteralPath $outcsv -NoTypeInformation -Encoding UTF8
"[OK] honest summary -> honest_summary_0624.csv  ($($rows.Count) scenarios)"
