$ErrorActionPreference = 'Continue'
# Waits for the 100-run chain to finish, then auto-produces the 100-run two-subset summary.
# Safe: only reads meta.json + runs a summary script. Does NOT touch shared MATLAB source or run experiments.
$root = if($PSScriptRoot){$PSScriptRoot}else{(Get-Location).Path}
while($root -and -not (Test-Path (Join-Path $root 'setup_project_paths.m'))){$parent=Split-Path -Parent $root; if($parent -eq $root){break}; $root=$parent}
$o = Join-Path $root 'output'
$log = Join-Path $o 'post_chain_orchestrator.log'
function L($m){ Add-Content -LiteralPath $log -Value ("{0}  {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m) }
$doneFlag = Join-Path $o 'final100_chain_DONE.flag'
$outFlag  = Join-Path $o 'post_chain_summary_DONE.flag'

L "post-chain orchestrator started; waiting for final100_chain_DONE.flag"
$elapsedMin = 0
while (-not (Test-Path $doneFlag)) {
    Start-Sleep -Seconds 300   # 5 min poll (chain ~1 day; cache-irrelevant, detached process)
    $elapsedMin += 5
    if ($elapsedMin -ge 2160) { L "timeout (36h) waiting for chain; abort"; exit 1 }  # safety cap
}
L "final100_chain_DONE detected after ~$elapsedMin min; running 100-run two-subset summary"

try {
    $res = & (Join-Path $root 'honest_summary_2subset_live.ps1')
    L ("summary result: " + ($res -join ' '))
} catch {
    L ("ERR summary: " + $_.Exception.Message)
}

Set-Content -LiteralPath $outFlag -Value 'done'
L "post-chain orchestrator finished (honest_2subset_n100.csv ready for number swap)"
