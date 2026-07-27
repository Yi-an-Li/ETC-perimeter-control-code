$ErrorActionPreference = 'Continue'
# Two-subset honest summary: convergent vs DIVERGENT analyzed SEPARATELY (never merged, never dropped).
# Reads the *_n30 backup index files so it reports the 30-run validation data while the 100-run chain runs.
$root = if($PSScriptRoot){$PSScriptRoot}else{(Get-Location).Path}
while($root -and -not (Test-Path (Join-Path $root 'setup_project_paths.m'))){$parent=Split-Path -Parent $root; if($parent -eq $root){break}; $root=$parent}
$o = Join-Path $root 'output'
$outcsv = Join-Path $o 'honest_2subset_n30.csv'
$batches = @{
    '1random'      = 'rebatch_0624_index_n30.csv'
    '2adversarial' = 'adv_0624_index_n30.csv'
    '3adp_random'  = 'adpeval_0624_index_n30.csv'
}
function Stat($a){ if($a.Count){ ($a | Measure-Object -Average -Maximum -Minimum) } else { $null } }
function Median($a){ if(-not $a.Count){return $null}; $s=$a|Sort-Object; $n=$s.Count; if($n%2){$s[[int](($n-1)/2)]}else{[math]::Round((($s[$n/2-1]+$s[$n/2])/2),0)} }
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
        $cc=@(); $cr=@(); $dc=@(); $dr=@()   # conv cost/Rloss, div cost/Rloss
        $trg=@(); $eff=@(); $ie=@(); $iw=@()  # comm counts over ALL runs
        foreach($mf in $metas){
            try { $m = Get-Content $mf.FullName -Raw | ConvertFrom-Json } catch { continue }
            $cost=[double]$m.cost_tot_all
            $rl = $null; if($null -ne $m.Rloss_all -and $m.Rloss_all -ne 'NaN'){ $rl=[double]$m.Rloss_all }
            if([int]$m.converged_flag -eq 1){ $cc+=$cost; if($null -ne $rl){$cr+=$rl} }
            else                            { $dc+=$cost; if($null -ne $rl){$dr+=$rl} }
            if($null -ne $m.N_trig){$trg+=[double]$m.N_trig}
            if($null -ne $m.N_eff){$eff+=[double]$m.N_eff}
            if($null -ne $m.Ieff_all){$ie+=[double]$m.Ieff_all}
            if($null -ne $m.Iwaste_all){$iw+=[double]$m.Iwaste_all}
        }
        $n=$metas.Count; $nc=$cc.Count; $nd=$dc.Count
        $csC=Stat $cc; $csR=Stat $cr; $dsC=Stat $dc; $dsR=Stat $dr
        function Avg($a){ if($a.Count){[math]::Round((($a|Measure-Object -Average).Average),0)}else{''} }
        [pscustomobject]@{
            attack=$(if($atk -eq 'A1'){'A1'}else{'A2'}); cfg=$cfg; batch=$bk; intensity=$intensity; n=$n;
            n_conv=$nc; conv_rate=[math]::Round($nc/$n,3);
            cost_conv=if($csC){[math]::Round($csC.Average)}else{''};
            Rloss_conv=if($csR){[math]::Round($csR.Average)}else{''};
            n_div=$nd;
            cost_div_mean=if($dsC){[math]::Round($dsC.Average)}else{''};
            cost_div_med =if($dsC){Median $dc}else{''};
            cost_div_max =if($dsC){[math]::Round($dsC.Maximum)}else{''};
            Rloss_div_mean=if($dsR){[math]::Round($dsR.Average)}else{''};
            trig=Avg $trg; eff=Avg $eff; Ieff=Avg $ie; Iwaste=Avg $iw;
        }
    }
}
$rows = $rows | Sort-Object attack, cfg, batch, intensity
$rows | Export-Csv -LiteralPath $outcsv -NoTypeInformation -Encoding UTF8
"[OK] two-subset summary -> honest_2subset_n30.csv  ($($rows.Count) scenarios)"
