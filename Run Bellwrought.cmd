@echo off
setlocal
set "GODOT_EXE=C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_EXE%" (
  echo Godot 4.7.2 was not found at %GODOT_EXE%.
  echo See README.md for the official download and launch command.
  pause
  exit /b 1
)
start "" "%GODOT_EXE%" --path "%~dp0godot"
