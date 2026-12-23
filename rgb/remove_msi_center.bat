@echo off
setlocal
title Remove MSI Center for OpenRGB

:: ---- Self-elevate to administrator ----
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting administrator rights...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo.
echo [1/4] Stopping MSI processes...
powershell -NoProfile -Command "Get-Process | Where-Object { $_.Name -like 'MSI*Center*' -or $_.Name -like 'MSI_Case*' -or $_.Name -like 'MSI_Central*' -or $_.Name -like 'MSI_LAN*' -or $_.Name -like 'Mystic*' } | Stop-Process -Force -ErrorAction SilentlyContinue"

echo.
echo [2/4] Stopping and disabling MSI lighting services...
powershell -NoProfile -Command "Get-Service | Where-Object { $_.Name -like 'MSI_Case*' -or $_.Name -like 'MSI_Central*' -or $_.Name -like 'MSI_Center*' -or $_.DisplayName -like 'MSI Case*' -or $_.DisplayName -like 'MSI Center*' } | ForEach-Object { Stop-Service $_ -Force -ErrorAction SilentlyContinue; Set-Service $_ -StartupType Disabled -ErrorAction SilentlyContinue; Write-Host ('Disabled: ' + $_.Name) }"

echo.
echo [3/4] Uninstalling MSI Center...
where winget >nul 2>&1
if %errorlevel% equ 0 (
    winget uninstall --name "MSI Center" --silent --accept-source-agreements
    winget uninstall --name "Mystic Light" --silent --accept-source-agreements
) else (
    echo winget not found. Uninstall MSI Center manually from Settings, Apps.
)

echo.
echo [4/4] Cleaning up leftover processes...
powershell -NoProfile -Command "Get-Process | Where-Object { $_.Name -like 'MSI*Center*' -or $_.Name -like 'MSI_Case*' } | Stop-Process -Force -ErrorAction SilentlyContinue"

echo.
echo Done. If MSI Center still shows in Settings, Apps, uninstall it there by hand.
echo A restart is needed before OpenRGB can take over the lights.
echo.
choice /c YN /m "Restart the PC now"
if %errorlevel% equ 1 shutdown /r /t 5

endlocal
