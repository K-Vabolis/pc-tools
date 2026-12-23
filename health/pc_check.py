"""
PC Health Check (Windows)
Checks: RAM speed (EXPO), crashes/freezes, hardware errors, disk health,
fan-control software conflicts, GPU driver, uptime.

Run:  python pc_check.py
No extra packages needed.
"""

import json
import subprocess
import sys

OK = "[ OK ]"
WARN = "[WARN]"
BAD = "[ !! ]"


def ps(cmd, timeout=90):
    """Run a PowerShell command and return its text output."""
    try:
        r = subprocess.run(
            ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", cmd],
            capture_output=True,
            text=True,
            timeout=timeout,
        )
        return r.stdout.strip()
    except Exception as e:
        return ""


def ps_json(cmd):
    out = ps(cmd + " | ConvertTo-Json -Compress")
    if not out:
        return []
    try:
        data = json.loads(out)
    except Exception:
        return []
    return data if isinstance(data, list) else [data]


def title(t):
    print("\n" + "=" * 50)
    print(t)
    print("=" * 50)


def check_system():
    title("SYSTEM")
    cpu = ps("(Get-CimInstance Win32_Processor).Name")
    print(f"CPU: {cpu or 'unknown'}")
    boot = ps("(Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToString('yyyy-MM-dd HH:mm')")
    print(f"Last boot: {boot or 'unknown'}")


def check_ram():
    title("RAM / EXPO")
    sticks = ps_json(
        "Get-CimInstance Win32_PhysicalMemory | "
        "Select-Object Manufacturer,PartNumber,Capacity,Speed,ConfiguredClockSpeed"
    )
    if not sticks:
        print(f"{WARN} Could not read RAM info.")
        return
    total_gb = 0
    for s in sticks:
        cap = int(s.get("Capacity") or 0) / (1024 ** 3)
        total_gb += cap
        print(
            f"- {str(s.get('Manufacturer', '')).strip()} {str(s.get('PartNumber', '')).strip()} "
            f"{cap:.0f}GB | rated {s.get('Speed')} | running {s.get('ConfiguredClockSpeed')}"
        )
    print(f"Total: {total_gb:.0f} GB across {len(sticks)} stick(s)")

    running = [int(s.get("ConfiguredClockSpeed") or 0) for s in sticks]
    slowest = min(running) if running else 0
    if slowest == 0:
        print(f"{WARN} Running speed not reported.")
    elif slowest <= 4800:
        print(f"{BAD} RAM is at {slowest} - EXPO looks OFF. Turn EXPO on in BIOS.")
    else:
        print(f"{OK} RAM running at {slowest} - EXPO looks ON.")

    if len(set(running)) > 1:
        print(f"{WARN} Sticks run at different speeds: {running}")


def event_times(provider, event_id=None, days=14, limit=5):
    id_part = f"; Id={event_id}" if event_id else ""
    cmd = (
        "$e = Get-WinEvent -FilterHashtable @{LogName='System'; "
        f"ProviderName='{provider}'{id_part}; StartTime=(Get-Date).AddDays(-{days})}} "
        "-ErrorAction SilentlyContinue; "
        "if ($e) { $e | Select-Object -First " + str(limit) + " | ForEach-Object "
        "{ $_.TimeCreated.ToString('yyyy-MM-dd HH:mm') }; "
        "'COUNT=' + @($e).Count }"
    )
    out = ps(cmd)
    times, count = [], 0
    for line in out.splitlines():
        line = line.strip()
        if line.startswith("COUNT="):
            try:
                count = int(line.split("=")[1])
            except Exception:
                pass
        elif line:
            times.append(line)
    return count, times


def check_crashes():
    title("CRASHES / FREEZES (last 14 days)")

    n, t = event_times("Microsoft-Windows-Kernel-Power", 41)
    if n == 0:
        print(f"{OK} No unexpected shutdowns (Kernel-Power 41).")
    else:
        print(f"{BAD} {n} unexpected shutdown(s) (Kernel-Power 41). Latest: {', '.join(t)}")

    n, t = event_times("Microsoft-Windows-WER-SystemErrorReporting", 1001)
    if n == 0:
        print(f"{OK} No blue screens recorded.")
    else:
        print(f"{BAD} {n} blue screen(s). Latest: {', '.join(t)}")

    n, t = event_times("Microsoft-Windows-WHEA-Logger")
    if n == 0:
        print(f"{OK} No hardware errors (WHEA).")
    else:
        print(
            f"{BAD} {n} hardware error(s) (WHEA). Often CPU/RAM instability "
            f"(Curve Optimizer, EXPO). Latest: {', '.join(t)}"
        )


def check_disks():
    title("DISK HEALTH")
    disks = ps_json(
        "Get-PhysicalDisk | Select-Object FriendlyName,HealthStatus,OperationalStatus"
    )
    if not disks:
        print(f"{WARN} Could not read disk info.")
        return
    for d in disks:
        name = d.get("FriendlyName")
        health = d.get("HealthStatus")
        if str(health).lower() in ("healthy", "0"):
            print(f"{OK} {name}: Healthy")
        else:
            print(f"{BAD} {name}: {health} / {d.get('OperationalStatus')}")


def check_software():
    title("FAN / RGB SOFTWARE")
    out = ps(
        "Get-Process | Where-Object { $_.ProcessName -match "
        "'SignalRgb|SignalRGB|MSI.?Center|MSICenter|Dragon|MysticLight|iCUE|Armoury' } | "
        "Select-Object -ExpandProperty ProcessName -Unique"
    )
    names = [n.strip() for n in out.splitlines() if n.strip()]
    if not names:
        print(f"{OK} No fan/RGB control software running.")
        return
    print("Running: " + ", ".join(names))
    low = " ".join(names).lower()
    signal = "signalrgb" in low
    msi = "msi" in low or "dragon" in low or "mystic" in low
    if signal and msi:
        print(f"{WARN} SignalRGB and MSI Center are both running - they can fight over fans/RGB.")
    else:
        print(f"{OK} Only one control program running.")


def check_gpu():
    title("GPU")
    gpus = ps_json(
        "Get-CimInstance Win32_VideoController | "
        "Select-Object Name,DriverVersion,@{n='Date';e={$_.DriverDate.ToString('yyyy-MM-dd')}}"
    )
    if not gpus:
        print(f"{WARN} Could not read GPU info.")
        return
    for g in gpus:
        print(f"- {g.get('Name')} | driver {g.get('DriverVersion')} | dated {g.get('Date')}")


def main():
    if sys.platform != "win32":
        print("This script is for Windows.")
        return
    print("PC HEALTH CHECK")
    check_system()
    check_ram()
    check_crashes()
    check_disks()
    check_software()
    check_gpu()
    title("DONE")
    print("Temps and fan speeds are not read here. Use HWiNFO64 (sensors only)")
    print("while gaming: CPU should stay under ~85C, GPU under ~85C.")
    print()
    input("Press Enter to close...")


if __name__ == "__main__":
    main()
