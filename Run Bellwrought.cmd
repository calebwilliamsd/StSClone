@echo off
setlocal
set "GODOT_EXE=C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_EXE%" (
  echo Godot 4.7.2 was not found at %GODOT_EXE%.
  echo See README.md for the official download and launch command.
  pause
  exit /b 1
)
if not exist "%~dp0godot\.godot\global_script_class_cache.cfg" call :import_project
if errorlevel 1 exit /b 1
if not exist "%~dp0godot\.godot\imported\drowned_carillon.png-*.ctex" call :import_project
if errorlevel 1 exit /b 1
start "" "%GODOT_EXE%" --path "%~dp0godot" %*
exit /b 0

:import_project
"C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path "%~dp0godot" --editor --import
exit /b %errorlevel%
