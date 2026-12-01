@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\gitflow.ps1" %*
exit /b %ERRORLEVEL%
