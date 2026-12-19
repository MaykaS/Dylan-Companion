$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot/.."
$compiler = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $compiler /nologo /target:winexe /out:.tools\WindowFixture.exe tests\WindowFixture.cs
if ($LASTEXITCODE) { throw 'Fixture compile failed' }
$log = & .\.tools\Godot_v4.5.1-stable_win64_console.exe --path app --script ../tests/windows.gd --quit-after 1600 2>&1
$log
if ($LASTEXITCODE -or ($log -match 'ERROR|Assertion failed') -or !($log -match 'PASS window perch')) { throw 'Window integration test failed' }
