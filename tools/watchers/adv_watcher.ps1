$ErrorActionPreference = 'Continue'
$root = if($PSScriptRoot){$PSScriptRoot}else{Split-Path -Parent $MyInvocation.MyCommand.Path}
while($root -and -not (Test-Path (Join-Path $root 'setup_project_paths.m'))){$parent=Split-Path -Parent $root; if($parent -eq $root){break}; $root=$parent}
$out  = Join-Path $root 'output'
$done = Join-Path $out 'adv_0624_DONE.flag'
$fail = Join-Path $out 'adv_0624_FAIL.flag'
$started = Join-Path $out 'adv_phase2_STARTED.flag'
$wlog = Join-Path $out 'adv_phase2_watcher.log'
function wlog($m){ Add-Content -LiteralPath $wlog -Value ("{0}  {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m) }

wlog "adv watcher started; waiting for adv_0624_DONE.flag"
$elapsed = 0
while (-not (Test-Path $done)) {
    Start-Sleep -Seconds 90
    $elapsed += 1.5
    if (Test-Path $fail) { wlog "adv FAIL flag seen; aborting"; exit 1 }
    if ($elapsed -ge 600) { wlog "timeout; abort"; exit 1 }
}
if (Test-Path $started) { wlog "already started; exit"; exit 0 }
Set-Content -LiteralPath $started -Value '1'
wlog "DONE detected after ~$elapsed min; attaching MATLAB via COM to summarize"
try {
    $ml = [System.Runtime.InteropServices.Marshal]::GetActiveObject("Matlab.Application")
    $ml.Execute("cd('$root'); clear functions") | Out-Null
    $r = $ml.Execute("summarize_rebatch_0624('output\adv_0624_index.csv','output\adv_0624_summary.csv')")
    wlog "summarize adv ran"
} catch {
    wlog ("ERROR: " + $_.Exception.Message)
}
wlog "adv watcher finished"
