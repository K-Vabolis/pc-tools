@echo off
setlocal
title Replace SignalRGB with OpenRGB

:: ---- Self-elevate to administrator ----
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting administrator rights...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

:: ---- Check winget is available ----
where winget >nul 2>&1
if %errorlevel% neq 0 (
    echo winget was not found.
    echo Update "App Installer" from the Microsoft Store, then run this again.
    pause
    exit /b 1
)

:: ---- Remove SignalRGB ----
echo.
echo [1/3] Closing SignalRGB...
taskkill /f /im SignalRgb.exe >nul 2>&1
taskkill /f /im SignalRgbLauncher.exe >nul 2>&1

echo.
echo [2/3] Uninstalling SignalRGB...
winget uninstall --id WhirlwindFX.SignalRgb -e --silent
if %errorlevel% neq 0 (
    echo.
    echo Automatic uninstall did not succeed.
    echo Remove it manually from Settings, Apps, Installed apps, then re-run this script.
    echo.
)

choice /c YN /m "Also delete leftover SignalRGB settings folders"
if %errorlevel% equ 1 (
    rmdir /s /q "%LOCALAPPDATA%\VortxEngine" >nul 2>&1
    rmdir /s /q "%APPDATA%\WhirlwindFX" >nul 2>&1
    echo Leftover folders removed if they existed.
)

:: ---- Install OpenRGB ----
echo.
echo [3/3] Installing OpenRGB...
winget install --id OpenRGB.OpenRGB -e --accept-source-agreements --accept-package-agreements
if %errorlevel% neq 0 (
    echo.
    echo OpenRGB install failed. You can download it manually from https://openrgb.org
    pause
    exit /b 1
)

echo.
echo Done. Restart your PC, then open OpenRGB as administrator.
pause
endlocal
