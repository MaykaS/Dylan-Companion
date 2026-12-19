$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
New-Item -ItemType Directory -Force .tools | Out-Null
$engine = '.\.tools\Godot_v4.5.1-stable_win64_console.exe'
if (!(Test-Path $engine)) {
    curl.exe -fL https://github.com/godotengine/godot/releases/download/4.5.1-stable/Godot_v4.5.1-stable_win64.exe.zip -o .tools/g.zip
    if ($LASTEXITCODE -or (Get-FileHash .tools/g.zip).Hash -ne 'DEFCCC78669E644861B4247626B01AE362CD9F23975EDF19C8BFD2EB1F6A1783') { throw 'Godot archive failed verification' }
    Expand-Archive .tools/g.zip .tools -Force
}
& $engine --headless --path app --import
if ($LASTEXITCODE) { throw 'Import failed' }
$compiler = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (Test-Path $compiler) {
    foreach ($helper in 'QuietProbe','BatteryProbe','WindowBridge') {
        & $compiler /nologo /target:winexe "/out:.tools\$helper.exe" "tools\$helper.cs"
        if ($LASTEXITCODE) { Write-Warning "Optional $helper unavailable." }
    }
}
