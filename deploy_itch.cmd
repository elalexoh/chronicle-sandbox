@echo off
setlocal EnableDelayedExpansion

set "BUTLER_BIN="
for /f "delims=" %%P in ('where butler.exe 2^>nul') do (
    if not defined BUTLER_BIN set "BUTLER_BIN=%%P"
)
if not defined BUTLER_BIN if exist "%LOCALAPPDATA%\Programs\butler\butler.exe" (
    set "BUTLER_BIN=%LOCALAPPDATA%\Programs\butler\butler.exe"
)

if not defined BUTLER_BIN (
    echo [ERROR] No se encontro butler.exe.
    exit /b 1
)

if /I "%~1"=="" (
    echo Uso:
    echo   deploy_itch.cmd login
    echo   deploy_itch.cmd usuario/proyecto [canal]
    exit /b 1
)

if /I "%~1"=="login" (
    "!BUTLER_BIN!" login
    exit /b %ERRORLEVEL%
)

set "TARGET=%~1"
set "CHANNEL=%~2"
if not defined CHANNEL set "CHANNEL=windows"

call "%~dp0export_poc_dungeon.cmd"
if not "%ERRORLEVEL%"=="0" exit /b %ERRORLEVEL%

echo Subiendo PoC Dungeon a itch.io (%TARGET%:%CHANNEL%)...
"!BUTLER_BIN!" push "%~dp0build\poc_dungeon" "%TARGET%:%CHANNEL%"
exit /b %ERRORLEVEL%
