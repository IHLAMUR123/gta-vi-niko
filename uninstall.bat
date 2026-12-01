@echo off
title Niko Head - Uninstall
setlocal
cd /d "%~dp0"

cls
type "%~dp0tools\banner.txt"
echo.
echo  UNINSTALL
echo  ---------
echo  This restores the original packs.rpf in your GTA VI game folder.
echo  Close the game first.
echo.

if "%~1"=="" (
    echo  Choose your game folder in the window that opens.
    echo.
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Uninstall
) else (
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Uninstall -GameDir "%~1"
)

set "CODE=%ERRORLEVEL%"
echo.
if "%CODE%"=="0" (
    echo  Done. The original head and hair are back.
) else (
    echo  The uninstall did not finish. Read the message above.
    echo  Log file: %LOCALAPPDATA%\NikoHead\install.log
)
echo.
pause
exit /b %CODE%
