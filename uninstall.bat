@echo off
title GTA VI Niko - Uninstall
setlocal
cd /d "%~dp0"
cls

if "%~1"=="" (
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Uninstall
) else (
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Uninstall -GameDir "%~1"
)

set "CODE=%ERRORLEVEL%"
echo   Press any key to close.
pause >nul
exit /b %CODE%
