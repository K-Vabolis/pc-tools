@echo off
setlocal
title MSI reset then OpenRGB setup

:: ---- Self-elevate to administrator ----
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting administrator rights...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

where winget >nul 2>&1
if %errorlevel% neq 0 (
    echo winget not found. Update "App Installer" from the Microsoft Store, then run again.
    pause
    exit /b 1
)

:: =====================================================
:: PART 1 - Reinstall MSI Center so the lights can be switched back on
:: =====================================================
echo.
echo [1/6] Re-enabling MSI services...
powershell -NoProfile -Command "Get-Service | Where-Object { $_.Name -like 'MSI_Case*' -or $_.Name -like 'MSI_Central*' -or $_.Name -like 'MSI_Center*' } | ForEach-Object { Set-Service $_ -StartupType Automatic -ErrorAction SilentlyContinue; Start-Service $_ -ErrorAction SilentlyContinue }"

echo.
echo [2/6] Installing MSI Center...
winget install --name "MSI Center" --source msstore --accept-source-agreements --accept-package-agreements
if %errorlevel% neq 0 (
    echo Winget could not install it. Opening the Microsoft Store search instead.
    start "" "ms-windows-store://search/?query=MSI%%20Center"
)

echo.
echo =====================================================
echo  DO THIS NOW, then come back and press a key:
echo   1. Open MSI Center from the Start menu
echo   2. Features, then Mystic Light, install it if asked
echo   3. Turn lighting ON and pick any colour
echo      until your case fans and AIO light up
echo   4. Close MSI Center
echo =====================================================
pause

:: =====================================================
:: PART 2 - Remove MSI software again and set up OpenRGB
:: =====================================================
echo.
echo [3/6] Closing and removing MSI software...
powershell -NoProfile -Command "Get-Process | Where-Object { $_.Name -match '^(MSI.*Center|MSI_Case|MSI_Central|MSI_LAN|Mystic|SignalRgb|iCUE|NZXT|CAM|ArmouryCrate|LightingService|RazerCentral|LGHUB)' } | Stop-Process -Force -ErrorAction SilentlyContinue"
powershell -NoProfile -Command "Get-Service | Where-Object { $_.Name -like 'MSI_Case*' -or $_.Name -like 'MSI_Central*' -or $_.Name -like 'MSI_Center*' } | ForEach-Object { Stop-Service $_ -Force -ErrorAction SilentlyContinue; Set-Service $_ -StartupType Disabled -ErrorAction SilentlyContinue }"
winget uninstall --name "MSI Center" --silent --accept-source-agreements
winget uninstall --name "Mystic Light" --silent --accept-source-agreements

echo.
echo [4/6] Installing or updating OpenRGB...
winget install --id OpenRGB.OpenRGB -e --accept-source-agreements --accept-package-agreements
winget upgrade --id OpenRGB.OpenRGB -e --accept-source-agreements --accept-package-agreements

echo.
echo [5/6] Locating OpenRGB...
set "ORGB="
for /f "usebackq delims=" %%I in (`powershell -NoProfile -Command "(Get-ChildItem -Path ($env:LOCALAPPDATA+'\Microsoft\WinGet\Packages'),$env:ProgramFiles,${env:ProgramFiles(x86)} -Recurse -Filter OpenRGB.exe -ErrorAction SilentlyContinue)[0].FullName"`) do set "ORGB=%%I"
if not defined ORGB (
    echo Could not find OpenRGB.exe. Open it manually after the restart.
    goto restart
)
echo Found: %ORGB%

echo.
echo [6/6] Setting OpenRGB to run as administrator at login...
reg add "HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers" /v "%ORGB%" /t REG_SZ /d "~ RUNASADMIN" /f >nul
schtasks /create /tn "OpenRGB Autostart" /tr "\"%ORGB%\" --startminimized" /sc onlogon /rl highest /f >nul

:restart
echo.
echo Done. After the restart, in OpenRGB:
echo   1. Rescan Devices
echo   2. MSI board, Zone JRAINBOW1, Edit Device, size 36
echo   3. Pick a colour, Apply All Devices
echo   4. Save Profile, Settings, Load profile at startup
echo.
choice /c YN /m "Restart the PC now"
if %errorlevel% equ 1 shutdown /r /t 5

endlocal
