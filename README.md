# pc-tools

Small Windows scripts for RGB software cleanup, PC health checks and window hotkeys.

## RGB (`rgb/`)

| Script | What it does |
|---|---|
| `fix_openrgb_all.bat` | Closes other RGB programs, disables MSI services, installs or updates OpenRGB and starts it at login |
| `msi_to_openrgb_all.bat` | Installs MSI Center so you can switch the lights on, then removes it and sets up OpenRGB |
| `remove_msi_center.bat` | Disables MSI services and uninstalls MSI Center |
| `remove_openrgb.bat` | Uninstalls OpenRGB and re-enables MSI services |
| `replace_signalrgb_with_openrgb.bat` | Uninstalls SignalRGB and installs OpenRGB |

The JRAINBOW1 zone size of 36 mentioned in the scripts is specific to one build. Use the LED count for your own hardware.

## Health check (`health/`)

`python pc_check.py` reports RAM speed, recent crashes and hardware errors, disk health, running fan/RGB software and GPU driver. Needs Python, no extra packages.

## Hotkeys (`hotkeys/`)

`run_window_hotkeys.bat` launches `window_hotkeys.py`, which must be in the same folder.

## Warning

The RGB scripts run as administrator, stop programs and services, uninstall software and can restart your PC. Read a script before running it, and save your work first. Use at your own risk.
