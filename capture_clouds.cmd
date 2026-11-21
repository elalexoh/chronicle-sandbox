@echo off
setlocal EnableDelayedExpansion

set "GODOT_BIN="
if exist "%~dp0.godot_path" (
    set /p GODOT_BIN=<"%~dp0.godot_path"
)
if not defined GODOT_BIN (
    if exist "C:\Users\alexa\Desktop\Godot_v4.7.2-stable_win64_console.exe" (
        set "GODOT_BIN=C:\Users\alexa\Desktop\Godot_v4.7.2-stable_win64_console.exe"
    )
)

echo Capturando pantallas comparativas de nubes Anime / Ghibli...
"%GODOT_BIN%" --path game -s res://src/scenes/capture_clouds_comparison.gd
