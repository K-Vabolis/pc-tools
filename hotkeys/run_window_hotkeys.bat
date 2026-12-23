@echo off
title Window Hotkeys
cd /d "%~dp0"

where py >nul 2>nul
if %errorlevel%==0 (
    py window_hotkeys.py
) else (
    python window_hotkeys.py
)

pause
