@echo off
title GTA VI Niko Bellic Face Swapper - Uninstall
setlocal
cd /d "%~dp0"
chcp 65001 >nul
cls

if "%~1"=="" (
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Uninstall
) else (
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Uninstall -GameDir "%~1"
)

exit /b %ERRORLEVEL%
