@echo off
cd /d "%~dp0"
set "engine=.tools\Godot_v4.5.1-stable_win64"
if not exist "%engine%.exe" (
  echo Please run setup.ps1 first. See README.md.
  pause
  exit /b 1
)
if not exist "app\.godot\imported\*.scn" (
  "%engine%_console.exe" --headless --path app --import
  if errorlevel 1 exit /b 1
)
start "" "%engine%.exe" --path app

