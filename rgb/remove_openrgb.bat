@echo off
setlocal
title Remove OpenRGB

:: ---- Self-elevate to administrator ----
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting administrator rights...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo.
echo [1/4] Closing OpenRGB...
taskkill /f /im OpenRGB.exe >nul 2>&1

echo.
echo [2/4] Removing autostart and admin settings...
schtasks /delete /tn "OpenRGB Autostart" /f >nul 2>&1
powershell -NoProfile -Command "$k='HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'; if (Test-Path $k) { (Get-Item $k).Property | Where-Object { $_ -like '*OpenRGB*' } | ForEach-Object { Remove-ItemProperty -Path $k -Name $_ -ErrorAction SilentlyContinue } }"

echo.
echo [3/4] Uninstalling OpenRGB...
where winget >nul 2>&1
if %errorlevel% equ 0 (
    winget uninstall --id OpenRGB.OpenRGB -e --silent
) else (
    echo winget not found. Delete the OpenRGB folder manually.
)

choice /c YN /m "Also delete OpenRGB settings and profiles"
if %errorlevel% equ 1 (
    rmdir /s /q "%APPDATA%\OpenRGB" >nul 2>&1
    echo OpenRGB settings removed.
)

echo.
echo [4/4] Re-enabling MSI services so MSI Center works again...
powershell -NoProfile -Command "Get-Service | Where-Object { $_.Name -like 'MSI_Case*' -or $_.Name -like 'MSI_Central*' -or $_.Name -like 'MSI_Center*' } | ForEach-Object { Set-Service $_ -StartupType Automatic -ErrorAction SilentlyContinue; Start-Service $_ -ErrorAction SilentlyContinue; Write-Host ('Enabled: ' + $_.Name) }"

echo.
echo Done. Restart the PC, then install or open MSI Center.
echo.
choice /c YN /m "Restart the PC now"
if %errorlevel% equ 1 shutdown /r /t 5

endlocal
