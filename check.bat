@echo off
title Niko Head - Check
setlocal
cd /d "%~dp0"

cls
type "%~dp0tools\banner.txt"
echo.
echo  CHECK
echo  -----
echo  Read-only. Nothing will be changed.
echo.

if "%~1"=="" (
    echo  Choose your game folder in the window that opens.
    echo.
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Check
) else (
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Check -GameDir "%~1"
)

set "CODE=%ERRORLEVEL%"
echo.
if not "%CODE%"=="0" (
    echo  The check could not finish. Read the message above.
)
echo.
pause
exit /b %CODE%
