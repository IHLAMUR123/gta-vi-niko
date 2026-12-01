@echo off
title GTA VI Niko Bellic Face Swapper - Install
setlocal
cd /d "%~dp0"
chcp 65001 >nul
cls

if "%~1"=="" (
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Install
) else (
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Install -GameDir "%~1"
)

exit /b %ERRORLEVEL%
