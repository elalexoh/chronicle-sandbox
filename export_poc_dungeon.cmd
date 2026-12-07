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

set "OUT_DIR=%~dp0build\poc_dungeon"
set "OUT_EXE=%OUT_DIR%\poc_dungeon.exe"
set "OUT_ZIP=%~dp0build\poc_dungeon.zip"
set "PROJ_FILE=%~dp0game\project.godot"
set "PROJ_BAK=%TEMP%\clone_ffcc_project_%RANDOM%.godot.bak"

if not exist "%OUT_DIR%" mkdir "%OUT_DIR%"
copy /y "%PROJ_FILE%" "%PROJ_BAK%" >nul

powershell -NoProfile -Command "$f='%PROJ_FILE%'; $q=[char]34; $c=[IO.File]::ReadAllText($f) -replace ('run/main_scene='+$q+'[^'+$q+']+'+$q), ('run/main_scene='+$q+'res://levels/poc_dungeon/poc_dungeon_level.tscn'+$q); [IO.File]::WriteAllText($f, $c)"
findstr /C:"poc_dungeon_level.tscn" "%PROJ_FILE%" >nul
if not "!ERRORLEVEL!"=="0" (
    copy /y "%PROJ_BAK%" "%PROJ_FILE%" >nul
    del /q "%PROJ_BAK%" >nul 2>&1
    echo [ERROR] No se pudo actualizar run/main_scene en project.godot
    exit /b 1
)

echo Exportando PoC Dungeon con: "!GODOT_BIN!"
"!GODOT_BIN!" --headless --path "%~dp0game" --import >nul 2>&1
"!GODOT_BIN!" --headless --path "%~dp0game" --export-release "PoC Dungeon (Windows)" "%OUT_EXE%"
set "EXP_EXIT=!ERRORLEVEL!"

copy /y "%PROJ_BAK%" "%PROJ_FILE%" >nul
del /q "%PROJ_BAK%" >nul 2>&1

if not "!EXP_EXIT!"=="0" (
    echo [ERROR] Fallo la exportacion de PoC Dungeon. Codigo: !EXP_EXIT!
    exit /b !EXP_EXIT!
)

if exist "%OUT_ZIP%" del /q "%OUT_ZIP%"
powershell -NoProfile -Command "Compress-Archive -Path '%OUT_DIR%\*' -DestinationPath '%OUT_ZIP%' -Force"

echo [OK] Build listo en: %OUT_DIR%
echo [OK] Archivo ZIP listo: %OUT_ZIP%
exit /b 0
