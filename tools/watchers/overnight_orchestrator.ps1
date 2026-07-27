$ErrorActionPreference = 'Continue'
$root = if($PSScriptRoot){$PSScriptRoot}else{(Get-Location).Path}
while($root -and -not (Test-Path (Join-Path $root 'setup_project_paths.m'))){$parent=Split-Path -Parent $root; if($parent -eq $root){break}; $root=$parent}
$o    = Join-Path $root 'output'
$wlog = Join-Path $o 'overnight_orchestrator.log'
function L($m){ Add-Content -LiteralPath $wlog -Value ("{0}  {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m) }
function ML(){ [System.Runtime.InteropServices.Marshal]::GetActiveObject("Matlab.Application") }

$advDone = Join-Path $o 'adv_0624_DONE.flag'
$advFail = Join-Path $o 'adv_0624_FAIL.flag'
$started = Join-Path $o 'overnight_STARTED.flag'

L "orchestrator started; waiting for adv_0624_DONE.flag"
$el = 0
while (-not (Test-Path $advDone)) {
    Start-Sleep -Seconds 90; $el += 1.5
    if (Test-Path $advFail) { L "adv FAIL; abort"; exit 1 }
    if ($el -ge 600) { L "timeout waiting adv; abort"; exit 1 }
}
if (Test-Path $started) { L "already started; exit"; exit 0 }
Set-Content -LiteralPath $started -Value '1'
L "adv DONE after ~$el min"

# 1) 汇总对抗批
try { $ml = ML; $ml.Execute("cd('$root'); clear functions") | Out-Null
      $ml.Execute("summarize_rebatch_0624('output\adv_0624_index.csv','output\adv_0624_summary.csv')") | Out-Null
      L "adv summary done" } catch { L ("ERR adv summary: " + $_.Exception.Message) }

# 2) 诚实重算(随机+对抗 全量, 含对抗 A1)
try { & (Join-Path $root 'honest_summary.ps1') | Out-Null; L "honest_summary (post-adv) done" } catch { L ("ERR honest: " + $_.Exception.Message) }

# 3) ADP 安全闸
$adpOk = $false
try { $ml = ML; $r = $ml.Execute("adp_smoke_check")
      L ("adp smoke output: " + ($r -replace '\s+',' '))
      if ($r -match 'ADP_SMOKE_OK') { $adpOk = $true } } catch { L ("ERR adp smoke: " + $_.Exception.Message) }

# 4) ADP 重评估(过闸才跑; timer 异步, 轮询其 DONE)
if ($adpOk) {
    L "ADP smoke OK -> launching run_adp_eval_0624(30) via timer"
    try { $ml = ML
          $lc = "if exist('t_adp','var')&&isa(t_adp,'timer'); try;stop(t_adp);delete(t_adp);catch;end; end; " +
                "t_adp=timer('StartDelay',2,'ExecutionMode','singleShot','BusyMode','drop','TimerFcn',@(~,~) run_adp_eval_0624(30)); start(t_adp);"
          $ml.Execute("cd('$root'); $lc") | Out-Null } catch { L ("ERR adp launch: " + $_.Exception.Message) }
    $adpDone = Join-Path $o 'adpeval_0624_DONE.flag'
    $adpFail = Join-Path $o 'adpeval_0624_FAIL.flag'
    $e2 = 0; $started2 = $false
    while (-not (Test-Path $adpDone)) {
        Start-Sleep -Seconds 90; $e2 += 1.5
        if (Test-Path $adpFail) { L "adp eval FAIL flag"; break }
        if ($e2 -ge 480) { L "timeout waiting adp eval"; break }
    }
    if (Test-Path $adpDone) {
        L "adp eval DONE after ~$e2 min"
        try { $ml = ML; $ml.Execute("cd('$root'); clear functions") | Out-Null
              $ml.Execute("summarize_rebatch_0624('output\adpeval_0624_index.csv','output\adpeval_0624_summary.csv')") | Out-Null
              L "adp summary done" } catch { L ("ERR adp summary: " + $_.Exception.Message) }
        try { & (Join-Path $root 'honest_summary.ps1') | Out-Null; L "honest_summary (post-adp) done" } catch { L ("ERR honest2: " + $_.Exception.Message) }
    }
} else { L "ADP smoke not OK -> skip ADP eval" }

Set-Content -LiteralPath (Join-Path $o 'overnight_DONE.flag') -Value 'done'
L "orchestrator finished"
