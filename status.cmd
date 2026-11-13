@echo off
setlocal EnableDelayedExpansion

echo ==================================================
echo  Clone FFCC - Estado del Proyecto y Entorno
echo ==================================================

if exist "%~dp0game\project.godot" (
    echo [OK] Proyecto Godot 4 encontrado en: game\project.godot
) else (
    echo [ERROR] No se encontro game\project.godot
)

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

if defined GODOT_BIN (
    if exist "!GODOT_BIN!" (
        echo [OK] Ejecutable Godot 4 detectado: "!GODOT_BIN!"
    ) else (
        echo [WARN] La ruta en .godot_path no existe: "!GODOT_BIN!"
    )
) else (
    echo [INFO] Godot 4 no detectado automaticamente en PATH.
    echo        Puedes indicar su ruta exacta creando el archivo .godot_path en la raiz.
)

echo.
echo --- Estado de Git ---
git rev-parse --is-inside-work-tree >nul 2>&1
if %errorlevel% equ 0 (
    git status -s
    echo [OK] Repositorio Git activo en rama:
    git branch --show-current
) else (
    echo [INFO] Repositorio Git aun no inicializado en esta carpeta.
)
exit /b 0
