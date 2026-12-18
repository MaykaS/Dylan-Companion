$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot/.."
$engine = '.\.tools\Godot_v4.5.1-stable_win64_console.exe'
if (!(Test-Path $engine)) { throw 'Install the portable Godot tools first.' }
& $engine --headless --path app --import
if ($LASTEXITCODE) { throw 'Import failed' }
$log = & $engine --path app --quit-after 1800 -- --test 2>&1
$log
if ($LASTEXITCODE -or ($log -match 'ERROR|Assertion failed') -or !($log -match 'PASS preview')) { throw 'Preview smoke test failed' }
