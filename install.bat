@echo off
title GTA VI Niko - Install
setlocal
cd /d "%~dp0"
cls

if "%~1"=="" (
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Install
) else (
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Install -GameDir "%~1"
)

set "CODE=%ERRORLEVEL%"
echo   Press any key to close.
pause >nul
exit /b %CODE%
