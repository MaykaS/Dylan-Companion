$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot/.."
$compiler = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (Test-Path $compiler) {
    & $compiler /nologo /main:ProbeTests /out:.tools\ProbeTests.exe tools\QuietProbe.cs tests\ProbeTests.cs
    if ($LASTEXITCODE) { throw 'Meeting probe test compile failed' }
    & .tools\ProbeTests.exe
    if ($LASTEXITCODE) { throw 'Meeting title tests failed' }
}
$engine = '.\.tools\Godot_v4.5.1-stable_win64_console.exe'
if (!(Test-Path $engine)) { throw 'Install the portable Godot tools first.' }
& $engine --headless --path app --import
if ($LASTEXITCODE) { throw 'Import failed' }
foreach ($suite in 'rest_motion','movement','habits','work_session','battery') {
    $result = & $engine --headless --path app --script "../tests/$suite.gd" --quit-after 2 2>&1
    $result
    if ($LASTEXITCODE -or ($result -match 'ERROR|Assertion failed') -or !($result -match 'PASS')) { throw "$suite failed" }
}
$log = & $engine --path app --quit-after 1800 -- --test 2>&1
$log
if ($LASTEXITCODE -or ($log -match 'ERROR|Assertion failed') -or !($log -match 'PASS preview')) { throw 'Preview smoke test failed' }
