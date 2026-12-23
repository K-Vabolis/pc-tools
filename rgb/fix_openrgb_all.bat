@echo off
setlocal
title OpenRGB all-in-one fix

:: ---- Self-elevate to administrator ----
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting administrator rights...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo.
echo [1/5] Closing every RGB program that can block OpenRGB...
powershell -NoProfile -Command "Get-Process | Where-Object { $_.Name -match '^(MSI.*Center|MSI_Case|MSI_Central|Mystic|SignalRgb|SignalRgbLauncher|iCUE|NZXT|CAM|ArmouryCrate|LightingService|RazerCentral|Razer Synapse|LGHUB|lghub|Aura|RGBFusion|GCC|Dragon)' } | Stop-Process -Force -ErrorAction SilentlyContinue"

echo.
echo [2/5] Disabling MSI lighting services...
powershell -NoProfile -Command "Get-Service | Where-Object { $_.Name -like 'MSI_Case*' -or $_.Name -like 'MSI_Central*' -or $_.Name -like 'MSI_Center*' } | ForEach-Object { Stop-Service $_ -Force -ErrorAction SilentlyContinue; Set-Service $_ -StartupType Disabled -ErrorAction SilentlyContinue; Write-Host ('Disabled: ' + $_.Name) }"

echo.
echo [3/5] Installing or updating OpenRGB...
where winget >nul 2>&1
if %errorlevel% neq 0 (
    echo winget not found. Install OpenRGB manually from https://openrgb.org
    pause
    exit /b 1
)
winget install --id OpenRGB.OpenRGB -e --accept-source-agreements --accept-package-agreements
winget upgrade --id OpenRGB.OpenRGB -e --accept-source-agreements --accept-package-agreements

echo.
echo [4/5] Locating OpenRGB...
set "ORGB="
for /f "usebackq delims=" %%I in (`powershell -NoProfile -Command "(Get-ChildItem -Path ($env:LOCALAPPDATA+'\Microsoft\WinGet\Packages'),$env:ProgramFiles,${env:ProgramFiles(x86)} -Recurse -Filter OpenRGB.exe -ErrorAction SilentlyContinue)[0].FullName"`) do set "ORGB=%%I"
if not defined ORGB (
    echo Could not find OpenRGB.exe. Open it manually after install.
    pause
    exit /b 1
)
echo Found: %ORGB%

echo.
echo [5/5] Setting OpenRGB to start as administrator at login...
reg add "HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers" /v "%ORGB%" /t REG_SZ /d "~ RUNASADMIN" /f >nul
schtasks /create /tn "OpenRGB Autostart" /tr "\"%ORGB%\" --startminimized" /sc onlogon /rl highest /f >nul
start "" "%ORGB%"

echo.
echo Done. Restart the PC once, then in OpenRGB:
echo   1. Click Rescan Devices
echo   2. Select the MSI board, Zone JRAINBOW1, Edit Device, set size to 36
echo   3. Pick a colour and click Apply All Devices
echo   4. Save Profile, then Settings, Load profile at startup
echo.
choice /c YN /m "Restart the PC now"
if %errorlevel% equ 1 shutdown /r /t 5

endlocal
