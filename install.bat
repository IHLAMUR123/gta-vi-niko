@echo off
title Niko Head - Install
setlocal
cd /d "%~dp0"

cls
type "%~dp0tools\banner.txt"
echo.
echo  INSTALL
echo  -------
echo  This patches packs.rpf in your GTA VI game folder.
echo  Close the game first.
echo.

if "%~1"=="" (
    echo  Choose your game folder in the window that opens.
    echo.
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Install
) else (
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Install -GameDir "%~1"
)

set "CODE=%ERRORLEVEL%"
echo.
if "%CODE%"=="0" (
    echo  Done. Start the game with your usual launcher.
) else (
    echo  The install did not finish. Read the message above.
    echo  Log file: %LOCALAPPDATA%\NikoHead\install.log
)
echo.
pause
exit /b %CODE%
