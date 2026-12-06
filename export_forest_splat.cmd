@echo off
setlocal EnableDelayedExpansion

set "GODOT_BIN="
if exist "%~dp0.godot_path" (
    set /p GODOT_BIN=<"%~dp0.godot_path"
)

if not defined GODOT_BIN (
    for %%G in (godot4_console.exe godot4.exe godot_console.exe godot.exe) do (
        for /f "delims=" %%P in ('where %%G 2^>nul') do (
            if not defined GODOT_BIN set "GODOT_BIN=%%P"
        )
    )
)

if not defined GODOT_BIN (
    for %%D in (
        "%LOCALAPPDATA%\Programs\Godot"
        "C:\Program Files\Godot"
        "C:\Godot"
        "E:\Godot"
        "%USERPROFILE%\Desktop"
        "%USERPROFILE%\Downloads"
    ) do (
        if exist "%%~D" (
            for /f "delims=" %%F in ('dir /b /s "%%~D\Godot_v4*console*.exe" "%%~D\Godot_v4*.exe" 2^>nul') do (
                if not defined GODOT_BIN set "GODOT_BIN=%%F"
            )
        )
    )
)

if not defined GODOT_BIN (
    echo [ERROR] No se encontro el ejecutable de Godot 4.
    exit /b 1
)

if not exist "!GODOT_BIN!" (
    echo [ERROR] El ejecutable configurado no existe: "!GODOT_BIN!"
    exit /b 1
)

set "OUT_DIR=C:\Users\alexa\Documents\clone-ffcc\forest_splat_sandbox"
set "OUT_EXE=%OUT_DIR%\forest_splat_sandbox.exe"
if not exist "%OUT_DIR%" mkdir "%OUT_DIR%"

set "PROJ_CFG=%~dp0game\project.godot"
set "PROJ_BAK=%TEMP%\clone_ffcc_project_godot_%RANDOM%.bak"
copy /y "%PROJ_CFG%" "%PROJ_BAK%" >nul

powershell -NoProfile -Command "$q=[char]34; $p='%PROJ_CFG%'; $c=[IO.File]::ReadAllText($p) -replace ('run/main_scene='+$q+'[^'+$q+']+'+$q), ('run/main_scene='+$q+'res://levels/forest_splat/forest_splat_sandbox.tscn'+$q); [IO.File]::WriteAllText($p, $c)"

echo Exportando Forest Splat Sandbox a: "%OUT_EXE%"
"!GODOT_BIN!" --headless --path "%~dp0game" --export-release "Forest Splat Sandbox (Windows)" "%OUT_EXE%"
set "EXP_EXIT=%ERRORLEVEL%"

copy /y "%PROJ_BAK%" "%PROJ_CFG%" >nul
del "%PROJ_BAK%" >nul 2>&1

if %EXP_EXIT% EQU 0 (
    echo [OK] Export completado: "%OUT_EXE%"
) else (
    echo [ERROR] Fallo el export con codigo %EXP_EXIT%. Verifica las Export Templates de Godot.
)
exit /b %EXP_EXIT%
