@echo off
setlocal
cd /d "%~dp0"
set "GAME=%~1"
if defined GAME (
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Uninstall -GameDir "%GAME%"
) else (
    powershell.exe -STA -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\apply.ps1" -Action Uninstall
)
set "CODE=%ERRORLEVEL%"
echo.
if not "%CODE%"=="0" echo Failed with code %CODE%.
pause
exit /b %CODE%
