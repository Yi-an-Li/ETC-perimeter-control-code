$ErrorActionPreference = 'Continue'
# [#3-C2] ADP 含噪重训评估的两子集汇总（收敛/发散分开，绝不 pool、绝不封顶）。
# 逻辑与 honest_summary_2subset.ps1 逐字相同，只读 adpeval_noisy_0626 的 index，输出独立 csv。
# 不修改"真值源" honest_summary_2subset.ps1。
$root = if($PSScriptRoot){$PSScriptRoot}else{(Get-Location).Path}
while($root -and -not (Test-Path (Join-Path $root 'setup_project_paths.m'))){$parent=Split-Path -Parent $root; if($parent -eq $root){break}; $root=$parent}
$o = Join-Path $root 'output'
$outcsv = Join-Path $o 'adp_noisy_2subset.csv'
$idx = Join-Path $o 'adpeval_noisy_0626_index_n30.csv'
if(-not (Test-Path $idx)){ $idx = Join-Path $o 'adpeval_noisy_0626_index.csv' }
if(-not (Test-Path $idx)){ "[ERR] 找不到 index：$idx"; exit 1 }
function Stat($a){ if($a.Count){ ($a | Measure-Object -Average -Maximum -Minimum) } else { $null } }
function Median($a){ if(-not $a.Count){return $null}; $s=$a|Sort-Object; $n=$s.Count; if($n%2){$s[[int](($n-1)/2)]}else{[math]::Round((($s[$n/2-1]+$s[$n/2])/2),0)} }
$rows = foreach($e in (Import-Csv $idx)){
    $tag = $e.tag; $dir = $e.dir
    if($tag -match '^BASE_'){ continue }
    if($tag -notmatch '^(A\d)_(.+)_bin(\d+)_([\d.]+)-([\d.]+)$'){ continue }
    $atk = $matches[1]; $cfg = $matches[2]; $intensity = [double]$matches[5]
    if(-not (Test-Path $dir)){ continue }
    $metas = Get-ChildItem $dir -Filter '*_meta.json' | Where-Object { $_.Name -match '^\d+_meta\.json$' }
    if(-not $metas){ continue }
    $cc=@(); $cr=@(); $dc=@(); $dr=@()
    $trg=@(); $eff=@(); $ie=@(); $iw=@()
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
        attack=$(if($atk -eq 'A1'){'A1'}else{'A2'}); cfg=$cfg; intensity=$intensity; n=$n;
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
$rows = $rows | Sort-Object attack, cfg, intensity
$rows | Export-Csv -LiteralPath $outcsv -NoTypeInformation -Encoding UTF8
"[OK] ADP-noisy two-subset -> adp_noisy_2subset.csv  ($($rows.Count) scenarios)"
