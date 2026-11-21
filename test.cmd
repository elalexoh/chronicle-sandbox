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
    echo Escribe la ruta completa a tu ejecutable de Godot 4 dentro del archivo .godot_path en la raiz del proyecto.
    exit /b 1
)

if not exist "!GODOT_BIN!" (
    echo [ERROR] El ejecutable configurado no existe: "!GODOT_BIN!"
    exit /b 1
)

echo Ejecutando pruebas con: "!GODOT_BIN!"
"!GODOT_BIN!" --headless --path "%~dp0game" --import >nul 2>&1
"!GODOT_BIN!" --headless --path "%~dp0game" -s res://tests/run_tests.gd > "%TEMP%\clone_ffcc_test.log" 2>&1
set "TEST_EXIT=%ERRORLEVEL%"
findstr /v /c:"RID allocations" /c:"RIDs of type" /c:"RID of type" /c:"Leaked instance dependency" /c:"ObjectDB instances were leaked" /c:"resources still in use at exit" /c:"Pages in use exist at exit" /c:"_free_rids" /c:"~PagedAllocator" /c:"utilities.cpp:56" /c:"object.cpp:2536" /c:"resource.cpp:822" /c:"~Dependency" /c:"--verbose for details" "%TEMP%\clone_ffcc_test.log"
del "%TEMP%\clone_ffcc_test.log" >nul 2>&1
exit /b %TEST_EXIT%
