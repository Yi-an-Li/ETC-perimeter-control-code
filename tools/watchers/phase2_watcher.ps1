$ErrorActionPreference = 'Continue'
$root = if($PSScriptRoot){$PSScriptRoot}else{Split-Path -Parent $MyInvocation.MyCommand.Path}
while($root -and -not (Test-Path (Join-Path $root 'setup_project_paths.m'))){$parent=Split-Path -Parent $root; if($parent -eq $root){break}; $root=$parent}
$out  = Join-Path $root 'output'
$done = Join-Path $out 'rebatch_0624_DONE.flag'
$started = Join-Path $out 'phase2_STARTED.flag'
$wlog = Join-Path $out 'phase2_watcher.log'
function wlog($m){ Add-Content -LiteralPath $wlog -Value ("{0}  {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m) }

wlog "watcher started; waiting for rebatch_0624_DONE.flag"
# 等主批完成：只读文件标志，不触碰 COM（避免与主批争用 MATLAB）
$maxWaitMin = 600
$elapsed = 0
while (-not (Test-Path $done)) {
    Start-Sleep -Seconds 90
    $elapsed += 1.5
    if (Test-Path (Join-Path $out 'rebatch_0624_FAIL.flag')) { wlog "rebatch FAIL flag seen; aborting phase2"; exit 1 }
    if ($elapsed -ge $maxWaitMin) { wlog "timeout waiting for DONE; abort"; exit 1 }
}
if (Test-Path $started) { wlog "phase2 already started earlier; exit"; exit 0 }
Set-Content -LiteralPath $started -Value '1'
wlog "DONE detected after ~$elapsed min; attaching MATLAB via COM"

try {
    $ml = [System.Runtime.InteropServices.Marshal]::GetActiveObject("Matlab.Application")
    $ml.Execute("cd('$root'); clear functions") | Out-Null

    # (1) 主批(#0/#2)汇总表
    $cc0 = $ml.Execute("checkcode('summarize_rebatch_0624.m')")
    wlog "checkcode summarize: [$cc0]"
    $r0 = $ml.Execute("summarize_rebatch_0624")
    wlog "summarize_rebatch_0624 ran"

    # (2) #1 间歇/突发
    $cc1 = $ml.Execute("checkcode('run_intermittent_0624.m')")
    wlog "checkcode intermittent: [$cc1]"
    wlog "launching run_intermittent_0624(30) ... (~1.2h)"
    $r1 = $ml.Execute("run_intermittent_0624(30)")
    wlog "run_intermittent_0624 finished"
} catch {
    wlog ("ERROR: " + $_.Exception.Message)
}
wlog "phase2 watcher finished"
