$ErrorActionPreference = 'Continue'
$root = if($PSScriptRoot){$PSScriptRoot}else{(Get-Location).Path}
while($root -and -not (Test-Path (Join-Path $root 'setup_project_paths.m'))){$parent=Split-Path -Parent $root; if($parent -eq $root){break}; $root=$parent}
$o = Join-Path $root 'output'
$done = Join-Path $o 'sweep_0624_DONE.flag'
$fail = Join-Path $o 'sweep_0624_FAIL.flag'
$wlog = Join-Path $o 'sweep_watcher.log'
function L($m){ Add-Content -LiteralPath $wlog -Value ("{0}  {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m) }
L "sweep watcher started"
$el = 0
while (-not (Test-Path $done)) {
    Start-Sleep -Seconds 90; $el += 1.5
    if (Test-Path $fail) { L "sweep FAIL"; exit 1 }
    if ($el -ge 480) { L "timeout"; exit 1 }
}
L "sweep DONE after ~$el min"
exit 0
