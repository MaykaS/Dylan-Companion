$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot/.."
$engine = '.\.tools\Godot_v4.5.1-stable_win64_console.exe'
if (!(Test-Path $engine)) { throw 'Install the portable Godot tools first.' }
& $engine --headless --path app --import
if ($LASTEXITCODE) { throw 'Import failed' }
$motion = & $engine --headless --path app --script ../tests/rest_motion.gd --quit-after 2 2>&1
$motion
if ($LASTEXITCODE -or ($motion -match 'ERROR|Assertion failed') -or !($motion -match 'PASS rest motion')) { throw 'Rest motion test failed' }
$log = & $engine --path app --quit-after 1800 -- --test 2>&1
$log
if ($LASTEXITCODE -or ($log -match 'ERROR|Assertion failed') -or !($log -match 'PASS preview')) { throw 'Preview smoke test failed' }
