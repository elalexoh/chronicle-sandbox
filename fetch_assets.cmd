@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\fetch_cc0_models.ps1"
exit /b %ERRORLEVEL%
